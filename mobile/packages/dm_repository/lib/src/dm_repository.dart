// ABOUTME: Repository for NIP-17 and NIP-04 direct message management.
// ABOUTME: Handles subscribing to gift-wrapped (NIP-17) and legacy encrypted
// ABOUTME: (NIP-04) events, decrypting messages, persisting to the database,
// ABOUTME: and providing reactive streams.
// ABOUTME: Supports Kind 14 (text), Kind 15 (file), and Kind 4 (NIP-04 DM).
// ABOUTME: Works with any NostrSigner (local keys, Keycast RPC, Amber, etc.)

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:account_state_repository/account_state_repository.dart';
import 'package:crypto/crypto.dart';
import 'package:db_client/db_client.dart';
import 'package:dm_repository/src/build_mode.dart';
import 'package:dm_repository/src/collab_room.dart';
import 'package:dm_repository/src/collaborator_invite_recovery.dart';
import 'package:dm_repository/src/compute.dart';
import 'package:dm_repository/src/dm_batch_send_budget.dart';
import 'package:dm_repository/src/dm_clock.dart';
import 'package:dm_repository/src/dm_decrypt_isolate.dart';
import 'package:dm_repository/src/dm_decryption_worker.dart';
import 'package:dm_repository/src/dm_early_deletions.dart';
import 'package:dm_repository/src/dm_held_pool_wraps.dart';
import 'package:dm_repository/src/dm_message_size.dart';
import 'package:dm_repository/src/dm_notify.dart';
import 'package:dm_repository/src/dm_push_tickets.dart';
import 'package:dm_repository/src/dm_reactions_repository.dart';
import 'package:dm_repository/src/dm_read_marker.dart';
import 'package:dm_repository/src/dm_read_state_writer.dart';
import 'package:dm_repository/src/dm_removal_policy.dart';
import 'package:dm_repository/src/dm_repository_reportable_sites.dart';
import 'package:dm_repository/src/dm_send_budget.dart';
import 'package:dm_repository/src/dm_shared_video_citation.dart';
import 'package:dm_repository/src/dm_subject.dart';
import 'package:dm_repository/src/dm_subscription_ids.dart';
import 'package:dm_repository/src/dm_sync_state.dart';
import 'package:dm_repository/src/dm_typing_receiver.dart';
import 'package:dm_repository/src/dm_typing_sender.dart';
import 'package:dm_repository/src/dm_typing_signals.dart';
import 'package:dm_repository/src/dm_verify_isolate.dart';
import 'package:dm_repository/src/dm_wrap_lookup.dart';
import 'package:dm_repository/src/group_conversation_recovery.dart';
import 'package:dm_repository/src/nip17_message_service.dart';
import 'package:meta/meta.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/nip04/nip04.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:nostr_sdk/nip59/gift_wrap_batch_unwrap.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:nostr_sdk/relay/read_scope.dart';
import 'package:nostr_sdk/relay/relay_type.dart';
import 'package:nostr_sdk/signer/isolate_decrypt_signer.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:nostr_sdk/utils/relay_addr_util.dart';
import 'package:nostr_sdk/utils/relay_url_policy.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

/// A stored conversation: its id and the pubkeys taking part in it.
typedef _Conversation = ({String id, List<String> participants});

typedef _PreparedSend = ({
  OutgoingDm row,
  Event rumor,
  List<List<String>> rumorTags,
  List<String> participants,
});

typedef _DmIssuedTicketGuard = ({
  NIP17SendResult? Function() refusal,
  bool Function() canNotify,
});

typedef _SendPreparation = ({NIP17SendResult? refusal, _PreparedSend? send});

/// The account or its session changed while a video share was being queued.
///
/// Nothing was queued. This is an expected race with sign-out or an account
/// switch, not a programming error, so callers handle it without reporting it.
class ShareSessionEndedException implements Exception {
  /// Creates the exception; it carries no data.
  const ShareSessionEndedException();

  @override
  String toString() =>
      'ShareSessionEndedException: the session ended before the share was '
      'queued';
}

class _FileSendSessionEnded implements Exception {
  const _FileSendSessionEnded();
}

/// The durable local outcome for one recipient of a video share.
sealed class ShareEnqueueOutcome {
  const ShareEnqueueOutcome();
  const factory ShareEnqueueOutcome.queued(
    String rumorId,
    String conversationId,
  ) = ShareEnqueueQueued;
  const factory ShareEnqueueOutcome.blocked() = ShareEnqueueBlocked;
  const factory ShareEnqueueOutcome.tooLong() = ShareEnqueueTooLong;
  const factory ShareEnqueueOutcome.refused(String reason) =
      ShareEnqueueRefused;
}

/// All queue writes committed, including this recipient’s rumor.
final class ShareEnqueueQueued extends ShareEnqueueOutcome {
  /// Identifies the two owner-scoped records the caller can observe.
  const ShareEnqueueQueued(this.rumorId, this.conversationId);

  /// Stable rumor id reused by the outbox across retries.
  final String rumorId;

  /// One-to-one conversation that holds the outgoing message.
  final String conversationId;
}

/// The recipient failed the current outbound policy.
final class ShareEnqueueBlocked extends ShareEnqueueOutcome {
  /// No row was queued for this recipient.
  const ShareEnqueueBlocked();
}

/// The built rumor exceeds [maxDmRumorBytes], the most a gift wrap can carry.
final class ShareEnqueueTooLong extends ShareEnqueueOutcome {
  /// The caller can shorten the share and send again.
  const ShareEnqueueTooLong();
}

/// The recipient is not a valid hex pubkey, or was refused for another local
/// reason before anything was queued.
final class ShareEnqueueRefused extends ShareEnqueueOutcome {
  /// Carries the local cause of this refusal.
  const ShareEnqueueRefused(this.reason);

  /// Diagnostic detail for the caller.
  final String reason;
}

/// Decrypts a gift-wrapped event (kind 1059) through the NIP-17 layers
/// (gift wrap → seal → rumor) and returns the inner rumor event.
///
/// Returns `null` if decryption fails at any layer.
typedef RumorDecryptor = Future<Event?> Function(Nostr nostr, Event giftWrap);

/// Decrypts a NIP-04 encrypted direct message (kind 4).
///
/// [peerPubkey] is the other party's pubkey (the counterpart in the
/// conversation, NOT the current user's pubkey).
/// [ciphertext] is the NIP-04 ciphertext from the event content.
///
/// Returns the decrypted plaintext, or `null` if decryption fails.
typedef Nip04Decryptor =
    Future<String?> Function(String peerPubkey, String ciphertext);

/// Forwarder for DAO-bookkeeping failures inside [DmRepository].
///
/// The repository swallows these failures after [Log.error] to keep the
/// recovery primitive idempotent on doubly-degraded paths (publish
/// landed, bookkeeping write failed — see #4127). Wiring an
/// implementation routes the same signal to Crashlytics without
/// crossing the `dm_repository` → app package boundary.
///
/// [site] is one of `DmRepositoryReportableSites`'s constants and is
/// used as the Crashlytics `reason:` suffix so the dashboard aggregates
/// per swallow site.
///
/// Implementations MUST NOT throw — the repository invokes after the
/// existing `Log.error` and any throw would defeat the swallow.
typedef DmRepositoryErrorReporter =
    void Function(Object error, StackTrace stackTrace, {required String site});

/// Supported NIP-17 rumor event kinds.
const Set<int> _supportedDmKinds = {
  EventKind.privateDirectMessage, // 14
  EventKind.fileMessage, // 15
};

/// `CLOSED` reason categories one sighting of which proves nothing about what
/// a relay holds, so the same relay and page must repeat it on a later
/// deferred retry before the page counts as exhausted.
///
/// `error` and `other` cover a transient relay failure. `auth-required` is
/// here because the refusal is the relay asking for NIP-42, not an answer:
/// the pool parks the `REQ` for a post-AUTH replay, and a remote signer that
/// has not produced the signature yet leaves the read settling on a gate that
/// opens moments later. Only a relay that sent `CLOSED` carries a category: a
/// relay whose gate shut before it sent a frame has none to repeat.
const Set<String> _unconfirmedRefusalCategories = {
  'auth-required',
  'error',
  'other',
};

/// The DM kinds relays may serve only to their authenticated recipient:
/// gift wraps (NIP-17 17.md:81) and legacy NIP-04 messages. Always asked for
/// in a REQ without any other kind; see [DmRepository]'s `_fetchHistoryPage`.
const List<int> _protectedDmKinds = [
  EventKind.giftWrap,
  EventKind.directMessage,
];

/// Process-local key for support-only DM content correlation tokens.
///
/// Never persist or log this key: changing it on restart prevents tokens from
/// linking message content across separately submitted support reports.
final List<int> _dmContentCorrelationKey = _newDmContentCorrelationKey();

List<int> _newDmContentCorrelationKey() {
  final random = Random.secure();
  return List<int>.unmodifiable(
    List<int>.generate(32, (_) => random.nextInt(256)),
  );
}

String _dmContentCorrelation({
  required String conversationId,
  required String senderPubkey,
  required String content,
}) {
  final scopedContent = jsonEncode([conversationId, senderPubkey, content]);
  return Hmac(
    sha256,
    _dmContentCorrelationKey,
  ).convert(utf8.encode(scopedContent)).toString().substring(0, 16);
}

/// Why [relay] did not accept the publish behind [outcome], for a log line.
///
/// "No response" means the relay got the event and stayed silent, so it may
/// hold it; a relay the publish never reached cannot (#8380).
String _relayVerdictForLog(PublishOutcome outcome, String relay) =>
    outcome.rejectionCategories[relay] ??
    (outcome.unreachableTargets.contains(relay)
        ? 'unreachable'
        : 'no response');

/// Tuning for the one-time full-history drain
/// (`DmRepository.backfillHistoryIfNeeded`).
///
/// The drain pages relays newest→oldest until the relay runs out of
/// events or [maxPages] is reached, whichever comes first. The cap is a
/// safety valve for pathological histories: because the drain walks
/// newest-first and a conversation appears as soon as *any* of its
/// messages is persisted, the most-recent [maxPages] × [pageSize] window
/// already contains the latest message of essentially every active
/// conversation.
abstract class DmHistoryDrainConfig {
  /// Events requested per relay page.
  static const int pageSize = 100;

  /// Maximum pages fetched in a single drain (≈ [pageSize] × this events).
  static const int maxPages = 50;

  /// Additional attempts shared by the whole drain run when a page does not
  /// fully settle. This is deliberately a run budget, not a per-page budget:
  /// one bad relay must not multiply a page's wait, up to [pageReadCap], by
  /// every page in a large history. See #9030.
  static const int unsettledPageRetriesPerRun = 2;

  /// Longest one history read waits for a relay that is still answering it:
  /// streaming the page, or busy with the requests queued ahead of it on the
  /// same socket. A relay that has gone silent ends the wait sooner, after
  /// [pageSilenceBound]. A page is large and the drain runs in the
  /// background, so a slow answer is worth waiting for. See #9472.
  static const Duration pageReadCap = Duration(seconds: 60);

  /// How long a relay that owes a history read its answer may send nothing at
  /// all, for any request on its socket, before the read counts as unanswered.
  static const Duration pageSilenceBound = Duration(seconds: 10);

  /// Automatic retries after a drain defers. A relay reconnect can resume the
  /// drain sooner and cancels the retry, except while an ambiguous refusal
  /// in an end-of-drain recovery pass awaits confirmation.
  static const List<Duration> deferredRetryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
  ];

  /// Maximum NIP-44 decryption attempts for a single gift wrap before the
  /// failed-decrypt retry queue gives up on it. Generous so a transient
  /// remote-signer (Keycast RPC) outage spanning several inbox opens still
  /// recovers, while a permanently-undecryptable wrap cannot loop forever.
  /// See #5202.
  static const int maxDecryptRetries = 10;

  /// Gift wraps decrypted per hop fed to the drain-scoped long-lived decrypt
  /// isolate on the history-drain path. Sub-chunks a [pageSize] page to bound
  /// peak isolate memory, the off-lock decrypt duration, and the per-message
  /// port payload. See #5391.
  static const int decryptBatchSize = 20;

  /// Events processed between cooperative event-loop yields in the serial
  /// backfill loops, so a large drain cannot starve frame rendering. See
  /// #5391.
  static const int drainYieldInterval = 16;

  /// Remote-signer (Keycast RPC / Amber / NIP-46) gift-wrap decrypts kept in
  /// flight at once during the history drain.
  ///
  /// Remote signers cannot cross the [compute] isolate boundary, so each wrap
  /// is decrypted by a network round trip to the signer (~250-400 ms each, two
  /// per wrap: gift→seal, seal→rumor). Draining a large history one RPC at a
  /// time serializes those into minutes. A bounded worker pool keeps several in
  /// flight, collapsing the wall-clock to roughly 1/N. Held under Keycast's
  /// per-connection DB pool (default 10) so parallel calls don't contend, and
  /// only *decryption* is parallelized — persistence stays serialized under the
  /// event lock. Local-key signers are unaffected (they use the batch isolate).
  static const int remoteDecryptConcurrency = 8;

  /// Gift wraps unwrapped per server round trip on the remote-signer drain via
  /// the Keycast `nip17_unwrap_batch` verb. Capped at the server's batch limit
  /// (100), so a [pageSize] page is one chunk. See #5471.
  static const int unwrapBatchSize = 100;
}

/// Compile-time gate for temporary per-conversation classification
/// diagnostics. Off by default and structurally disabled in release builds:
/// the `!kReleaseMode` term folds the constant to `false` under AOT product
/// mode, so `DM_CLASSIFY_DIAGNOSTICS` can never enable follow-graph logging
/// in a distributed build. Enable for a targeted repro on a debug/profile
/// build with `--dart-define=DM_CLASSIFY_DIAGNOSTICS=true`.
// TODO(realmeylisdev): remove DM classify diagnostics after #5374.
const bool _classifyDiagnostics =
    bool.fromEnvironment('DM_CLASSIFY_DIAGNOSTICS') && !kReleaseMode;

/// Caps how long `ensureDmRelayListPublished` waits for the
/// signer when self-publishing the user's kind-10050 DM inbox relay list.
/// A hung remote signer (Keycast RPC) must not block login; on timeout the
/// publish is abandoned with the persistence flag left unset so the next
/// login retries. Mirrors AuthService's kind-10002 bootstrap discipline.
/// See #4974.
const Duration _dmRelayListSignTimeout = Duration(seconds: 10);

/// Budget for an ordinary kind-10050 lookup — the recipient resolve on the
/// send path and the memoized own-inbox read. Restates `NostrClient`'s own
/// default so the two call shapes read alike; changing it changes nothing
/// about which relays answer.
const Duration _dmInboxQueryTimeout = Duration(seconds: 5);

/// A discovery-only relay is optional coverage, not the primary read path.
/// Keep its cold handshake below the pool lookup budget so one unreachable
/// indexer cannot hold the whole recipient resolution open (#7317).
const Duration _dmInboxDiscoveryQueryTimeout = Duration(seconds: 2);

/// Kept back from what is left of the resolution budget when the write-relay
/// leg runs, so the leg returns its own answer — including a list one relay
/// sent before another stalled — before the whole resolution is abandoned.
const Duration _dmInboxOutboxSettleMargin = Duration(milliseconds: 250);

/// Most write relays the outbox leg dials for one recipient. Each is a cold
/// connection on the send path, chosen by the person being messaged.
const int _dmInboxOutboxRelayCap = 4;

/// Budget for the authoritative own-inbox read that gates the RC3 publish.
///
/// Deliberately shorter than [_dmInboxQueryTimeout]. `requireAllRelaysSettled`
/// waits for every relay that took the REQ, so one connected-but-silent relay
/// spends the whole budget even after a healthy relay has answered (measured
/// at 6004ms on a 6s budget). Every relay in the default pool that answers at
/// all answers in 0.5-1.1s, so a shorter budget stays conclusive in the normal
/// case and halves the cost of the pathological one. An expiry reports
/// `timedOut`, which is `failed`, which does not publish — so erring short errs
/// toward not overwriting. See #8212.
const Duration _ownDmInboxAuthoritativeTimeout = Duration(seconds: 3);

/// Outer bound on history restore's own-inbox read: its legs end themselves
/// by [DmHistoryDrainConfig.pageReadCap], so this only catches one that does
/// not, and follows the cap if it changes.
final Duration _historyInboxReadBudget =
    DmHistoryDrainConfig.pageReadCap + const Duration(seconds: 5);

/// Hard backstop on a single NIP-17 message publish (wrap build + recipient
/// wrap OK-confirm + self-wrap). On timeout the send is reported as a soft,
/// retryable-pending failure (the frame may already be written), so the
/// durable queue keeps the row and the retry sweep re-drives it rather than
/// parking a red chip.
///
/// Every sub-step carries its own bound — see [DmSendBudget], which owns the
/// derivation. This cap exists only to bound a truly hung await, and it must
/// sit ABOVE [DmBatchSendBudget.chainWorstCase] or it fires mid-send and
/// misclassifies it.
///
/// That is exactly what went wrong in #6586. The bound was hand-derived from a
/// Keycast per-RPC timeout of 12s; #6075 raised that timeout to 30s (correctly
/// — 12s had regressed video-publish signing, likes, reposts and follows) and
/// the derivation here was never redone. A 1:1 send costs **four** measured
/// signer round trips, so the honest chain became (2 × 30s) + 10s + (2 × 30s)
/// + 10s = 140s against a 90s cap.
///
/// Because the self-wrap is built only after the recipient's `OK true`
/// arrives, that 140s path was the *delivery* path: the cap fired on sends the
/// recipient had already received, parking them as soft-unconfirmed until the
/// retry budget terminalised them into a red bubble. The cure is not a bigger
/// number — the wrap builds now carry explicit bounds
/// ([DmSendBudget.recipientWrapBuild], [DmSendBudget.selfWrapBuild]), which is
/// what stops the *signing chain* outrunning this cap even when the signer path
/// is slower. Amber's NIP-55 intent path for `nip44Encrypt` and `signEvent` is
/// human-gated and unbounded, so a recipient-build timeout leaves the durable
/// row pending for retry instead of red-failed.
///
/// The steps around the signing chain are bounded too: the connectivity
/// probe, the send-policy check and `refreshPublicKey()` ([DmSendBudget]'s
/// pre-wrap steps, #7091), and the recipient's OK confirmation, which
/// `NostrClient.publishEventAwaitOk` spends its whole `timeout` on, reconnect
/// included (#8451). So [DmBatchSendBudget.chainWorstCase] is the ceiling on a
/// send whose steps keep their bounds, and this cap, with the headroom it
/// leaves for scheduling and local DB work, fires on a send that is stuck
/// rather than slow.
///
/// A 15s cap here (the original value) fired during routine slow-Keycast
/// sends, turning sends that were still legitimately in flight into
/// eternally-retrying rows — the reason this backstop must stay generous.
const Duration _messagePublishTimeout = DmBatchSendBudget.messagePublishTimeout;

/// What a removal request resolves to, before anything is written.
///
/// [absent] and [removable] both report `removed` to the caller — a stale id
/// must never become an undeletable row — but they differ in what they leave
/// behind. Only [removable] earns a `removed_conversations` tombstone, because
/// that marker is permanent and suppresses every replayed message at or before
/// its timestamp (#7850).
enum _RemovalDisposition {
  /// No row for this id under this owner. Nothing to delete, nothing to
  /// suppress.
  absent,

  /// The injected policy protects this conversation.
  protected,

  /// On disk and not protected.
  removable,
}

enum _OwnDmInboxState {
  /// The user advertises a kind-10050 with at least one allowed relay.
  found,

  /// The query succeeded but the user has no kind-10050 (or none with an
  /// allowed relay) — safe for RC3 to self-publish.
  absent,

  /// The query threw / timed out — outcome unknown; do not publish, retry.
  failed,
}

/// An own-inbox read's outcome. `advertisedMissing` is the newest list found,
/// set only for a `found` read that asked the advertised relay without that
/// relay returning it (#8433). `list` retains the selected signed event, even
/// when it names no relays, so later reads cannot downgrade its ordering.
typedef _OwnDmInboxRead = ({
  _OwnDmInboxState state,
  List<String>? relays,
  Event? advertisedMissing,
  Event? list,
});

/// What one recovery sweep (outgoing NIP-04 or deletions) heard back about
/// one page.
typedef _RecoveryPageAnswer = ({
  bool anyRelaySentEose,
  Set<String> closedRelays,
});

/// One page of history read from relays and handled: what the relays sent,
/// whether every relay asked answered, whether the one relay asked refused it
/// for good, whether a relay may have stopped at its result cap, the oldest
/// stamp it held (where the next page starts, inclusive), and how many new
/// gift wraps it decrypted before storing the page (a wrap that decrypts only
/// on the per-event retry is not counted).
typedef _HistoryPage = ({
  List<Event> events,
  bool authoritative,
  bool refusedForGood,
  bool possiblyCapped,
  int? resumeAt,
  int newGiftWraps,
});

/// What one relay's walk of the band below the live window found: whether
/// the relay answered every page or refused for good, the pages and events
/// read, how many new gift wraps were decrypted before storing, and the stamp
/// reached if the page budget ran out before the floor.
typedef _BandWalk = ({
  bool answered,
  bool refused,
  int pages,
  int events,
  int newGiftWraps,
  int? budgetStoppedAt,
});

/// A signed legacy kind-4 copy, and what a retry re-checks before
/// republishing it (#8506).
typedef _Nip04Copy = ({
  Event signed,
  String recipientPubkey,
  String messageId,
  String conversationId,
  String ownerPubkey,
  int generation,
});

/// Why a recipient's NIP-17 DM inbox lookup returned what it did.
///
/// The relay list alone cannot answer this: [DmInboxResolution.absent] and
/// [DmInboxResolution.unreadable] both yield `null` relays and both fall back
/// to the default pool, but only the first is a fact about the recipient. The
/// second is a fact about our own read, and scoring a fallback-pool `OK` as
/// delivery on it tells the sender a message arrived when it was written where
/// the recipient does not look (#7317).
enum DmInboxResolution {
  /// The recipient advertises a kind-10050 naming at least one relay the
  /// remote-relay URL policy admits, and a relay returned it during this
  /// lookup. A copy held only in the local event cache never counts (#8528).
  found,

  /// Every relay asked answered — the pool, any indexer this build may
  /// dial, and up to four dialable write relays from the recipient's NIP-65
  /// list — and none holds an inbox list. A build locked to its own relay
  /// host asks only that host. NIP-17 calls this "not ready to receive
  /// messages"; we still fall back to the default pool so reachability is
  /// preserved (#570).
  absent,

  /// We could not read the recipient's inbox: no relay took the REQ, nothing
  /// settled inside the budget, or their list names only relays this device
  /// refuses to dial. Says nothing about where the recipient reads.
  unreadable,
}

/// A recipient's resolved NIP-17 DM inbox: the relays to route a gift wrap to,
/// and why the lookup returned what it did.
///
/// `relays` is `null` for both [DmInboxResolution.absent] and
/// [DmInboxResolution.unreadable]; `state` is what lets a caller that reports
/// delivery tell the two apart (#7317, #8443).
typedef DmInboxLookup = ({List<String>? relays, DmInboxResolution state});

/// What a group's inbox row shows once the senders a viewer hides are set
/// aside (#10150), as [DmRepository.visibleActivityExcluding] reads it.
///
/// The `lastMessage` fields describe the newest message someone outside the
/// excluded set wrote, the viewer included. Its content, timestamp and sender
/// are null when no such message is stored, and `lastMessageSubject` is the
/// group name it gave, null when it gave none. `hasUnread` is whether someone
/// outside that set other than the viewer wrote after both the conversation's
/// read cursor and the viewer's own newest message.
typedef DmVisibleActivity = ({
  bool lastMessageIsVideoShare,
  String? lastMessageContent,
  String? lastMessageSubject,
  int? lastMessageTimestamp,
  String? lastMessageSenderPubkey,
  bool hasUnread,
});

/// Re-classifies a publish that a relay confirmed but which was routed to the
/// default pool because the recipient's inbox could not be read.
///
/// [DmInboxResolution.absent] is left alone: the recipient advertises no
/// inbox, so the pool is where they read and the `OK` is real delivery.
/// [DmInboxResolution.unreadable] is a fact about our own read — the wrap may
/// be sitting on relays the recipient never queries, so it is reported
/// soft-unconfirmed and the durable row is kept for the sweep to re-resolve
/// (#7317). The held row also records the accepted wrap — a message's, a
/// reaction's, its removal's and a retraction's — so its retries publish
/// another recipient wrap only once the inbox is found (#10012).
/// Shared by every gift-wrap publisher that also reports delivery —
/// the 1:1 send, its retry, the reaction fan-out (#8443), the deletion
/// fan-out (#8515), and the group send (#8434) — so no sweep can undo what a
/// send path preserved. A fan-out applies it per recipient: NIP-17 states the
/// rule against "the recipient's kind 10050 event" (17.md:77), so a readable
/// member is delivered even when a sibling in the same batch is not.
///
/// Logs the hold. The message service has already logged `Successfully
/// published` for this wrap — the relay did confirm it — so without this line
/// a support log reads as a delivered send with no trace of why the row is
/// still pending. Both ids are logged whole: the wrap id is what a relay
/// read-back finds, the rumor id is what the durable row is keyed by.
NIP17SendResult downgradeFallbackPoolDelivery(
  NIP17SendResult result,
  DmInboxResolution state,
) {
  if (result is! NIP17SendSuccess || state != DmInboxResolution.unreadable) {
    return result;
  }
  Log.info(
    'NIP-17 wrap ${result.messageEventId} (rumor ${result.rumorEventId}) to '
    '${pubkeyForLogs(result.recipientPubkey)} was confirmed only by the '
    'fallback pool while their inbox was unreadable — holding it pending, not '
    'scoring it delivered (#7317, #8443)',
    category: LogCategory.system,
  );
  return const NIP17SendResult.failure(
    'Recipient DM inbox unreadable; published to the fallback pool',
    retryablePending: true,
  );
}

/// Who authored the kind-10050 a relay list is being read out of.
///
/// The two are admitted on different terms. Our own list may name the local
/// stack; a counterparty's may not name anything on this device's network.
enum _DmRelayListSource {
  /// The signed-in user's own kind-10050.
  selfAuthored,

  /// A counterparty's kind-10050, resolved to route a gift wrap to them.
  remote,
}

/// Terminal state of one delete-for-everyone delivery attempt.
enum DmMessageDeletionOutcome {
  /// A relay confirmed the wrap. The row is settled; stop re-driving.
  sent,

  /// Send policy blocked every failed recipient. Terminal, but not fully
  /// delivered — some recipients may already have received the retraction.
  /// The row records `deletion_blocked` rather than claiming full delivery.
  blocked,

  /// Nothing confirmed. The row stays pending for the next sweep.
  unconfirmed,

  /// Nothing to drive: no credentials, no row, no stored rumor, or no
  /// recipient. Not an attempt, so it does not consume a retry budget.
  unavailable,
}

/// A soft-deleted own message whose kind-5 wrap has not been confirmed,
/// projected from its `direct_messages` row for the retry sweep.
@immutable
class DmMessageDeletionRetryTarget {
  /// Construct a retry target.
  const DmMessageDeletionRetryTarget({
    required this.rumorId,
    required this.conversationId,
    required this.createdAt,
    this.retriesRanOut = false,
  });

  /// Rumor id of the deleted message — the argument
  /// [DmRepository.retryMessageDeletion] expects.
  final String rumorId;

  /// Conversation the message belongs to; the wrap recipients are resolved
  /// from its participant set.
  final String conversationId;

  /// Deleted message's `created_at` (unix seconds). Orders the sweep.
  final int createdAt;

  /// Whether an earlier run of automatic retries ran out without a relay
  /// confirming the retraction ([DmRepository.markMessageDeletionUnconfirmed]),
  /// so the sweep gives it a reduced allowance (#10012).
  final bool retriesRanOut;
}

/// Repository for NIP-17 direct message operations.
///
/// Manages the full DM lifecycle:
/// - **Receiving**: Subscribes to kind 1059 gift-wrap events, decrypts
///   through the three-layer encryption, and persists decrypted messages.
///   Supports both kind 14 (text) and kind 15 (file) messages.
/// - **Sending**: Delegates to [NIP17MessageService] for encryption and
///   publishing.
/// - **Querying**: Provides reactive streams for conversation lists and
///   individual conversation messages via Drift DAOs.
///
/// Accepts any [NostrSigner] implementation (local keys, Keycast RPC,
/// Amber, etc.) for NIP-17 gift-wrap decryption. The signer is held for
/// the lifetime of this object; callers should ensure the repository is
/// disposed when the user logs out.
///
/// ## Retention
///
/// Nothing here expires. No DM table is pruned by age or size: rows leave only
/// when the user removes a conversation, when an account is switched or signed
/// out, or when the account's data is deleted. `pending_gift_wraps` is the one
/// exception, bounded by its decrypt-attempt cap. A switch or sign-out keeps
/// the account's `conversations` rows, which hold its read state, until the
/// account is removed from the device or the device no longer knows it
/// (#10276).
///
/// That makes the **relay** the binding constraint on how long a message
/// survives, not this repository. NIP-59 makes storing a `kind:1059` optional
/// and tells relays to delete wraps addressed to a pubkey that requests a
/// NIP-62 vanish, so a copy this device drops may be unrecoverable rather than
/// merely re-fetched. [removeConversation]'s tombstone is written with that in
/// mind, and is why it must never be recorded for a conversation this device
/// does not actually have.
///
/// The full cross-store picture, including the server-side moderation DM log
/// that behaves in the opposite direction, is in `mobile/docs/DM_RETENTION.md`.
class DmRepository {
  /// Creates a [DmRepository] with the given dependencies.
  ///
  /// [errorReporter] is invoked from each DAO-bookkeeping swallow site
  /// (see [DmRepositoryErrorReporter] and `DmRepositoryReportableSites`)
  /// after the in-repo [Log.error] call. Defaults to `null` so existing
  /// test fixtures keep working without rewiring; production wires it
  /// through `dmRepositoryProvider` to forward to Crashlytics.
  ///
  /// The streams [watchWrapAudience] and [watchTypingActive] return must emit
  /// their current value as soon as they are listened to: typing waits for
  /// the first value of a chat's eligibility, which needs both, before it
  /// sends a signal.
  DmRepository({
    required NostrClient nostrClient,
    required DirectMessagesDao directMessagesDao,
    required ConversationsDao conversationsDao,
    OutgoingDmsDao? outgoingDmsDao,
    PendingGiftWrapsDao? pendingGiftWrapsDao,
    ProcessedGiftWrapsDao? processedGiftWrapsDao,
    Stream<DmWrapAudience?> Function(String owner)? watchWrapAudience,
    RemovedConversationsDao? removedConversationsDao,
    RemovedMessageIdsDao? removedMessageIdsDao,
    DmSyncState? syncState,
    AccountStateRepository? accountStateRepository,
    void Function(String owner, Future<void> Function() close)?
    onReadOwnerCreated,
    NIP17MessageService? messageService,
    String? userPubkey,
    NostrSigner? signer,
    RumorDecryptor? rumorDecryptor,
    Nip04Decryptor? nip04Decryptor,
    DmDecryptIsolateSpawner? decryptIsolateSpawner,
    DmVerifyIsolateSpawner? verifyIsolateSpawner,
    DmRepositoryErrorReporter? errorReporter,
    DmReactionsRepository? reactionsRepository,
    DmConversationRemovalPolicy? removalPolicy,
    bool Function()? receivesPeerRooms,
    String? dmInboxRelayUrl,
    List<String> dmInboxDiscoveryRelays = const <String>[],
    List<String> dmInboxLookupRelays = const <String>[],
    List<String> dmInboxTaggedRelays = const <String>[],
    Duration readMarkerDebounceDelay = _defaultReadMarkerDebounceDelay,
    Duration readStateRetryDelay = const Duration(seconds: 5),
    this.isShareRecipientHidden,
    this.isDmRecipientHidden,
    String Function()? sendBatchIdGenerator,
    String? environment,
    DmPushTickets? pushTickets,
    DmNotifyConfig? notify,
    DmNotifyRequestsDao? notifyRequestsDao,
    bool? Function()? ticketHandoffsEnabled,
    DmTypingPolicy? typingPolicy,
    Stream<bool> Function()? watchTypingActive,
    bool Function()? isTypingSendEnabled,
    Set<String> typingRelayAllowlist = const <String>{},
    @visibleForTesting DateTime Function() typingNow = DateTime.now,
    @visibleForTesting Duration Function()? typingMonotonicClock,
    @visibleForTesting DateTime Function() alertNow = DateTime.now,
    @visibleForTesting
    List<Duration> alertRetryDelays = _defaultAlertRetryDelays,
  }) : _nostrClient = nostrClient,
       _typingPolicy = typingPolicy ?? DmTypingPolicy.off,
       _watchTypingActive = watchTypingActive,
       _isTypingSendEnabled = isTypingSendEnabled ?? _neverSendTyping,
       _typingRelayAllowlist = typingRelayAllowlist,
       _typingNow = typingNow,
       _typingMonotonicClock = typingMonotonicClock,
       _pushTickets = pushTickets,
       _notify = notify,
       _notifyRequests = notifyRequestsDao,
       _ticketHandoffsEnabled = ticketHandoffsEnabled ?? _neverHandOffTickets,
       _alertNow = alertNow,
       _alertRetryDelays = alertRetryDelays,
       _readMarkerDebounceDelay = readMarkerDebounceDelay,
       _readStateRetryDelay = readStateRetryDelay,
       _directMessagesDao = directMessagesDao,
       _conversationsDao = conversationsDao,
       _outgoingDmsDao = outgoingDmsDao,
       _pendingGiftWrapsDao = pendingGiftWrapsDao,
       _processedGiftWrapsDao = processedGiftWrapsDao,
       _watchWrapAudience = watchWrapAudience,
       _removedConversationsDao = removedConversationsDao,
       _removedMessageIdsDao = removedMessageIdsDao,
       _syncState = syncState,
       _accountStateRepository = accountStateRepository,
       _readStateWriter = DmReadStateWriter(
         conversations: conversationsDao,
         syncState: syncState,
         onOwnerCreated: onReadOwnerCreated,
       ),
       _messageService = messageService,
       _userPubkey = userPubkey ?? '',
       _signer = signer,
       _rumorDecryptor = rumorDecryptor ?? GiftWrapUtil.getRumorEvent,
       _nip04Decryptor = nip04Decryptor,
       _decryptIsolateSpawner = decryptIsolateSpawner ?? DmDecryptIsolate.spawn,
       _verifyIsolateSpawner = verifyIsolateSpawner ?? DmVerifyIsolate.spawn,
       _errorReporter = errorReporter,
       _reactionsRepository = reactionsRepository,
       _removalPolicy = removalPolicy ?? allowAllConversationRemoval,
       _receivesPeerRooms = receivesPeerRooms ?? _neverReceivePeerRooms,
       _dmInboxRelayUrl = dmInboxRelayUrl,
       _dmInboxDiscoveryRelays = dmInboxDiscoveryRelays,
       _dmInboxLookupRelays = dmInboxLookupRelays,
       _dmInboxTaggedRelays = dmInboxTaggedRelays,
       _newSendBatchId = sendBatchIdGenerator ?? _defaultSendBatchId,
       _environment = environment;

  final NostrClient _nostrClient;
  final DirectMessagesDao _directMessagesDao;

  /// Decides whether outgoing rumors carry the `["signals","typing"]` marker
  /// and whether the typing read opens.
  final DmTypingPolicy _typingPolicy;

  /// Whether the host app lifecycle currently allows keeping the typing read
  /// open (false while `hidden`, `paused`, or `detached`). Each stream emits
  /// its current value on listen.
  final Stream<bool> Function()? _watchTypingActive;

  /// Whether typing signals may be sent now. It must be false whenever the
  /// account cannot sign right now, such as a restored session with no
  /// signer: it is asked before anything else, so a false answer costs no
  /// signer call and no lookup. Off unless the app supplies it.
  final bool Function() _isTypingSendEnabled;

  static bool _neverSendTyping() => false;

  /// The kinds of a message that restarts typing once the person's relay
  /// accepts it.
  static const Set<int> _typingMessageKinds = {
    EventKind.privateDirectMessage,
    EventKind.fileMessage,
  };

  /// Relays known to deliver typing wraps only to their recipients. Both
  /// typing inbox discovery and the signal itself are limited to these relays.
  /// A local URL is allowed only when configured here, as in the local stack.
  final Set<String> _typingRelayAllowlist;

  /// The clock typing signals are dated, spaced and aged by.
  final DateTime Function() _typingNow;

  /// A clock that cannot be set back, which times a typing signal's 30 s;
  /// `null` reads the device's.
  final Duration Function()? _typingMonotonicClock;

  /// Private DM push tickets. When provided, every outgoing 1:1 rumor carries
  /// the ticket for its recipient, and every decrypted 1:1 rumor's ticket is
  /// stored. Group rumors never carry one: members would see each other's.
  final DmPushTickets? _pushTickets;

  /// Asks a Divine relay to alert a recipient who gave this account a push
  /// ticket, once that relay confirms it stored the recipient's wrap. `null`,
  /// or switched off, signs no proof and sends no request.
  final DmNotifyConfig? _notify;

  /// The durable retry state of alert requests. Without it no alert is asked
  /// for: a request must be stored before its wrap's delivery is finalized.
  final DmNotifyRequestsDao? _notifyRequests;

  // Whether the alert store may hold a request of the signed-in account.
  // Assumed until a session start with alerts off has cleared it.
  bool _notifyRowsMayExist = true;

  /// Whether hidden ticket handoffs may be queued and sent, sampled per run
  /// and per delivery; `null` while that is not known yet, when queued
  /// handoffs wait. Off unless the app turns it on: how other NIP-17 clients
  /// treat the handoff rumor is not verified yet.
  final bool? Function() _ticketHandoffsEnabled;

  static bool _neverHandOffTickets() => false;

  /// Queued handoffs waiting for their turn on the background delivery tail,
  /// one at a time so a message sent meanwhile never waits behind them all.
  /// Each entry keeps the session it was queued in: a later session drops
  /// only the earlier sessions' entries.
  final List<({String rowId, int generation})> _handoffDeliveries = [];
  final Set<String> _resumedHandoffs = <String>{};

  /// The delivery on the tail now, or `null`. A token, so a delivery that
  /// settles after an account switch does not release the next session's.
  Object? _handoffPump;
  Completer<void>? _handoffsIdle;

  /// The handoff run in progress, for the session that started it.
  ({String owner, int generation, Future<int> run})? _handoffRun;
  bool _handoffRunAgain = false;
  StreamSubscription<void>? _handoffTriggers;
  StreamSubscription<String>? _handoffConversationWatch;
  Timer? _handoffTimer;
  int? _handoffTimerDueAt;

  /// Publish attempts after which a queued handoff that keeps failing is
  /// dropped. Its ticket is then sent again only on the resend schedule.
  @visibleForTesting
  static const int maxHandoffAttempts = 5;

  /// What a failed handoff row records. Never the error itself: it could
  /// quote the rumor, and the rumor carries the ticket.
  static const String _handoffFailedError = 'ticket handoff not delivered';

  /// The soonest a planned handoff rerun fires. Handoffs fall due hours or
  /// days apart, so the wait costs nothing, while it gathers contacts due
  /// seconds apart into one run and stops the rerun timer starting the
  /// planner more than once a minute, whatever the ticket store's clock does.
  static const Duration _minHandoffRerunDelay = Duration(minutes: 1);
  final ConversationsDao _conversationsDao;

  /// Optional DAO for the durable outgoing-DM queue. When provided,
  /// [sendMessage] enqueues a row before publishing so a crash mid-send
  /// leaves a recoverable trace; the retry service introduced later in
  /// the #3909 stack uses this same queue. Nullable to keep older test
  /// fixtures working without rewiring — when `null`, [sendMessage]
  /// keeps its previous direct-write behaviour.
  final OutgoingDmsDao? _outgoingDmsDao;

  /// Optional DAO for the durable failed-decrypt gift-wrap retry queue.
  /// When provided, gift wraps that fail NIP-44 decryption are persisted
  /// here (instead of being silently dropped) so [retryPendingDecryptions]
  /// can recover them on a later inbox open — the H2 resilience path for
  /// flaky remote-signer (Keycast RPC) decryption. Nullable to keep older
  /// test fixtures working without rewiring. See #5202.
  final PendingGiftWrapsDao? _pendingGiftWrapsDao;

  /// Optional dedup ledger for gift wraps whose decrypted rumor writes no
  /// `directMessages` row — reactions (kind 7), deletions (kind 5),
  /// unsupported kinds, cross-protocol duplicates, degenerate participant
  /// sets, and messages suppressed by a removed-conversation tombstone. The
  /// ledger also carries NIP-04 event ids suppressed by a tombstone, so both
  /// protocols treat replayed removed history as terminally processed.
  /// Consulted alongside [DirectMessagesDao.hasGiftWrap] in the pre-decrypt
  /// dedup so those wraps are not re-decrypted on every launch (a serial
  /// remote-signer RPC each). Nullable to keep older test fixtures working
  /// without rewiring. See #5452.
  final ProcessedGiftWrapsDao? _processedGiftWrapsDao;

  /// The owner's blocks, mutes and follows, `null` while unknown. Each stream
  /// emits its current value on listen.
  final Stream<DmWrapAudience?> Function(String owner)? _watchWrapAudience;

  /// Resolves only verified inbound rows belonging to the current account.
  Stream<DmWrapLookup> watchWrapLookup({
    required String ownerPubkey,
    required String giftWrapId,
  }) {
    if (ownerPubkey.isEmpty || ownerPubkey != _ownerPubkey) {
      return Stream.value(const DmWrapSuppressed());
    }
    return Rx.combineLatest2(
      _directMessagesDao.watchWrapTarget(
        ownerPubkey: ownerPubkey,
        giftWrapId: giftWrapId,
      ),
      _watchWrapAudience?.call(ownerPubkey) ??
          Stream<DmWrapAudience?>.value(null),
      (row, audience) => ownerPubkey == _ownerPubkey
          ? DmWrapLookup.fromRecord(row, ownerPubkey, audience)
          : const DmWrapSuppressed(),
    );
  }

  /// Durable owner-scoped removal markers. Relay events are replayable, so a
  /// hard delete without this ledger would restore the thread on restart.
  final RemovedConversationsDao? _removedConversationsDao;

  /// Ids of the messages and reactions removed with a conversation (#8179).
  /// They settle a later kind 5 naming one and keep a replay from storing it
  /// again. Nullable to keep older test fixtures working without rewiring;
  /// pass it with [DmReactionsRepository], which deletes the reactions whose
  /// ids are recorded.
  final RemovedMessageIdsDao? _removedMessageIdsDao;

  final DmSyncState? _syncState;
  final DmReadStateWriter _readStateWriter;

  DmReadWriteLease _readLease(String owner) {
    final generation = _resetGeneration;
    return _readStateWriter.lease(
      owner,
      () =>
          !_disposed && _resetGeneration == generation && _ownerPubkey == owner,
    );
  }

  /// Fences this provider's local read actions and drains issued writes.
  Future<void> closeLocalReadState() => _readStateWriter.close();
  final AccountStateRepository? _accountStateRepository;
  StreamSubscription<Map<String, Object?>>? _dismissalSubscription;
  Future<void> _dismissalTail = Future<void>.value();

  void _listenForDismissals() {
    final state = _accountStateRepository;
    if (state == null || state.pubkey != _ownerPubkey) return;
    _dismissalSubscription ??= state.changes.listen((_) {
      unawaited(_applyAccountDismissals());
    });
    unawaited(_applyAccountDismissals());
  }

  Future<void> _applyAccountDismissals({
    String? conversationId,
    String? ownerPubkey,
    bool migrateLegacy = true,
  }) {
    final state = _accountStateRepository;
    final owner = ownerPubkey ?? _ownerPubkey;
    if (state == null ||
        owner == null ||
        state.pubkey != owner ||
        _ownerPubkey != owner) {
      return Future<void>.value();
    }
    final lease = _readLease(owner);
    Future<void> reconcile() async {
      if (!lease.isCurrent) {
        return;
      }
      final rows = <ConversationRow>[];
      if (conversationId == null) {
        // Only a dismissed row has a choice to migrate below.
        if (migrateLegacy) {
          rows.addAll(
            await _conversationsDao.getDismissedConversations(
              ownerPubkey: owner,
            ),
          );
        }
      } else {
        final row = await _conversationsDao.getConversation(
          conversationId,
          ownerPubkey: owner,
        );
        if (row != null) rows.add(row);
      }
      final tupleKeys = {
        for (final row in rows) _participantTupleKey(row.participantPubkeys),
      };
      final seeds = <String, Object?>{};
      for (final row in rows) {
        final key = _participantTupleKey(row.participantPubkeys);
        if (!migrateLegacy ||
            key == null ||
            state.contains(key) ||
            !row.isDismissed) {
          continue;
        }
        final local = await _conversationsDao.getDismissal(
          row.id,
          ownerPubkey: owner,
        );
        if (local != null) {
          seeds[key] = {
            'through': local.boundaryTimestamp,
            'known': (jsonDecode(local.knownMessageIds) as List).cast<String>(),
          };
        }
      }
      if (!lease.isCurrent) {
        return;
      }
      if (seeds.isNotEmpty) await lease.write(() => state.seed(seeds));
      final entries = conversationId == null
          ? state.values.entries
          : <MapEntry<String, Object?>>[
              for (final key in tupleKeys)
                if (key != null && state.contains(key))
                  MapEntry(key, state.value(key)),
            ];
      for (final entry in entries) {
        if (!lease.isCurrent) {
          return;
        }
        final participants = entry.key.split(',');
        if (participants.length < 2 || !participants.contains(owner)) continue;
        final value = entry.value;
        if (value == null) {
          await lease.write(
            () => _conversationsDao.applySyncedDismissal(
              computeConversationId(participants),
              ownerPubkey: owner,
              dismissed: false,
            ),
          );
        } else if (value is Map &&
            value['through'] is int &&
            value['known'] is List) {
          final known = value['known'] as List;
          if (known.any((id) => id is! String)) continue;
          await lease.write(
            () => _conversationsDao.applySyncedDismissal(
              computeConversationId(participants),
              ownerPubkey: owner,
              dismissed: true,
              boundaryTimestamp: DmClock.now().atMostNow(
                value['through'] as int,
              ),
              knownMessageIds: known.cast<String>().toSet(),
              ignoreOwnMessages: isRemovalProtectedParticipants(participants),
            ),
          );
        }
      }
    }

    // Ingest already owns a Drift transaction. Waiting behind an outside
    // reconciliation here would wait for the transaction's own database lock.
    if (conversationId != null) return reconcile();
    final result = _dismissalTail.then((_) => reconcile());
    return _dismissalTail = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {
        Log.error(
          'DM dismissal reconciliation failed: $error',
          category: LogCategory.system,
          error: error,
          stackTrace: stack,
        );
      },
    );
  }

  /// A projection failure cannot undo a committed message or its ledger.
  Future<void> _applyAccountDismissalsAfterCommit({
    required String conversationId,
    required String ownerPubkey,
  }) async {
    try {
      await _applyAccountDismissals(
        conversationId: conversationId,
        ownerPubkey: ownerPubkey,
      );
    } on Object catch (error, stackTrace) {
      // Legacy/cache choices remain available to a later reconciliation. Do
      // not misclassify this as a rolled-back message or skip sync cursors.
      Log.warning(
        'Post-commit DM dismissal reconciliation failed; '
        'message retained (${error.runtimeType})',
        category: LogCategory.system,
        stackTrace: stackTrace,
      );
    }
  }

  NIP17MessageService? _messageService;
  String _userPubkey;
  NostrSigner? _signer;
  RumorDecryptor _rumorDecryptor;

  /// Latches true once the active signer's keycast is found not to support the
  /// `nip17_unwrap_batch` verb, so the drain stops probing it and uses the
  /// per-wrap fallback pool for the rest of the session. Reset when the signer
  /// changes. See #5471.
  bool _batchUnwrapUnsupported = false;
  Nip04Decryptor? _nip04Decryptor;
  final DmDecryptIsolateSpawner _decryptIsolateSpawner;
  final DmVerifyIsolateSpawner _verifyIsolateSpawner;
  final DmRepositoryErrorReporter? _errorReporter;

  /// Optional sibling repository for NIP-25 reactions on DMs. When wired,
  /// [_handleGiftWrapEvent] routes kind-7 rumors to it instead of
  /// persisting them as DMs. Nullable to keep existing tests working
  /// without rewiring; production injects it via `dmRepositoryProvider`.
  final DmReactionsRepository? _reactionsRepository;

  /// Which peers hold a conversation this repository refuses to remove.
  ///
  /// Injected so the package never learns Divine's own pubkeys. Defaults to
  /// [allowAllConversationRemoval], so a fixture that wires nothing behaves as
  /// it did before the policy existed; production injects the moderation
  /// identities via `dmRepositoryProvider`.
  final DmConversationRemovalPolicy _removalPolicy;

  /// Whether a peer's rumor may open a room this install does not hold yet
  /// (#7338). Read on every rumor, so a runtime switch applies to the next
  /// one. Off, such a rumor stays in the 1:1 with its sender, as it did before
  /// rooms were received. Defaults to off; production passes the
  /// `groupMessages` flag, which gates starting a room too.
  final bool Function() _receivesPeerRooms;

  static bool _neverReceivePeerRooms() => false;

  /// The stable relay URL advertised by the kind-10050 publish (the
  /// environment's canonical DM relay, mirroring the kind-10002 bootstrap).
  /// `null` in fixtures that don't exercise the publish; when `null`,
  /// [ensureDmRelayListPublished] is a no-op (nothing to advertise).
  ///
  /// This is the primary `relay` tag in the published list and the relay whose
  /// `OK` decides success — it is where Divine always reads.
  final String? _dmInboxRelayUrl;

  /// Extra relays the kind-10050 EVENT is published to so third-party senders
  /// can discover it. The tagged subset also belongs in Divine's active pool
  /// so the session reads every relay it advertises; discovery-only relays
  /// receive the event but are not advertised.
  ///
  /// Discovery publication is best-effort by construction. A relay here that
  /// refuses kind 10050 is
  /// logged once and otherwise ignored: it neither fails the publish nor
  /// blocks the idempotence flag, so it can never cause a republish loop.
  final List<String> _dmInboxDiscoveryRelays;

  /// Read-only indexers used to locate somebody else's kind-10050.
  /// Kept separate from [_dmInboxDiscoveryRelays], whose members are selected
  /// because they accept publication of Divine's own list. Read coverage and
  /// write acceptance are different relay capabilities (#7317). Only the ones
  /// the client admits are asked, so a build locked to its own relay host asks
  /// none and the pool's answer decides (#10148).
  final List<String> _dmInboxLookupRelays;
  final List<String> _dmInboxTaggedRelays;

  /// Whether the share sheet would hide a recipient now; checked again each
  /// time a share-sheet share is sent or replayed. Other DMs never consult it,
  /// because the app wires it to feed filtering, which includes other
  /// people's block and mute lists.
  final bool Function(String recipient)? isShareRecipientHidden;

  /// Whether the sender hid a recipient from DMs, by a block or a mute, or
  /// `null` when that account's DM hide state is not ready yet (e.g. during
  /// an account switch or while a DM-hide write is committing). A queued or
  /// new 1:1 message to a hidden recipient is withheld: nothing more is sent
  /// to them, while the sender's own copy still is (#8353). While `null`,
  /// sends defer without publishing, withholding, or charging retry budget.
  /// Group sends never consult it (#10150), and neither do video shares, which
  /// [isShareRecipientHidden] already refuses.
  final bool? Function(String owner, String recipient)? isDmRecipientHidden;

  NIP17SendResult? _shareRefusal(bool isVideoShare, String recipient) =>
      isVideoShare && (isShareRecipientHidden?.call(recipient) ?? false)
      ? const NIP17SendResult.blocked(
          'Recipient is unavailable',
          disposition: NIP17BlockedSendDisposition.retain,
        )
      : null;

  FutureOr<NIP17SendResult?> Function()? _beforeDirectPublish({
    required bool isVideoShare,
    required bool isGroupRow,
    required String recipient,
    required String owner,
    required int generation,
    required String rumorId,
  }) {
    if (isVideoShare) {
      return () {
        if (_ingestSessionEnded(owner, generation)) {
          return _queuedForDelivery(rumorId);
        }
        return _shareRefusal(true, recipient);
      };
    }
    if (isGroupRow || isDmRecipientHidden == null) return null;
    return () async {
      if (_ingestSessionEnded(owner, generation)) {
        return _queuedForDelivery(rumorId);
      }
      final hiddenState = _dmHiddenState(recipient, owner: owner);
      if (hiddenState == true) {
        return _hiddenRecipientRefusal;
      }
      if (hiddenState == null) {
        return _hiddenStatePendingDeferral;
      }
      final dao = _outgoingDmsDao;
      if (dao != null) {
        final liveRow = await dao.getById(rumorId);
        if (_ingestSessionEnded(owner, generation)) {
          return _queuedForDelivery(rumorId);
        }
        if (liveRow?.recipientWrapStatus == OutgoingWrapStatus.withheld) {
          return _hiddenRecipientRefusal;
        }
      }
      return null;
    };
  }

  /// The app environment stamped on queued DMs to keep retries in the same
  /// environment (#10148). Null retains the legacy unstamped behavior.
  final String? _environment;

  /// Mints the durable, collision-proof identity for one send invocation.
  /// Group sends share it across the fan-out. Injected so tests can pin a
  /// deterministic value; production defaults to [_defaultSendBatchId]
  /// (256 bits of secure random).
  final String Function() _newSendBatchId;

  StreamSubscription<Event>? _giftWrapSubscription;

  /// The live kind-5 read, opened once [_giftWrapSubscription]'s stored
  /// events end or its hold limit passes, and ended with it. A refusal from
  /// every relay ends it alone.
  StreamSubscription<Event>? _deletionsSubscription;

  /// The live subscription's progress through stored events, or null while
  /// not listening. See [_LiveCatchUp].
  _LiveCatchUp? _liveCatchUp;

  /// Whether a walk of the account's catch-up debt is running. See
  /// [_readCatchUpDebt].
  bool _readingCatchUpDebt = false;

  /// How far below the newest processed wire stamp the live subscription's
  /// `since:` starts, so a gift wrap backdated by up to NIP-17's two days is
  /// still asked for.
  static const int _sinceOverlapSeconds = 2 * 86400;

  /// How far below the live window's start [_requeryBelowWindowIfDue] asks.
  static const int _belowWindowRequeryDepthSeconds = 7 * 86400;

  /// How long a finished [_requeryBelowWindowIfDue] waits before the next.
  static const int _belowWindowRequeryIntervalSeconds = 86400;

  /// The deepest [_requeryBelowWindowIfDue] reads below the live window's
  /// start, however far below it the last finished run read.
  static const int _belowWindowRequeryMaxDepthSeconds = 30 * 86400;

  /// How long [_requeryBelowWindowIfDue] waits after starting a run, finished
  /// or not, before it starts another.
  static const int _belowWindowRequeryRetrySeconds = 3600;

  /// How long a catch-up may hold wire stamps back before the newest one
  /// handled is saved anyway.
  ///
  /// A relay that never finishes sending stored events would otherwise stop
  /// the window from moving for the whole session, and each launch would ask
  /// for a longer window. Saving at the limit is the behaviour from before
  /// the hold (#10191), so it is never worse than that.
  ///
  /// A relay that already sent a batch that may have stopped at its result
  /// cap is recorded as catch-up debt before the limit saves, so the part it
  /// withheld is still read afterwards (#10192).
  static const _storedEventsHoldLimit = Duration(minutes: 2);
  Timer? _reconnectTimer;

  /// Pending retries of legacy kind-4 copies no relay accepted, with the copy
  /// each will republish. Cancelled by [stopListening] and [_resetState], so
  /// no retry outlives the session that signed its copy (#8506).
  final Map<Timer, _Nip04Copy> _nip04CopyRetryTimers = {};

  /// The pending retry of each recipient wrap's alert request the notify
  /// relay asked to have tried again, by wrap id: at most one per wrap, and
  /// only it posts that request until it fires. Cancelled by [stopListening]
  /// and [_resetState].
  final Map<String, Timer> _alertRetryTimers = {};

  /// A restored request may still be waiting for another instance's watcher.
  /// Re-read it when its persisted ACK window closes.
  final Map<String, ({int deadline, Timer timer})> _alertAckDeadlines = {};
  final DateTime Function() _alertNow;

  /// How many watches for the Divine relay's `OK` are running per recipient
  /// wrap. A retry of the same wrap can start one while an earlier one still
  /// runs. A delivered request waits while any runs. Bounded by
  /// [dmNotifyAckWindow]: each count drops when its watch ends. Cleared by
  /// [_resetState].
  final Map<String, int> _liveAckWatches = {};

  /// How many sends per recipient wrap have built its request and not yet
  /// decided whether to store it. An ACK or a miss is remembered only while
  /// one is undecided or the request is stored. Cleared by [_resetState].
  final Map<String, int> _undecidedNotifyStores = {};

  /// Recipient wraps the Divine relay accepted before their request was
  /// stored, consumed when it is or when it is not kept. Wrap ids only.
  final Set<String> _ackedNotifyWraps = {};

  /// Recipient wraps whose alert request is being posted, so two triggers
  /// never post it twice at once. Each entry leaves when its post ends.
  final Set<(int, String)> _notifyInFlight = {};

  /// Backoff retry for deferred history drains. A relay reconnect cancels it,
  /// except while an ambiguous recovery refusal awaits confirmation: a
  /// non-confirming sweep can then run while this timer remains armed, because
  /// the timer is the only delayed opportunity that can confirm the refusal.
  /// The finite delay list bounds consecutive no-progress deferrals; durable
  /// cursor progress or completion replenishes the budget. #9030.
  Timer? _drainRetryTimer;
  int _automaticDrainRetryCount = 0;
  bool _historyDrainCanConfirmRefusal = false;
  bool _pendingRefusalConfirmation = false;
  bool _confirmationWindowRelayEdgeUsed = false;

  /// Refusal signatures captured when the confirmation timer was armed.
  /// A later non-confirming sweep can replace [_previousRecoveryRefusals]; the
  /// armed timer must not treat that new signature as already delayed.
  Set<String> _armedRecoveryRefusals = {};

  /// Ambiguous relay refusal signatures from the previous sweeps of the
  /// end-of-drain recovery passes (outgoing NIP-04, deletions). A matching
  /// refusal must recur after a deferred drain retry before it can count as
  /// an exhausted relay for history completion.
  Set<String> _previousRecoveryRefusals = {};

  /// Replenishes deferred retries only after the drain durably made progress.
  ///
  /// An authoritative empty gift-wrap page is not enough on its own: the
  /// outgoing NIP-04 and deletion recovery passes can still fail immediately
  /// afterward. Resetting before those passes would turn a permanent outage
  /// of either into an unbounded sequence of first-delay retries.
  void _resetAutomaticDrainRetriesAfterProgress() {
    _automaticDrainRetryCount = 0;
  }

  /// One-shot relay-status listener armed by a deferred history drain, so
  /// the drain resumes when a relay connects instead of waiting for the next
  /// inbox open. See [_resumeDrainWhenRelayConnects].
  StreamSubscription<Map<String, RelayConnectionStatus>>?
  _drainRelayReadySubscription;
  late bool _disposed = false;

  /// Guards against a double-subscribe race: [startListening] now awaits the
  /// user's own kind-10050 resolution before opening the live subscription,
  /// so a concurrent call could otherwise slip past the
  /// `_giftWrapSubscription == null` check during that await. See #4974.
  bool _subscribing = false;

  /// Monotonic session-identity token. Bumped at the start of [_resetState]
  /// (account switch / logout) so any `await` that began under the previous
  /// session can detect the switch on resume and bail instead of acting on a
  /// stale `_userPubkey` (e.g. opening the live subscription with the old
  /// user's filter, or completing an RC3 publish for the wrong session).
  /// See #4974.
  int _resetGeneration = 0;

  /// Memoized resolution of the CURRENT user's own kind-10050 DM inbox
  /// relays (#4974 RC2). Resolved at most once per session and shared by the
  /// live subscription, the self-copy and the history drain, which reads it
  /// to know which relays to ask and page; the drain and the RC3 existence
  /// check make their own authoritative reads. `null` until first requested.
  /// Cleared in [_resetState] so it never leaks across an account switch. A
  /// `found`/`absent` outcome is cached so reconnects don't re-query; a
  /// `failed` (transient relay error) outcome is NOT cached — the memo is
  /// cleared once it resolves so the next caller re-queries.
  Future<_OwnDmInboxRead>? _ownInboxFuture;

  /// Debounced cross-device DM read-state marker publish (#4977). Reading a
  /// conversation advances its read cursor and schedules this; a burst of
  /// reads (e.g. paging through many threads) coalesces into ONE self-encrypted
  /// kind-30078 marker publish — bounding 1059 accumulation, metadata cadence,
  /// and the relay's 60-events/min/pubkey rate limit. Cancelled on reset/stop.
  Timer? _readMarkerDebounce;
  final Duration _readMarkerDebounceDelay;
  static const _defaultReadMarkerDebounceDelay = Duration(seconds: 3);

  /// Rumor tag key carrying the per-send token that [sendMessage] and
  /// [sendGroupMessage] both mint. Client-internal: injected only so two
  /// identical sends in the same Unix second produce distinct rumor ids.
  /// Divine's own receive path and other clients ignore unrecognised rumor
  /// tags, so it is inert on the wire.
  static const String _sendBatchTagKey = dmSendBatchTagKey;

  /// Default [_newSendBatchId]: a 256-bit secure-random, event-id-shaped hex
  /// token. Independent of rumor content, so two byte-identical same-second
  /// sends never share a token.
  static String _defaultSendBatchId() {
    const hexDigits = '0123456789abcdef';
    final random = Random.secure();
    return String.fromCharCodes(
      List<int>.generate(64, (_) => hexDigits.codeUnitAt(random.nextInt(16))),
    );
  }

  static final _sendBatchIdPattern = RegExp(r'^[0-9a-f]{64}$');

  /// How many distinct deferred wrapped deletions are logged per session. The
  /// capture ring keeps every line whatever the level and a sender chooses the
  /// ids, so a flood of unresolvable retractions must not be able to fill it.
  static const int maxLoggedDeferredDeletions = 64;

  /// How many kind-5 deletions naming a message not stored yet are held in
  /// memory, one per message each names, until that message is stored. A
  /// sender chooses those targets, so past this the oldest is dropped.
  static const int maxHeldEarlyDeletions = 256;

  /// Most participants, sender included, a received rumor may name and still be
  /// filed as a room. NIP-17 advises another messaging scheme for a group of
  /// more than 10; beyond it a rumor costs the stored participant list, the
  /// reply fan-out and one new request row per set a hostile sender varies,
  /// so it stays in the 1:1 with its sender (#7338).
  static const int maxRoomParticipants = 10;

  /// Durable queue handle for one recipient of a group send.
  ///
  /// A group send wraps ONE shared rumor for every recipient (#8188), so the
  /// rumor id no longer identifies a single queue row — but `outgoing_dms`
  /// tracks delivery PER RECIPIENT, and `enqueue` is `insertOrIgnore`, which
  /// would silently drop the siblings rather than throw.
  ///
  /// This needs no migration: nothing reads the column's format. Every
  /// consumer treats it as an opaque handle: `recoverFullSend` takes the rumor
  /// from `row.rumorEventJson` and the recipient from `row.recipientPubkey`,
  /// while `recoverSelfWrap` resolves the same row after partial delivery. A
  /// 64-hex rumor id can never contain `:`, so group handles and the plain 1:1
  /// ids (and any row written before this change) stay in disjoint keyspaces —
  /// the same property `ConversationState._batchKeyOf` already relies on.
  static String _groupQueueId(String rumorId, String recipientPubkey) =>
      '$rumorId:$recipientPubkey';

  /// Whether [value] is a well-formed batch token — the 64-char lowercase-hex
  /// shape [_defaultSendBatchId] mints. Ingest only stamps a self-wrap's
  /// `batch` tag onto the persisted row when it matches, keeping the batch-id
  /// keyspace disjoint from the legacy (content, createdAt) dedup tuple.
  static bool _isValidSendBatchId(String value) =>
      _sendBatchIdPattern.hasMatch(value);

  static const _readMarkerDTag = 'divine/dm-read/v1';

  /// Read cursors applied per transaction: enough that a long list tells
  /// watchers rarely, few enough not to hold up other writes.
  static const _readCursorBatchSize = 100;

  /// The tag every report the app sends to moderation carries.
  static const _reportTypeTag = 'report_type';

  /// Read cursors parsed from a restored marker whose conversation row did not
  /// exist yet, keyed by conversation id → max read timestamp. Either the live
  /// subscription or the drain can process a marker before its messages.
  /// [_applyQueuedReadCursor] applies an entry as soon as an ingested message
  /// creates or updates the row; the drain's completion flushes every entry,
  /// which covers rows created any other way. Cleared on reset. A kill before
  /// the row arrives loses the entry, until the conversation is read again or
  /// a later marker names it; one that is full can leave it out.
  final Map<String, int> _pendingReadCursors = {};

  /// A single long-lived decrypt isolate, alive only for the duration of a
  /// history drain. Spawned in [_runHistoryDrain] for local-key signers and
  /// killed in its `finally`, so a large backfill pays one isolate spawn
  /// instead of one per chunk and the resident private key is reclaimed when
  /// the drain ends. `null` outside a drain or for remote/test signers. See
  /// PR #5405 review / #5391.
  DmDecryptWorker? _drainDecryptIsolate;

  /// A single long-lived, KEY-LESS verify isolate so the per-event id +
  /// Schnorr verification in `GiftWrapUtil.getRumorEvent` runs off the main
  /// isolate. Spawned on demand via [_ensureVerifyIsolate] — at drain start
  /// for remote signers and lazily on the first live-subscription / retry
  /// wrap — and kept until [stopListening] (the production disposal path:
  /// dmRepositoryProvider rebuilds dispose the old repository through it)
  /// or account switch ([_resetState]).
  ///
  /// Originally drain-scoped (#5424), which left every wrap arriving
  /// OUTSIDE a drain verifying inline: two pure-Dart Schnorr verifies
  /// (~20ms of BigInt math) per wrap on the main isolate — 47% of
  /// main-isolate CPU in on-device profiling of a live DM burst. The worker
  /// holds no key (unlike [_drainDecryptIsolate], whose teardown reclaims
  /// the resident private key), so keeping it alive costs one idle isolate.
  /// `null` until first needed or when the spawn failed.
  DmVerifyWorker? _verifyIsolate;

  /// In-flight [_ensureVerifyIsolate] spawn, so concurrent wraps share one
  /// spawn instead of racing several.
  Future<DmVerifyWorker?>? _verifyIsolateSpawn;

  /// Set when a verify-isolate spawn failed; suppresses per-wrap respawn
  /// attempts (and their log spam) until the next account switch. Wraps
  /// verify inline in that state, unchanged.
  bool _verifyIsolateSpawnFailed = false;

  /// Returns the shared key-less verify isolate, spawning it on first use.
  ///
  /// Returns `null` (callers verify inline) when the spawn fails or when the
  /// user switched while spawning; a worker spawned for a stale user is
  /// closed, never installed.
  Future<DmVerifyWorker?> _ensureVerifyIsolate() {
    final existing = _verifyIsolate;
    if (existing != null) return Future.value(existing);
    if (_verifyIsolateSpawnFailed) return Future<DmVerifyWorker?>.value();
    return _verifyIsolateSpawn ??= _spawnVerifyIsolate();
  }

  Future<DmVerifyWorker?> _spawnVerifyIsolate() async {
    final pubkey = _userPubkey;
    // Session token guard: [stopListening] closes the worker but leaves
    // _userPubkey/_disposed untouched, so a spawn in flight across a stop
    // would re-install a worker nothing ever closes. The generation bump in
    // stopListening/_resetState invalidates such a spawn; the late worker is
    // closed, never installed.
    final generation = _resetGeneration;
    try {
      final spawned = await _verifyIsolateSpawner();
      if (_disposed ||
          _userPubkey != pubkey ||
          _resetGeneration != generation) {
        spawned.close();
        return null;
      }
      _verifyIsolate = spawned;
      return spawned;
    } on Object catch (e, stackTrace) {
      _verifyIsolateSpawnFailed = true;
      Log.error(
        'DM verify isolate spawn failed; validating on main isolate: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    } finally {
      _verifyIsolateSpawn = null;
    }
  }

  /// Serializes event processing so concurrent subscription events
  /// never race into the dedup/insert path.
  Future<void>? _eventLock;

  /// Preserves subscription ordering while gift-wrap decryption runs outside
  /// [_eventLock]. A suspended remote signer must not block account cleanup;
  /// generation checks prevent its late result from entering persistence.
  Future<void>? _giftWrapProcessingLock;

  /// Burst-arriving live kind-1059 gift wraps coalesced for batched dedup so a
  /// reconnect replay of already-processed wraps runs 2 SQLite `IN` queries
  /// instead of 2×N sequential single-row lookups.
  final List<({Event event, _LiveCatchUp? deferWireTo, Completer<void> done})>
  _pendingLiveGiftWraps = [];
  bool _liveGiftWrapFlushScheduled = false;
  static const int _liveGiftWrapBatchMax = 64;

  /// Rooms holding a reply to a message [_roomsAwaitingOwner] does not have
  /// yet, by that message's id. Such a reply is filed as a room because its
  /// parent is unknown; the parent's arrival is the moment to look again
  /// (#10037). Read from the database once per account, then kept current by
  /// the receive path, because `reply_to_id` has no index to ask by.
  final Map<String, Set<String>> _roomsAwaitingReplyTarget = {};
  String? _roomsAwaitingOwner;
  Future<void> _roomsAwaitingLoad = Future<void>.value();

  /// Tracks the first post-auth cleanup pass so conversation queries can avoid
  /// emitting stale denormalized previews before repairs land.
  Future<void>? _postAuthMaintenance;

  /// The owner [_postAuthMaintenance] was started for, so a run is not
  /// repeated for the same identity and is not reused across an account
  /// switch that left the credentials untouched.
  String? _maintenanceOwner;

  /// The in-flight one-time history drain, shared by concurrent callers so
  /// repeated [backfillHistoryIfNeeded] calls (e.g. every inbox open) never
  /// launch overlapping drains. Cleared when the drain settles.
  Future<void>? _historyDrain;

  /// The reads of the restore and the catch-up walk in this session. Ending
  /// it closes every one still waiting on a relay, so a stop is not held up
  /// to [DmHistoryDrainConfig.pageReadCap] by a slow page (#9472), and a read
  /// abandoned by the stop cannot outlive it under a subscription id the next
  /// session reuses.
  ReadScope _sessionReads = ReadScope();

  /// The in-flight failed-decrypt retry pass, shared by concurrent callers so
  /// repeated [retryPendingDecryptions] calls (every inbox open, plus
  /// load-more / blocklist re-dispatches) never run overlapping passes that
  /// would double the Keycast RPC decrypts or race the per-wrap attempt
  /// counter. Cleared when the pass settles. See #5202.
  Future<void>? _pendingDecryptRetry;

  /// Count of in-flight recovery operations doing real work — history-drain
  /// paging and failed-decrypt replay passes. Drives [isRecoveringHistory] /
  /// [historyRecoveryStream] so the inbox can show a restore progress
  /// indicator while a reinstall backfill runs (it can take a while on
  /// remote-signer accounts that decrypt each wrap over RPC). See #5202.
  int _activeRecoveryOps = 0;
  final StreamController<bool> _recoveryStateController =
      StreamController<bool>.broadcast();

  /// Fires whenever a send, deletion, or recovery leaves durable outgoing work
  /// behind — a soft-unconfirmed publish, a hard failure, a partial delivery
  /// whose self-wrap is still missing, or a pending message deletion. The retry
  /// service listens and bootstraps its in-session follow-up sweep. Without
  /// this, a row created while the app stays foregrounded on stable
  /// connectivity sat pending (a delivered-looking bubble) until the next
  /// background/
  /// foreground flip or connectivity change.
  ///
  /// Some emissions fire from inside a database transaction, so listeners
  /// MUST NOT touch the database synchronously — schedule work (e.g. arm a
  /// timer) instead.
  final StreamController<void> _retryableWorkController =
      StreamController<void>.broadcast();

  /// See [_retryableWorkController]. App-scoped like [historyRecoveryStream];
  /// never closed.
  Stream<void> get retryableOutgoingWork => _retryableWorkController.stream;

  /// Each room [_dissolveRoomOfMentions] took apart, with the conversations
  /// its messages went to. App-scoped like [historyRecoveryStream]; never
  /// closed.
  final StreamController<({String roomId, Set<String> movedTo})>
  _refiledRoomsController =
      StreamController<({String roomId, Set<String> movedTo})>.broadcast();

  /// Emits the conversations the messages of [conversationId] went to when it
  /// is taken apart: every message in it turned out to answer a smaller
  /// conversation, so it was never a room (#10037). A screen showing it has
  /// nothing left to show there.
  Stream<Set<String>> watchRefiledFrom(String conversationId) =>
      _refiledRoomsController.stream
          .where((refiled) => refiled.roomId == conversationId)
          .map((refiled) => refiled.movedTo);

  void _notifyRetryableWork() {
    if (!_retryableWorkController.isClosed) {
      _retryableWorkController.add(null);
    }
  }

  /// Per-row recovery attempts currently in flight, keyed by primitive
  /// (`full:<id>` / `self:<id>`), and the `full:` keys a group send reserves
  /// for its rows before attempting them ([_holdRecoveryKey]). A manual Resend
  /// and a sweep pass can race [recoverFullSend] on the same queue row: the
  /// second entrant would only duplicate signer round-trips and wire copies
  /// (receiver-side rumor-id dedup absorbs them) and then trip the cancel
  /// interlock in the winner's shadow. The second entrant instead JOINS the
  /// in-flight attempt — it awaits the stored future and returns that attempt's
  /// real outcome. The previous shape (an instant synthetic retryable-pending
  /// failure) made a manual Resend racing the 30s sweep a silent no-op: nothing
  /// was published, no feedback surfaced, and the user read it as "resend does
  /// nothing" (#6046).
  final Map<String, Future<NIP17SendResult>> _recoveriesInFlight =
      <String, Future<NIP17SendResult>>{};

  /// Group send batches whose own copy this account's session published
  /// (#10016). A cancel can take every row that would record it.
  final Set<String> _publishedBatchOwnCopies = <String>{};

  /// Rumor ids whose ORIGINAL [sendMessage] attempt is still running. Its
  /// queue row stays `pending` from enqueue until the attempt finalizes,
  /// which the row alone cannot tell apart from a send that ended held and
  /// needs the user, so [watchPendingCollaboratorInviteGroups] hides these
  /// (#10005). Recoveries are deliberately not tracked: the banner's own
  /// Retry is one, and hiding its invites mid-retry would tear down the
  /// banner that reports the result.
  final Set<String> _originalSendsInFlight = <String>{};

  /// Fires when [_originalSendsInFlight] changes. App-scoped like
  /// [_retryableWorkController]; never closed.
  final StreamController<void> _originalSendsInFlightChanged =
      StreamController<void>.broadcast();

  void _setOriginalSendInFlight(String rumorId, {required bool inFlight}) {
    if (inFlight) {
      _originalSendsInFlight.add(rumorId);
    } else {
      _originalSendsInFlight.remove(rumorId);
    }
    if (!_originalSendsInFlightChanged.isClosed) {
      _originalSendsInFlightChanged.add(null);
    }
  }

  /// Message retractions have their own result type, but need the same
  /// per-rumor join: a tap on Try again can race the background sweep.
  final Map<String, Future<DmMessageDeletionOutcome>>
  _messageDeletionRecoveriesInFlight =
      <String, Future<DmMessageDeletionOutcome>>{};

  /// Runs [attempt] under the per-row in-flight key [key], or joins an
  /// attempt already running under the same key. Exceptions propagate to
  /// every joiner (both callers handle the documented [StateError] /
  /// [ArgumentError] contract).
  ///
  /// The queue row's finalization belongs to whichever caller RAN the
  /// attempt. A joiner receives an outcome the owner has already recorded
  /// against the row — [_recoverFullSendLocked] and [sendMessage]'s
  /// registered attempt finalize every branch inside their bodies — so a
  /// joiner that finalized again would charge one underlying attempt twice
  /// (#8619). [sendGroupMessage] holds its rows' `full:` keys with
  /// [_holdRecoveryKey] instead, so it never joins a recovery of its own
  /// rows.
  Future<NIP17SendResult> _joinOrStartRecovery(
    String key,
    Future<NIP17SendResult> Function() attempt,
  ) {
    final existing = _recoveriesInFlight[key];
    if (existing != null) return existing;
    final future = attempt();
    _recoveriesInFlight[key] = future;
    return future.whenComplete(() => _recoveriesInFlight.remove(key));
  }

  /// Holds [key] for an attempt the caller will run later, so a
  /// [recoverFullSend] that lands in between joins it rather than publishing.
  ///
  /// Returns the release, to call on every path or a joiner waits forever:
  /// with the row's final outcome once the row is finalized, or with a
  /// failure when the send throws first. It frees the key before handing
  /// the outcome to joiners, so a retry made by anyone who
  /// already has the outcome runs its own attempt instead of joining this
  /// finished one. Calls after the first do nothing.
  void Function(NIP17SendResult) _holdRecoveryKey(String key) {
    assert(
      !_recoveriesInFlight.containsKey(key),
      'a send holds a key nothing else can hold yet',
    );
    final completer = Completer<NIP17SendResult>();
    final held = completer.future;
    _recoveriesInFlight[key] = held;
    return (outcome) {
      if (completer.isCompleted) return;
      if (identical(_recoveriesInFlight[key], held)) {
        final _ = _recoveriesInFlight.remove(key);
      }
      completer.complete(outcome);
    };
  }

  /// Broadcasts the user's pubkey whenever credentials are attached.
  ///
  /// Consumers that classify rows by identity (e.g. the conversation-list
  /// "Message requests" split) must re-run when this fires, otherwise a cold
  /// start can classify with a signed-out empty pubkey — which fails to filter
  /// self out of a conversation's participants, making every 1:1 look like a
  /// group and land in Message Requests. See #5374.
  final StreamController<String> _userPubkeyController =
      StreamController<String>.broadcast();

  /// User-scoped subscription ID to prevent collision when the provider
  /// rebuilds during auth transitions (old unsubscribe won't kill new sub).
  String _subscriptionId = 'dm_inbox';

  /// The current identity's pubkey for DAO scoping, or `null` if signed out or
  /// tearing down.
  ///
  /// Passes through to `_ownedOrLegacy` in DAO queries, where `null` means
  /// "return all rows" (legacy/unscoped mode).
  String? get _ownerPubkey => _userPubkey.isEmpty ? null : _userPubkey;

  /// Whether the repository has been initialized with auth credentials.
  ///
  /// Write operations (send) and the relay subscription require this. It is
  /// strictly stronger than "an owner is known", because it also needs a
  /// signer — the owner-scoped reads and writes ([watchMessages],
  /// [getConversation], [markConversationAsRead], …) gate on
  /// [_ownerPubkey] instead, so they still serve a signer-less identity.
  bool get isInitialized => _signer != null && _userPubkey.isNotEmpty;

  /// Set auth credentials on the repository.
  ///
  /// Called by `dmRepositoryProvider` when the current identity's signer and
  /// client become ready. Owner-scoped local operations only need the identity
  /// supplied at construction; signing, publishing, and relay work need these
  /// credentials.
  ///
  /// This wires credentials only — the gift-wrap subscription is opened
  /// separately by the provider via [startListening] right after this
  /// returns, so DM ingestion runs for the whole authenticated session.
  /// Cold-start cost stays bounded thanks to the count-based windowing
  /// (`since: (newestWireSyncedAt ?? newestSyncedAt) - 2d`) and the isolate
  /// decryption worker.
  /// See docs/plans/2026-04-05-dm-scaling-fix-design.md and #2931.
  ///
  /// Safe to call multiple times — subsequent calls for the same user are
  /// no-ops. If called with a different user, resets and re-initializes.
  void setCredentials({
    required String userPubkey,
    required NostrSigner signer,
    required NIP17MessageService messageService,
    RumorDecryptor? rumorDecryptor,
    Nip04Decryptor? nip04Decryptor,
  }) {
    if (isInitialized && _userPubkey == userPubkey) return;

    // If switching users, stop the old subscription first.
    if (isInitialized && _userPubkey != userPubkey) {
      Log.info(
        'DmRepository: switching user from ${pubkeyForLogs(_userPubkey)} to '
        '${pubkeyForLogs(userPubkey)}',
        category: LogCategory.system,
      );
      _resetState();
    }

    _userPubkey = userPubkey;
    _signer = signer;
    // A new signer may be a keycast that supports (or lacks) the batch verb;
    // re-probe it. See #5471.
    _batchUnwrapUnsupported = false;
    _messageService = messageService;
    if (rumorDecryptor != null) _rumorDecryptor = rumorDecryptor;
    if (nip04Decryptor != null) _nip04Decryptor = nip04Decryptor;

    // Notify identity-scoped consumers (e.g. the conversation-list classifier)
    // so a cold-start subscription that first ran with the empty pre-auth
    // pubkey re-classifies with the real identity. See #5374.
    if (!_userPubkeyController.isClosed) {
      _userPubkeyController.add(userPubkey);
    }

    unawaited(_ensurePostAuthMaintenance());
  }

  /// Clears the delayed recovery refusal-confirmation retry and its armed
  /// state. Shared by [_resetState] and [stopListening].
  void _resetRecoveryRefusalConfirmationState() {
    _drainRetryTimer?.cancel();
    _drainRetryTimer = null;
    _automaticDrainRetryCount = 0;
    _historyDrainCanConfirmRefusal = false;
    _pendingRefusalConfirmation = false;
    _confirmationWindowRelayEdgeUsed = false;
    _armedRecoveryRefusals = {};
    _previousRecoveryRefusals = {};
  }

  /// Reset internal state so the repository can be re-initialized for a
  /// different user. Stops the relay subscription and clears credentials.
  ///
  /// Synchronous so [setCredentials] can call it inline. Subscription cancel
  /// is fire-and-forget — the old subscription filtered by the old pubkey
  /// so any late arrivals are harmless (dedup rejects them).
  void _resetState() {
    // Bump the session-identity token first so any in-flight `await` started
    // under the outgoing session detects the switch on resume and bails
    // instead of acting on the new `_userPubkey`. Release `_subscribing` too,
    // so the incoming user's startListening() is not blocked at its entry
    // guard by the outgoing user's still-resolving subscribe. See #4974.
    _resetGeneration++;
    _endSessionReads();
    _backgroundDeliveryTail = Future<void>.value();
    _subscribing = false;
    _disposed = true;
    _notifyRowsMayExist = true;
    _eventLock = null;
    _clearPendingLiveGiftWraps();
    unawaited(_drainRelayReadySubscription?.cancel());
    _drainRelayReadySubscription = null;
    _resetRecoveryRefusalConfirmationState();
    // Drop the in-flight history drain and decrypt-retry pass so the next
    // user can start fresh; the running loops bail on the _userPubkey change.
    _historyDrain = null;
    _pendingDecryptRetry = null;
    // Kill any drain-scoped decrypt isolate immediately so the outgoing user's
    // key is not left resident in a worker while the next user signs in. The
    // bailing drain's `finally` is idempotent if it also runs.
    _drainDecryptIsolate?.close();
    _drainDecryptIsolate = null;
    // Likewise kill the shared verify isolate (key-less, but still a live
    // worker) so the next user starts with a fresh one. An in-flight spawn
    // detects the pubkey change on resume and closes its worker itself.
    _verifyIsolate?.close();
    _verifyIsolate = null;
    _verifyIsolateSpawnFailed = false;
    // Abandon the recovery signal for the outgoing user. The bailing loops'
    // _endRecovery() then no-ops (guarded on the zeroed counter).
    if (_activeRecoveryOps > 0) {
      _activeRecoveryOps = 0;
      if (!_recoveryStateController.isClosed) {
        _recoveryStateController.add(false);
      }
    }
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cancelNip04CopyRetries();
    _resetRecipientAlerts();
    _resetTicketHandoffs(forgetResumed: true);
    // Drop a pending read-marker publish and any un-flushed read cursors so
    // they never leak across an account switch. #4977.
    _resetReadMarkerFlush();
    unawaited(_dismissalSubscription?.cancel());
    _dismissalSubscription = null;
    _pendingReadCursors.clear();
    _earlyDeletions.clear();
    _publishedBatchOwnCopies.clear();
    _endLiveSubscriptions();
    _liveCatchUp?.cancelHoldLimit();
    _liveCatchUp = null;
    // Drop the outgoing user's resolved own-inbox relays so the next user
    // re-resolves their own kind-10050 (never reuses a stale set). #4974.
    _ownInboxFuture = null;
    final subId = _subscriptionId;
    try {
      unawaited(_nostrClient.unsubscribe(subId));
      unawaited(_nostrClient.unsubscribe(dmDeletionsSubscriptionId(subId)));
    } on Object {
      // Ignore if subscription doesn't exist
    }
    _postAuthMaintenance = null;
    _maintenanceOwner = null;
    _userPubkey = '';
    _signer = null;
    _batchUnwrapUnsupported = false;
    _messageService = null;
    _disposed = false;
    _subscriptionId = 'dm_inbox';
  }

  /// Delay before attempting to re-subscribe after stream closure.
  static const _reconnectDelay = Duration(seconds: 2);

  /// Waits before republishing a legacy kind-4 copy no relay accepted, one per
  /// retry, so a copy is published at most `length + 1` times (#8506).
  static const _nip04CopyRetryDelays = [
    Duration(seconds: 2),
    Duration(seconds: 4),
  ];

  /// Waits before asking again for a recipient alert the notify relay could
  /// not take, one per retry. Short beside the relay's seven-day proof age,
  /// because an alert minutes late is worth little.
  static const _defaultAlertRetryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 30),
  ];
  final List<Duration> _alertRetryDelays;

  /// Schedule a single reconnect attempt, cancelling any pending one.
  ///
  /// Using a [Timer] (not `Future.delayed`) keeps the reconnect cancellable
  /// from [stopListening] / [_resetState], preventing leaked async work from
  /// firing after the repository has been torn down (e.g. in tests or user
  /// switch flows).
  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(_reconnectDelay, startListening);
  }

  // -------------------------------------------------------------------------
  // Subscription lifecycle
  // -------------------------------------------------------------------------

  /// Where the live subscription's `since:` starts for [pubkey]: the newest
  /// processed wire stamp (the rumor stamp before one is known) minus
  /// [_sinceOverlapSeconds]. `null` before anything was processed, when the
  /// first open asks for a bounded backlog instead.
  int? _liveWindowStart(String pubkey) {
    final newest = _syncState?.newestSyncedAt(pubkey);
    if (newest == null) return null;
    final newestWire = _syncState?.newestWireSyncedAt(pubkey);
    return (newestWire ?? newest) - _sinceOverlapSeconds;
  }

  /// Start listening for incoming gift-wrapped DMs.
  ///
  /// Subscribes to kind 1059 events p-tagged to the current user.
  /// Each received event is decrypted and persisted automatically.
  ///
  /// Uses count-based windowing to avoid replaying the full event history:
  /// - First open (no messages in DB): fetches the most recent 50 events.
  /// - Subsequent opens: fetches events since the newest synced timestamp
  ///   minus a 2-day overlap (absorbs NIP-17 randomized timestamps).
  ///
  /// If the relay stream closes unexpectedly (e.g. relay disconnect,
  /// NostrClient rebuild), automatically re-subscribes after a brief delay.
  Future<void> startListening() async {
    // Reset _disposed so that the subscription can restart after a prior
    // stopListening() call (e.g. tab switch away and back). The flag is
    // only meant to suppress the onDone reconnect during intentional stop;
    // a new explicit startListening() should always be honored.
    _disposed = false;
    _listenForDismissals();
    // A pending reconnect is made stale by this call — cancel it so the
    // timer doesn't fire later and try to re-subscribe on top of the
    // fresh subscription we're about to establish.
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    if (_giftWrapSubscription != null || _subscribing || !isInitialized) return;

    // Claim the subscribe slot BEFORE the first await. `_subscribing` is what
    // stops a concurrent startListening() from opening a duplicate
    // subscription, so every suspension point below must be inside it — the
    // re-entrancy check above is only sound while the code between it and this
    // assignment stays synchronous. The `finally` below always releases it.
    _subscribing = true;
    _runNotifyDetached(resumeRecipientAlerts());
    try {
      // Heal boundaries a pre-guard build may have poisoned with an
      // unauthenticated rumor timestamp before deriving `since:` from them —
      // otherwise an already-affected install stays silently blackholed.
      await _syncState?.repairPoisonedBoundaries(_userPubkey);
      if ((_syncState?.pendingReadRevision(_userPubkey) ?? 0) > 0) {
        unawaited(flushPendingReadState());
      }

      // Count-based windowing: first open fetches a bounded backlog
      // (limit:50), later opens fetch only recent events via a `since:`
      // filter. The 2-day overlap absorbs NIP-17 randomized created_at
      // jitter (gift wraps tweak their outer created_at within a ~2 day
      // window). See docs/plans/2026-04-05-dm-scaling-fix-design.md.
      //
      // The boundary must come from the clock the relay filters in. A relay
      // evaluates `since:` against the stamp on the event it stored — the
      // outer kind-1059 wrap, never the inner rumor — and NIP-17 requires
      // that outer stamp to be backdated by a random 0..2 days. Deriving the
      // boundary from the rumor clock therefore consumes part of the 2-day
      // overlap before the window opens, and a wrap whose backdate exceeds
      // the remainder is dropped by the relay. Only the daily re-query below
      // the window asks for it again (#8439): `newestWireSyncedAt` only
      // advances, so `since:` only rises, and the history drain that would
      // otherwise repair the gap latches complete.
      // The measured erosion equals the newest wrap's own backdate, which is
      // uniform on [0, 2d) — half the intended margin, on average. See #8209.
      //
      // Falling back to the rumor boundary keeps the previous behavior for an
      // install that has not processed an event since upgrading. A delayed
      // retry may re-wrap an old rumor with a recent wire stamp, so switching
      // to the wire boundary can narrow that fallback window. It still keeps
      // the full required overlap in the relay's clock: a compliant wrap's
      // wire stamp is at most its publication time, and every later compliant
      // wrap is stamped no earlier than its publication time minus two days.
      final since = _liveWindowStart(_userPubkey);
      final filter = nostr_filter.Filter(
        kinds: _protectedDmKinds,
        p: [_userPubkey],
        limit: since == null ? 50 : null,
        since: since,
      );
      // Deletions in a REQ of their own, over the same window: a relay that
      // gates DMs behind NIP-42 serves a REQ mixing them with kinds 1059 and
      // 4 without the DMs, and never asks to authenticate (#9468).
      final deletionsFilter = nostr_filter.Filter(
        kinds: const [EventKind.eventDeletion],
        p: [_userPubkey],
        limit: filter.limit,
        since: filter.since,
      );

      Log.info(
        'Starting DM subscription for pubkey ${pubkeyForLogs(_userPubkey)} '
        '(connected relays: '
        '${_nostrClient.connectedRelayCount}/'
        '${_nostrClient.configuredRelayCount}, '
        'filter: ${filter.toJson()})',
        category: LogCategory.system,
      );

      // Resolve the user's OWN kind-10050 inbox relays and dial them as
      // `tempRelays`, so gift wraps a NIP-17 sender delivered outside divine's
      // default pool are read. `tempRelays` ADDS those connections; the pool
      // keeps its own subscription. A `null` result (no kind-10050 / resolve
      // failure) is the plain default-pool read. Memoized per session, so the
      // resolve (bounded by the queryEvents ~5s timeout) only delays the FIRST
      // open. See #4974.
      //
      // Deliberately NOT `targetRelays`: that parameter is a filter over the
      // pool, not an addition — `RelayPool.subscribe` skips every pooled relay
      // the list does not name. Passing the own-inbox list there subtracted
      // divine's own relay and the `safeFallbackRelays` that #2931 added
      // precisely so DMs written to other relays stay visible, which is the
      // opposite of the intent above. See #7320.
      //
      // Capture the session token before the await: `filter` was built with
      // the current `_userPubkey`, so if an account switch lands during the
      // resolve we must NOT open a subscription targeting the previous user.
      final gen = _resetGeneration;
      final ownInbox = await _ownInboxRelays();
      // A teardown (stopListening), account switch (generation bumped), or a
      // competing call may have run during the await — bail rather than open
      // a stale or duplicate subscription.
      if (_disposed ||
          _resetGeneration != gen ||
          !isInitialized ||
          _giftWrapSubscription != null) {
        return;
      }

      final subscriptionId = dmInboxSubscriptionId(_userPubkey);
      _subscriptionId = subscriptionId;
      final catchUp = _LiveCatchUp(
        _userPubkey,
        _resetGeneration,
        since: filter.since,
        inboxRelays: {
          for (final url in ownInbox ?? const <String>[])
            normalizeRelayUrl(url) ?? url,
        },
      );
      // Deletions are asked for once the DMs' stored events have ended, the
      // AUTH replay's included: a gated relay answers a deletions-only REQ at
      // once but holds the DMs, and a deletion handled before the message it
      // names waits for it only in memory, and only up to a cap. The hold
      // limit opens them too, as a relay can hold that end for the whole
      // session. A deletion saves no stamp, so none is held back for it, but
      // a relay that stops its stored deletions at its result cap is recorded
      // as catch-up debt, as one that stops its DMs is, and the walk reads
      // both kinds (#10192).
      var deletionsOpened = false;
      void openDeletions() {
        if (deletionsOpened || _disposed) return;
        if (!identical(_liveCatchUp, catchUp)) return;
        deletionsOpened = true;
        // A refusal from every relay says nothing about the DMs, and asking
        // again at once would be refused again, so it ends this REQ alone.
        // The DMs' next stored-events end asks again: a reconnect or an AUTH
        // replay may have lifted it.
        var refused = false;
        _deletionsSubscription = _nostrClient
            .subscribe(
              [deletionsFilter],
              subscriptionId: dmDeletionsSubscriptionId(subscriptionId),
              tempRelays: ownInbox,
              onStoredEventsEnd: (end) {
                catchUp.markCapped(end.possiblyCappedRelays);
                _maybeCommitCatchUp(catchUp);
              },
            )
            .listen(
              _handleIncomingEvent,
              onError: (Object error) {
                if (error is RelaySubscriptionRefusedException) {
                  refused = true;
                  deletionsOpened = false;
                  Log.warning(
                    'Every relay refused the live DM deletions REQ: '
                    '${error.reason}; the DMs stay subscribed',
                    category: LogCategory.system,
                  );
                  // The DMs' window can be saved past deletions nobody sent.
                  // The debt walk reads them again, keeps a relay that
                  // refused for now and settles one that refuses for good.
                  catchUp.markCapped({
                    for (final url in _relayUrlsReadBy(catchUp)) url: null,
                  });
                  _maybeCommitCatchUp(catchUp);
                  return;
                }
                Log.error(
                  'DM deletions subscription error: $error',
                  category: LogCategory.system,
                );
                _endLiveSubscriptions();
                _dropLiveCatchUp(catchUp);
                if (!_disposed) _scheduleReconnect();
              },
              onDone: () {
                if (refused) return;
                _endLiveSubscriptions();
                _dropLiveCatchUp(catchUp);
                if (!_disposed) _scheduleReconnect();
              },
            );
      }

      void limitHold() => catchUp.startHoldLimit(_storedEventsHoldLimit, () {
        // A slow relay can hold the stored events open past the limit after
        // another sent a batch that may be capped: that one is recorded
        // before the limit saves anything.
        catchUp.markCapped(
          _nostrClient.storedEventsPossiblyCapped(subscriptionId),
        );
        _maybeCommitCatchUp(catchUp);
        openDeletions();
      });

      final stream = _nostrClient.subscribe(
        [filter],
        subscriptionId: subscriptionId,
        tempRelays: ownInbox,
        onStoredEventsStart: () {
          if (!identical(_liveCatchUp, catchUp)) return;
          catchUp.reopen();
          limitHold();
        },
        onStoredEventsEnd: (end) {
          catchUp
            ..endAfter(end.deliveredEventCount)
            ..markCapped(end.possiblyCappedRelays);
          _maybeCommitCatchUp(catchUp);
          _readCatchUpDebt(catchUp);
          openDeletions();
        },
      );
      _liveCatchUp = catchUp;
      limitHold();
      // Debt an earlier launch recorded is read from here on.
      _readCatchUpDebt(catchUp);

      _giftWrapSubscription = stream.listen(
        (event) => _handleLiveEvent(catchUp, event),
        onError: (Object error) {
          Log.error(
            'DM subscription error: $error',
            category: LogCategory.system,
          );
          // Release the failed subscription so its onDone cannot fire later
          // and schedule a reconnect. stopListening() now sets _disposed,
          // which suppresses that path as well (#7318); this cancel remains
          // the local cleanup for a stream that has already failed.
          _endLiveSubscriptions();
          _dropLiveCatchUp(catchUp);
          if (!_disposed) {
            _scheduleReconnect();
          }
        },
        onDone: () {
          // Stream closed (relay disconnect, NostrClient rebuild, etc.)
          // Clear the subscription so startListening() can re-subscribe.
          _endLiveSubscriptions();
          _dropLiveCatchUp(catchUp);
          if (!_disposed) {
            Log.info(
              'DM subscription stream closed, re-subscribing '
              'in ${_reconnectDelay.inSeconds}s',
              category: LogCategory.system,
            );
            _scheduleReconnect();
          }
        },
      );
    } finally {
      _subscribing = false;
    }

    // No poll timer: the live WebSocket subscription is the sole event
    // source for the entire authenticated session. Poller was removed
    // because it re-fetched duplicate events every 10s forever on the UI
    // isolate. See docs/plans/2026-04-05-dm-scaling-fix-design.md and #2931.
  }

  /// Resolves and memoizes the CURRENT user's own kind-10050 DM inbox
  /// resolution for the session (#4974 RC2).
  ///
  /// Shared by the live subscription, the self-copy and the history drain.
  /// The drain and the RC3 existence check do not trust it: each makes its own
  /// authoritative read.
  /// A `found`/`absent` outcome is cached; a `failed` (transient) outcome is NOT
  /// — the memo clears itself once it resolves `failed` so the next caller
  /// re-queries instead of degrading the whole session to the default pool.
  /// [_resetState] clears the memo on account switch.
  Future<_OwnDmInboxRead> _resolveOwnDmInbox() {
    final cached = _ownInboxFuture;
    if (cached != null) return cached;
    final future = _queryOwnDmInbox(
      _userPubkey,
      // Deliberately NOT authoritative. Every consumer that routes by this
      // memo — the live gift-wrap subscription and the self-copy — falls back
      // to the default pool on `absent` and `failed` alike, and
      // `startListening` awaits it before opening the subscription. Making it
      // strict would put a full timeout in front of DM delivery on every login
      // and every reconnect to protect the inbox-list publish, which reads
      // authoritatively on its own instead.
      // See #8212.
      requireAuthoritative: false,
      source: _DmRelayListSource.selfAuthored,
    );
    _ownInboxFuture = future;
    unawaited(
      future.then((res) {
        // Don't strand the session on a transient failure: drop the memo so
        // a later reconnect / login re-queries. Guard with `identical` so a
        // concurrent _resetState (which nulls or replaces the memo) wins.
        if (res.state == _OwnDmInboxState.failed &&
            identical(_ownInboxFuture, future)) {
          _ownInboxFuture = null;
        }
      }),
    );
    return future;
  }

  /// The user's own kind-10050 relays when `found`, else `null` on
  /// `absent`/`failed`.
  ///
  /// Every reader treats a non-null result as relays to reach IN ADDITION to
  /// the pool — `tempRelays` on the live subscription, and the self-copy's
  /// publish targets.
  /// Read markers deliberately publish through the normal pool so they retain
  /// the pool's write redundancy; the publish API can also open temporary
  /// connections for explicit targets, unlike subscription/query filtering.
  Future<List<String>?> _ownInboxRelays() async {
    final res = await _resolveOwnDmInbox();
    return res.state == _OwnDmInboxState.found ? res.relays : null;
  }

  /// The user's own kind-10050 inbox relays for the history drain, together
  /// with whether the answer can be trusted.
  ///
  /// [_ownInboxRelays] is the wrong reader here. It collapses "the user
  /// advertises nothing" and "we could not read what the user advertises" into
  /// the same `null`, which is free for a caller that merely routes to the
  /// default pool and wrong for one that latches a permanent flag off the
  /// result.
  ///
  /// The two are easy to confuse because the fast read cannot tell them apart:
  /// a relay that stays connected and never answers is skipped after the
  /// settle window and the query still reports success, so a silent relay
  /// arrives as an ordinary empty list. `absent` then swallows it — and unlike
  /// `failed`, `absent` is memoized for the rest of the session.
  ///
  /// That matters because the advertised inbox is usually NOT in the default
  /// pool: the relays published in every kind-10050 join the pool only when
  /// relay discovery came back empty. So a drain that guesses `absent` pages
  /// the one relay set least likely to hold the missing history, and then
  /// records that history as fully recovered.
  ///
  /// The live subscription cannot afford a conclusive read — it is awaited on
  /// every login and reconnect (#8212). The drain can: it is unawaited
  /// background work that already runs fully-settled page queries, and it pays
  /// this once per run (twice on the run that re-arms it). It reads even when
  /// the memo found a list, because the memo may have answered from the local
  /// cache; it asks Divine's inbox relay and the relays that list names as
  /// well as the pool, because the list may live only there (#8528). A memo
  /// that found a list is never downgraded by this read, and when the read is
  /// inconclusive the drain still pages the memo's relays but records nothing.
  Future<({List<String>? relays, bool conclusive})> _drainOwnInboxRelays(
    String pubkey,
    int generation,
  ) async {
    final memoFuture = _resolveOwnDmInbox();
    final memo = await memoFuture;
    if (_ingestSessionEnded(pubkey, generation)) {
      return (relays: null, conclusive: false);
    }
    final memoRelays = memo.state == _OwnDmInboxState.found
        ? memo.relays
        : null;
    final divineRelay = _dmInboxRelayUrl;
    final strict = await _queryOwnDmInbox(
      pubkey,
      requireAuthoritative: true,
      source: _DmRelayListSource.selfAuthored,
      forHistory: true,
      listedRelays: [
        if (divineRelay != null && isRelayUrlAllowed(divineRelay)) divineRelay,
        ...?memoRelays,
      ],
    );
    if (_ingestSessionEnded(pubkey, generation)) {
      return (relays: null, conclusive: false);
    }
    final knownList = memo.list;
    final returnedList = strict.list;
    if (knownList != null &&
        returnedList != null &&
        _compareInboxLists(knownList, returnedList) < 0) {
      // A relay may lag behind a newer signed list we already hold. Its older
      // answer neither replaces our routing evidence nor confirms coverage of
      // the newer inbox. Page the known relays, but retry confirmation later.
      return (relays: memoRelays, conclusive: false);
    }
    // Repair the session memo with the better answer, so the live
    // subscription's next re-subscribe stops routing by a silence we have
    // since resolved. A memo that found a list is replaced only by a list a
    // relay just returned: the list may live on relays none of these legs
    // asked. Guarded like the `failed` self-clear so a concurrent reset wins.
    final memoStillOurs =
        _ownInboxFuture == null || identical(_ownInboxFuture, memoFuture);
    if (memoStillOurs &&
        (strict.state == _OwnDmInboxState.found || memoRelays == null)) {
      _ownInboxFuture = strict.state == _OwnDmInboxState.failed
          ? null
          : Future.value(strict);
    }
    return switch (strict.state) {
      _OwnDmInboxState.found => (relays: strict.relays, conclusive: true),
      // Every relay asked, the memo's included, answered without a list:
      // page the memo's relays once more for older history, then record.
      _OwnDmInboxState.absent => (relays: memoRelays, conclusive: true),
      // Unread: still page what the memo found, but record nothing.
      _OwnDmInboxState.failed => (relays: memoRelays, conclusive: false),
    };
  }

  /// Where the sender's own gift-wrap copy of an outgoing DM should land: the
  /// configured pool UNION the user's advertised kind-10050 DM inbox.
  ///
  /// `null` when no inbox is advertised (`absent`/`failed`), which keeps the
  /// historic plain-pool publish for those accounts.
  ///
  /// The union is the whole point. `NostrClient.publishEventAwaitOk`, like
  /// `publishEvent`, forwards one set as BOTH `targetRelays` and `tempRelays`,
  /// and `targetRelays` FILTERS the pool (`RelayPool._sendCollect`) rather
  /// than adding to it — so passing the inbox alone would have swapped the
  /// pool's write redundancy for inbox reach instead of gaining both. Naming
  /// the pool's own URLs alongside the inbox keeps every pool relay past that
  /// filter, while the unpooled inbox relays get a temporary connection.
  /// #7328.
  ///
  /// Before this, the self-copy went to the pool only. Divine advertises
  /// `nos.lol` and `relay.primal.net` in every account's kind-10050 (the app
  /// layer's `IndexerRelayConfig.dmInboxTaggedRelays`, passed in as
  /// [_dmInboxTaggedRelays]), and at the time neither joined the pool unless
  /// NIP-65 discovery came back empty — so the sender's own replies were
  /// absent from two of the three relays their own inbox list points at. The
  /// app layer has added both to the pool on every discovery since #8378; the
  /// union still reaches inbox relays an account lists outside the pool.
  Future<List<String>?> _selfWrapTargetRelays() async {
    final ownInbox = await _ownInboxRelays();
    if (ownInbox == null || ownInbox.isEmpty) return null;
    return <String>{..._nostrClient.configuredRelays, ...ownInbox}.toList();
  }

  /// [_selfWrapTargetRelays] for a caller that publishes its own copies: a
  /// reaction's fan-out (#8446).
  ///
  /// `null` keeps the plain pool publish, as it does here, and is also the
  /// answer when [ownerPubkey] is not the signed-in account before or after
  /// the lookup: a copy queued under one account must not be routed by the
  /// next account's inbox. Never throws.
  Future<List<String>?> resolveSelfWrapTargetRelays(String ownerPubkey) async {
    if (ownerPubkey.isEmpty || ownerPubkey != _userPubkey) return null;
    try {
      final targets = await _selfWrapTargetRelays();
      return ownerPubkey == _userPubkey ? targets : null;
    } on Object catch (e) {
      Log.warning(
        'Own copy targets unresolved, using the pool: $e',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Fetches a single older page of DMs addressed to [pubkey], older than
  /// [until] (inclusive) and capped to [limit]: gift wraps and NIP-04
  /// messages, plus kind-5 deletions when [withDeletions] is set. Each event
  /// flows through [_handleIncomingEvent] so dedup, transaction integrity, and
  /// sync-boundary tracking apply automatically. Returns the raw events, or
  /// `null` if the user switched / the repository was torn down mid-fetch (so
  /// the caller stops paging for the stale user).
  ///
  /// Kinds 1059 and 4 are asked for in a REQ of their own. A relay that gates
  /// them behind NIP-42 (strfry's restricted reads, Divine's relay gate)
  /// refuses that REQ, so the pool authenticates and replays it, but serves a
  /// REQ that mixes them with kind 5 without the DMs and ends it like a
  /// complete answer (#9468). [withDeletions] adds a second REQ for kind 5,
  /// whose events are handled after the page's DMs.
  ///
  /// `authoritative` is false when nothing answered a read of this page — no
  /// relay took the REQ, a relay refused it with `CLOSED`, the client was
  /// disposed, or only some relays answered. An empty page is proof of
  /// exhaustion only when it is authoritative; see the guard in
  /// [_runHistoryDrain]. See #8209.
  ///
  /// `resumeAt` is where the next page can start without skipping anything:
  /// the newest of the reads' oldest events. A read stopped at its limit may
  /// hold more at or below its oldest event, and two reads stop at different
  /// depths. Null for an empty page, and when a read that may have more sent
  /// nothing: that read proves nothing about its range, so the page names no
  /// point the other read could move it past.
  ///
  /// `possiblyCapped` is the cap evidence of the read `resumeAt` comes from,
  /// or of a read that sent nothing. A read whose oldest event is older than
  /// `resumeAt` sent all it holds at that second, so its cap leaves nothing
  /// unsent there.
  ///
  /// [since] bounds the page from below. [onlyRelay] asks that one relay
  /// alone, on its pooled connection when the pool has one, instead of the
  /// pool and [tempRelays].
  Future<_HistoryPage?> _fetchHistoryPage({
    required int until,
    required int limit,
    required String subscriptionId,
    required String pubkey,
    required int generation,
    int? since,
    String? onlyRelay,
    List<String>? tempRelays,
    _LiveCatchUp? holdFor,
    bool withDeletions = false,
  }) async {
    final reads = await Future.wait([
      _readHistoryKinds(
        _protectedDmKinds,
        pubkey: pubkey,
        until: until,
        limit: limit,
        subscriptionId: subscriptionId,
        since: since,
        onlyRelay: onlyRelay,
        tempRelays: tempRelays,
      ),
      if (withDeletions)
        _readHistoryKinds(
          const [EventKind.eventDeletion],
          pubkey: pubkey,
          until: until,
          limit: limit,
          subscriptionId: dmDeletionsSubscriptionId(subscriptionId),
          since: since,
          onlyRelay: onlyRelay,
          tempRelays: tempRelays,
        ),
    ]);
    if (_ingestSessionEnded(pubkey, generation)) return null;
    final events = [for (final read in reads) ...read.events];
    final authoritative = reads.every((read) => read.authoritative);
    final refusedForGood =
        reads.any((read) => read.refusedForGood) &&
        reads.every((read) => read.authoritative || read.refusedForGood);
    final ends = [
      for (final read in reads)
        (
          oldest: read.events.isEmpty
              ? null
              : read.events.map((event) => event.createdAt).reduce(min),
          possiblyCapped: read.possiblyCapped,
        ),
    ];
    final stalled = ends.any((end) => end.possiblyCapped && end.oldest == null);
    int? resumeAt;
    for (final end in ends) {
      final oldest = end.oldest;
      if (stalled || oldest == null) continue;
      if (resumeAt == null || oldest > resumeAt) resumeAt = oldest;
    }
    final possiblyCapped =
        stalled ||
        ends.any((end) => end.possiblyCapped && end.oldest == resumeAt);

    // Pass 1 (off the _eventLock): batch-decrypt this page's gift wraps in one
    // isolate hop per chunk for local-key signers, instead of one isolate
    // spawn per wrap. Remote signers and undecryptable wraps stay out of the
    // map and fall through to the per-event path in pass 2. See #5391.
    final preDecrypted = await _batchDecryptGiftWraps(events);
    // The batch decrypt above can span many events with no inner guard, so
    // re-check before persisting that the user did not switch / tear down.
    if (_ingestSessionEnded(pubkey, generation)) return null;

    // Pass 2: persist. Pre-decrypted gift wraps skip the per-event decrypt;
    // everything else (NIP-04, deletions, remote-signer or failed wraps)
    // routes through the unchanged per-event handler.
    // With receiving rooms off, a page is stored exactly as it was before
    // #10037.
    // TODO(realmeylisdev): Remove with the groupMessages flag (#8269).
    final ordered = _receivesPeerRooms()
        ? _oldestMessageFirst(events, preDecrypted)
        : events;
    for (var i = 0; i < ordered.length; i++) {
      if (_ingestSessionEnded(pubkey, generation)) return null;
      // A walk whose subscription failed stops before saving anything: its
      // catch-up was dropped with the stamps it held, and the next
      // subscription asks for that window, and reads this page, again.
      if (holdFor != null && !identical(_liveCatchUp, holdFor)) return null;
      final event = ordered[i];
      final rumor = preDecrypted[event.id];
      // An event read while [holdFor] still holds a stored batch's stamps is
      // held with them, or saving its stamp could move the window past that
      // batch's unhandled events (#10191).
      final hold = holdFor != null && holdFor.holdsStamps ? holdFor : null;
      hold?.beginHandling();
      try {
        if (rumor != null) {
          await _withEventLock(
            () => _persistDecryptedGiftWrap(
              event,
              rumor,
              ownerPubkey: pubkey,
              deferWireTo: hold,
            ),
          );
        } else {
          await _handleIncomingEvent(event, deferWireTo: hold);
        }
      } finally {
        if (hold != null) {
          hold.endHandling();
          _maybeCommitCatchUp(hold);
        }
      }
      await _maybeYieldDuringDrain(i);
    }
    return (
      events: events,
      authoritative: authoritative,
      refusedForGood: refusedForGood,
      possiblyCapped: possiblyCapped,
      resumeAt: resumeAt,
      newGiftWraps: preDecrypted.length,
    );
  }

  /// One read of [kinds] addressed to [pubkey] for [_fetchHistoryPage] and
  /// [_handleDeletionPage].
  ///
  /// Targets the user's OWN kind-10050 inbox relays (in addition to the
  /// default pool) so the #4953/#4973 history drain reads gift wraps a sender
  /// delivered outside the default pool. `null` [tempRelays] keeps the prior
  /// default-pool-only behavior. See #4974.
  ///
  /// queryEventsDetailed, not queryEvents: the latter discards `timedOut` and
  /// `noRelays`, so a page nothing answered arrives as an ordinary empty one
  /// and the drain reads it as exhaustion. `requireAllRelaysSettled` is what
  /// makes a relay's `CLOSED` refusal and a partial fan-out surface as
  /// `timedOut` rather than completing on whichever relays did answer. #8209.
  ///
  /// [subscriptionId] names the read; each call asks under its own id built
  /// from it ([dmReadAttemptSubscriptionId]), so a retry or a later restore
  /// is never settled by a late answer to an earlier REQ. #11025.
  Future<
    ({
      List<Event> events,
      bool authoritative,
      bool refusedForGood,
      bool possiblyCapped,
    })
  >
  _readHistoryKinds(
    List<int> kinds, {
    required String pubkey,
    required int until,
    required int limit,
    required String subscriptionId,
    int? since,
    String? onlyRelay,
    List<String>? tempRelays,
  }) async {
    final attemptId = dmReadAttemptSubscriptionId(subscriptionId);
    final filter = nostr_filter.Filter(
      kinds: kinds,
      p: [pubkey],
      since: since,
      until: until,
      limit: limit,
    );
    if (onlyRelay == null) {
      final result = await runWithNostrQueryPriority(
        QueryPriority.low,
        () => _nostrClient.queryEventsDetailed(
          [filter],
          subscriptionId: attemptId,
          useCache: false,
          tempRelays: tempRelays,
          requireAllRelaysSettled: true,
          // A relay that refuses for good (`restricted`, `blocked`, ...) beside
          // relays that answered has said all it will: relay.damus.io refuses
          // every DM read once it rejects AUTH. Ambiguous refusals still leave
          // the page unanswered (#9468).
          acceptRelayClosedWhenOthersAnswered: true,
          timeout: DmHistoryDrainConfig.pageReadCap,
          silentRelayTimeout: DmHistoryDrainConfig.pageSilenceBound,
        ),
      );
      return (
        events: result.events,
        authoritative: !result.noRelays && !result.timedOut,
        refusedForGood: false,
        // The drain judges its pages by their size; this read keeps no cap
        // evidence, so a cap is never ruled out.
        possiblyCapped: true,
      );
    }
    // The debt walk and the re-query below the window keep the pool's
    // judgement of whether the relay may have stopped at its limit: a settled
    // page can still be incomplete.
    final result = await runWithNostrQueryPriority(
      QueryPriority.low,
      () => _nostrClient.readEvents(
        [filter],
        subscriptionId: attemptId,
        useCache: false,
        tempRelays: [onlyRelay],
        relayTypes: const [RelayType.temp],
        requireAllRelaysSettled: true,
        timeout: DmHistoryDrainConfig.pageReadCap,
        silentRelayTimeout: DmHistoryDrainConfig.pageSilenceBound,
      ),
    );
    return (
      events: result.events,
      authoritative: result.isComplete,
      // As a pool read settles on it beside a relay that answered (#9468).
      // A refusal that may be transient or asks for AUTH, and a rate limit,
      // say nothing about what the relay holds.
      refusedForGood:
          result.endedBy == QueryEnd.relayClosed &&
          result.rateLimitedRelayCount == 0 &&
          result.closedRelayReasons.isNotEmpty &&
          !result.closedRelayReasons.values.any(
            _unconfirmedRefusalCategories.contains,
          ),
      possiblyCapped: result.possiblyCapped,
    );
  }

  /// [events] with the gift wraps decrypted in [rumors] rearranged among
  /// their own positions, oldest message first.
  ///
  /// A relay returns a page newest wrap first, and a wrap's `created_at` is
  /// randomised, so page order says nothing about which message came first.
  /// Storing a reply, a reaction or a deletion before the message it names
  /// makes each of them guess. Every other event keeps its place: its message
  /// time is not known until it is handled.
  List<Event> _oldestMessageFirst(
    List<Event> events,
    Map<String, Event> rumors,
  ) {
    final slots = [
      for (var i = 0; i < events.length; i++)
        if (rumors.containsKey(events[i].id)) i,
    ];
    // Index breaks ties: `List.sort` is not stable.
    final byAge = [...slots]
      ..sort((a, b) {
        final byTime = rumors[events[a].id]!.createdAt.compareTo(
          rumors[events[b].id]!.createdAt,
        );
        return byTime != 0 ? byTime : a.compareTo(b);
      });
    final ordered = [...events];
    for (var i = 0; i < slots.length; i++) {
      ordered[slots[i]] = events[byAge[i]];
    }
    return ordered;
  }

  /// Recovers the user's OWN outgoing NIP-04 (kind-4) messages after a wipe.
  ///
  /// The live subscription and history drain both filter `p:[self]`, which
  /// matches incoming NIP-04 (`author=peer, p=self`) and the user's NIP-17
  /// self-wraps, but never the user's outgoing NIP-04 (`author=self,
  /// p=recipient`, per NIP-04). Without this pass a legacy conversation the
  /// user only ever replied to over NIP-04 cannot re-prove `currentUserHasSent`
  /// and is stranded under "Message requests". Pages `authors:[self]` kind-4
  /// newest→oldest and routes each through [_handleIncomingEvent], which
  /// already sets `currentUserHasSent` for self-authored messages. Bounded by
  /// [DmHistoryDrainConfig.maxPages]; see [_runRecoveryPass].
  Future<bool> _recoverOutgoingNip04(
    String pubkey,
    int generation, {
    required bool allowRefusalConfirmation,
  }) => _runRecoveryPass(
    pubkey,
    generation,
    label: 'Outgoing NIP-04 recovery',
    filterFor: (until) => nostr_filter.Filter(
      authors: [pubkey],
      kinds: [EventKind.directMessage],
      until: until,
      limit: DmHistoryDrainConfig.pageSize,
    ),
    subscriptionIdFor: (page) => dmNip04DrainSubscriptionId(pubkey, page),
    pageKeyBase: 0,
    allowRefusalConfirmation: allowRefusalConfirmation,
  );

  /// Applies the kind-5 deletions addressed to the user once every restored
  /// message is stored.
  ///
  /// A deletion names the message it removes, and applying one finds that
  /// message by id: one handled before its message is stored waits for it
  /// only in memory, up to [maxHeldEarlyDeletions], and a drain page brings a
  /// deletion before the older page holding its message.
  /// The gift-wrap pages read only kinds 1059 and 4 (#9468), so deletions are
  /// read here, after them and after [_recoverOutgoingNip04]. Pages `#p:[self]`
  /// kind-5 newest→oldest on the relays those pages read, the account's own
  /// inbox [tempRelays] included; see [_runRecoveryPass]. A deletion this
  /// pass finds no message for is dropped, not held.
  Future<bool> _recoverDeletions(
    String pubkey,
    int generation, {
    required List<String>? tempRelays,
    required bool allowRefusalConfirmation,
  }) => _runRecoveryPass(
    pubkey,
    generation,
    label: 'DM deletion recovery',
    filterFor: (until) => nostr_filter.Filter(
      kinds: [EventKind.eventDeletion],
      p: [pubkey],
      until: until,
      limit: DmHistoryDrainConfig.pageSize,
    ),
    subscriptionIdFor: (page) => dmDeletionDrainSubscriptionId(pubkey, page),
    pageKeyBase: DmHistoryDrainConfig.maxPages,
    tempRelays: tempRelays,
    allowRefusalConfirmation: allowRefusalConfirmation,
  );

  /// Asks again for the week below the live window, at most once a day, on
  /// an install whose history drain has completed. The band starts a week
  /// below the earlier of this window start and the one the last finished run
  /// read below, so a run after a long gap covers the stamps between the two,
  /// but never more than thirty days below the window.
  ///
  /// The live subscription asks from [_liveWindowStart] up and a completed
  /// drain never asks again, so a gift wrap that reaches a relay after a newer
  /// one was handled, stamped below that start, was never requested: a relay
  /// that was down, an inbox relay first read later, a sender that backdates
  /// past NIP-17's two days. NIP-59 bounds no backdate, so no overlap is wide
  /// enough; this re-reads a bounded band and dedup absorbs what was already
  /// handled. See #8439.
  ///
  /// Silent: it starts no recovery, so the inbox shows no restore progress.
  /// What it finds is stored as it arrives, but the run is recorded only when
  /// the inbox-relay list was read and every relay it asked answered every
  /// page or refused for good; a run that was not is tried again an hour
  /// later at the soonest. A gift wrap that never decrypts is queued for
  /// retry again by each run whose band still holds it.
  ///
  /// Every relay's messages are read before any deletions, which are read
  /// from now down, so a kind-5 deletion is handled after the message it
  /// names. A gift-wrapped deletion comes with the messages and, read before
  /// its target, waits for its next delivery, as in the drain.
  Future<void> _requeryBelowWindowIfDue(
    DmSyncState syncState,
    String pubkey,
    int generation,
  ) async {
    try {
      final top = _liveWindowStart(pubkey);
      if (top == null) return;
      final startedAt = DmClock.now().nowSeconds;
      if (_isRecent(
            syncState.belowWindowRequeryAt(pubkey),
            startedAt,
            _belowWindowRequeryIntervalSeconds,
          ) ||
          _isRecent(
            syncState.belowWindowRequeryAttemptAt(pubkey),
            startedAt,
            _belowWindowRequeryRetrySeconds,
          )) {
        return;
      }
      await syncState.setBelowWindowRequeryAttemptAt(pubkey, startedAt);
      // From a week below the window start the last finished run read below,
      // when that is lower, so no stamp falls between two runs.
      final lastTop = syncState.belowWindowRequeryTop(pubkey);
      final readsBelow = lastTop != null && lastTop < top ? lastTop : top;
      final floor = max(
        readsBelow - _belowWindowRequeryDepthSeconds,
        top - _belowWindowRequeryMaxDepthSeconds,
      );
      final inbox = await _drainOwnInboxRelays(pubkey, generation);
      if (_ingestSessionEnded(pubkey, generation)) return;
      // Each relay is walked on its own: a merged answer resumes below its
      // oldest event, which skips a relay that stopped at its cap above it.
      final relays = <String>{
        for (final url in [..._nostrClient.configuredRelays, ...?inbox.relays])
          normalizeRelayUrl(url) ?? url,
      };
      final messages = <_BandWalk>[];
      for (final url in relays) {
        final walk = await _pageBelowWindow(
          pubkey,
          generation,
          floor: floor,
          from: top,
          readPage: (page, until) => _fetchHistoryPage(
            until: until,
            since: floor,
            limit: DmHistoryDrainConfig.pageSize,
            subscriptionId: dmBelowWindowRequerySubscriptionId(pubkey, page),
            pubkey: pubkey,
            generation: generation,
            onlyRelay: url,
          ),
        );
        if (walk == null) return;
        messages.add(walk);
      }
      // A deletion can be stamped anywhere above the message it names, and
      // one that arrived before its message was dropped, so deletions are
      // read from now down.
      final deletions = <_BandWalk>[];
      for (final url in relays) {
        final walk = await _pageBelowWindow(
          pubkey,
          generation,
          floor: floor,
          from: startedAt,
          readPage: (page, until) => _handleDeletionPage(
            pubkey,
            generation,
            page: page,
            until: until,
            since: floor,
            onlyRelay: url,
          ),
        );
        if (walk == null) return;
        deletions.add(walk);
      }
      final messagesAnswered = _bandAnswered(messages);
      final deletionsAnswered = _bandAnswered(deletions);
      final answered =
          inbox.conclusive && messagesAnswered && deletionsAnswered;
      if (answered && !_ingestSessionEnded(pubkey, generation)) {
        await syncState.recordBelowWindowRequery(
          pubkey,
          at: startedAt,
          top: top,
        );
      }
      final walks = [...messages, ...deletions];
      for (final walk in walks) {
        final stoppedAt = walk.budgetStoppedAt;
        if (stoppedAt == null) continue;
        Log.warning(
          'DM re-query below the window for ${pubkeyForLogs(pubkey)} stopped '
          'at the page budget at stamp $stoppedAt, above the floor $floor',
          category: LogCategory.system,
        );
      }
      final outcome = answered
          ? 'every relay answered or refused for good'
          : 'not answered (inbox list read: ${inbox.conclusive}, messages: '
                '$messagesAnswered, deletions: $deletionsAnswered), so an '
                'inbox open an hour or more later asks again';
      Log.info(
        'DM re-query below the window for ${pubkeyForLogs(pubkey)}: stamps '
        '$floor..$top, relays ${relays.length}, pages '
        '${walks.fold(0, (n, walk) => n + walk.pages)}, events '
        '${walks.fold(0, (n, walk) => n + walk.events)}, new gift wraps '
        'decrypted ${messages.fold(0, (n, walk) => n + walk.newGiftWraps)}, '
        '$outcome',
        category: LogCategory.system,
      );
    } on Object catch (e, stackTrace) {
      // Relay and IO failures are expected on flaky networks; the run is left
      // unrecorded, so an inbox open an hour or more later asks again.
      Log.warning(
        'DM re-query below the window did not finish for '
        '${pubkeyForLogs(pubkey)}: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      if (e is StateError || e is TypeError || e is RangeError) {
        _errorReporter?.call(
          e,
          stackTrace,
          site: DmRepositoryReportableSites.belowWindowRequeryUnexpectedFailure,
        );
      }
    }
  }

  /// Whether a pass of [walks] read the whole band: every relay answered or
  /// refused for good, and at least one answered, as a pool read settles on
  /// refusals only beside a relay that answered.
  static bool _bandAnswered(List<_BandWalk> walks) =>
      walks.every((walk) => walk.answered || walk.refused) &&
      walks.any((walk) => walk.answered);

  /// Whether [stamp] lies less than [interval] seconds before [now]. A stamp
  /// from the future, written while the device clock ran fast, is not recent:
  /// trusting it would switch the re-query off until the clock caught up.
  static bool _isRecent(int? stamp, int now, int interval) =>
      stamp != null && stamp <= now && now - stamp < interval;

  /// Walks one relay with [readPage] from [from] down to [floor], each page
  /// starting at or below the oldest stamp of the page before. Stops when the
  /// relay sends nothing more, sends fewer than its cap, leaves a page
  /// unanswered or refuses it, the next page would start below [floor], or
  /// [DmHistoryDrainConfig.maxPages] is reached. Returns null when the ingest
  /// session ended.
  Future<_BandWalk?> _pageBelowWindow(
    String pubkey,
    int generation, {
    required int floor,
    required int from,
    required Future<_HistoryPage?> Function(int page, int until) readPage,
  }) async {
    var cursor = from;
    var pages = 0;
    var events = 0;
    var newGiftWraps = 0;
    _BandWalk walked({
      bool answered = true,
      bool refused = false,
      int? budgetStoppedAt,
    }) => (
      answered: answered,
      refused: refused,
      pages: pages,
      events: events,
      newGiftWraps: newGiftWraps,
      budgetStoppedAt: budgetStoppedAt,
    );
    for (var page = 0; page < DmHistoryDrainConfig.maxPages; page++) {
      if (_ingestSessionEnded(pubkey, generation)) return null;
      final result = await readPage(page, cursor);
      if (result == null) return null;
      pages++;
      events += result.events.length;
      newGiftWraps += result.newGiftWraps;
      // What an unanswered page carried is stored; the run is not recorded.
      if (!result.authoritative) {
        return walked(answered: false, refused: result.refusedForGood);
      }
      final resumeAt = result.resumeAt;
      if (resumeAt == null || !result.possiblyCapped) return walked();
      // `until` is inclusive, so the oldest second is read again; dedup
      // absorbs it.
      final next = resumeAt < cursor ? resumeAt : cursor - 1;
      if (next < floor) return walked();
      cursor = next;
    }
    return walked(budgetStoppedAt: cursor);
  }

  /// Reads one page of the kind-5 deletions addressed to [pubkey] between
  /// [since] and [until] from [onlyRelay], handling each as it arrives.
  /// Returns null when the ingest session ended.
  Future<_HistoryPage?> _handleDeletionPage(
    String pubkey,
    int generation, {
    required int page,
    required int until,
    required int since,
    required String onlyRelay,
  }) async {
    final read = await _readHistoryKinds(
      const [EventKind.eventDeletion],
      pubkey: pubkey,
      until: until,
      limit: DmHistoryDrainConfig.pageSize,
      subscriptionId: dmDeletionsSubscriptionId(
        dmBelowWindowRequerySubscriptionId(pubkey, page),
      ),
      since: since,
      onlyRelay: onlyRelay,
    );
    for (var i = 0; i < read.events.length; i++) {
      if (_ingestSessionEnded(pubkey, generation)) return null;
      await _handleIncomingEvent(read.events[i]);
      await _maybeYieldDuringDrain(i);
    }
    if (_ingestSessionEnded(pubkey, generation)) return null;
    return (
      events: read.events,
      authoritative: read.authoritative,
      refusedForGood: read.refusedForGood,
      possiblyCapped: read.possiblyCapped,
      resumeAt: read.events.isEmpty
          ? null
          : read.events.map((event) => event.createdAt).reduce(min),
      newGiftWraps: 0,
    );
  }

  /// Pages [filterFor]'s events newest→oldest after the gift-wrap drain
  /// reached the end, routing each through [_handleIncomingEvent]. Bounded by
  /// [DmHistoryDrainConfig.maxPages]. [label] names the pass in logs.
  /// [tempRelays] are asked beside the pool, as in [_fetchHistoryPage].
  ///
  /// Returns `true` only when every page it read was authoritative and the
  /// walk ended on an empty page, at the epoch, or at the page budget. Returns
  /// `false` when a page was not, the query threw, or the ingest session
  /// ended; a `false` result MUST NOT mark the drain complete, so a momentary
  /// outage cannot strand what the pass reads (#5304, #8209). A page that
  /// ended on terminal refusals counts as exhausted on first sight. Ambiguous
  /// refusals are confirmed only when the same relay and page return the same
  /// category on a later deferred drain retry. Passes share that bookkeeping,
  /// so each keys its pages from its own [pageKeyBase].
  Future<bool> _runRecoveryPass(
    String pubkey,
    int generation, {
    required String label,
    required nostr_filter.Filter Function(int until) filterFor,
    required String Function(int page) subscriptionIdFor,
    required int pageKeyBase,
    required bool allowRefusalConfirmation,
    List<String>? tempRelays,
  }) async {
    // A delayed pass confirms only a refusal seen both when its timer armed
    // and on the latest sweep that heard back about its page. A page answered
    // in between did not recur across the delay, and confirming it would end
    // restore early. A sweep that got no answer says nothing either way.
    final priorRefusals = allowRefusalConfirmation
        ? _armedRecoveryRefusals.intersection(_previousRecoveryRefusals)
        : const <String>{};
    final currentRefusals = <String>{};
    final pageAnswers = <int, _RecoveryPageAnswer>{};
    try {
      var cursor = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      var sawUnansweredPage = false;
      for (var page = 0; page < DmHistoryDrainConfig.maxPages; page++) {
        if (_ingestSessionEnded(pubkey, generation)) return false;
        final pageKey = pageKeyBase + page;
        final result = await runWithNostrQueryPriority(
          QueryPriority.low,
          () => _nostrClient.readEvents(
            [filterFor(cursor)],
            subscriptionId: dmReadAttemptSubscriptionId(
              subscriptionIdFor(page),
            ),
            useCache: false,
            tempRelays: tempRelays,
            requireAllRelaysSettled: true,
            timeout: DmHistoryDrainConfig.pageReadCap,
            silentRelayTimeout: DmHistoryDrainConfig.pageSilenceBound,
          ),
        );
        final events = result.events;
        final ambiguousRefusals = <String>{
          for (final entry in result.closedRelayReasons.entries)
            if (_unconfirmedRefusalCategories.contains(entry.value))
              '$pageKey|${entry.key}|${entry.value}',
        };
        currentRefusals.addAll(ambiguousRefusals);
        pageAnswers[pageKey] = (
          anyRelaySentEose: result.answeredNetworkRelayCount > 0,
          closedRelays: result.closedRelayReasons.keys.toSet(),
        );
        final refusalOnly =
            result.endedBy == QueryEnd.relayClosed &&
            result.answeredNetworkRelayCount > 0 &&
            result.unansweredRelayCount == 0 &&
            result.rateLimitedRelayCount == 0;
        // A terminal refusal says what the relay holds on first sight. Only an
        // ambiguous one has to recur, and only a deferred retry may confirm it.
        final confirmedRefusals =
            result.closedRelayReasons.isNotEmpty &&
            (ambiguousRefusals.isEmpty ||
                (allowRefusalConfirmation &&
                    ambiguousRefusals.every(priorRefusals.contains)));
        final authoritative =
            result.isComplete || (refusalOnly && confirmedRefusals);
        if (_ingestSessionEnded(pubkey, generation)) return false;
        if (authoritative && !result.isComplete) {
          // A settled refusal can be what lets restore finish for good, so
          // record which relays refused and why.
          final refusals = [
            for (final entry in result.closedRelayReasons.entries)
              '${entry.key} ${entry.value}',
          ];
          Log.info(
            '$label for ${pubkeyForLogs(pubkey)} counts '
            'page $page as answered despite relay refusals: '
            '${refusals.join(', ')}',
            category: LogCategory.system,
          );
        }
        if (events.isEmpty) {
          // An empty page is genuine exhaustion only if every relay answered
          // it: with EOSE, a terminal refusal, or an ambiguous refusal a
          // deferred retry confirmed. No relay taking the REQ, a silent relay,
          // or a refusal not yet confirmed arrives as an ordinary empty list,
          // and concluding "nothing to recover" would let the caller mark the
          // drain complete and permanently strand what this pass reads (the
          // #5202 failure mode, mirrored here).
          return authoritative && !sawUnansweredPage;
        }
        if (!authoritative) sawUnansweredPage = true;
        for (var i = 0; i < events.length; i++) {
          if (_ingestSessionEnded(pubkey, generation)) return false;
          // History is stored by now, so a deletion that names none of it
          // rarely finds its message later this session, and holding it
          // could push a live deletion out of the cap.
          await _handleIncomingEvent(events[i], holdEarlyDeletions: false);
          await _maybeYieldDuringDrain(i);
        }
        // Step strictly below the oldest event seen so the loop terminates;
        // `until` is inclusive, so a re-requested boundary is read again and
        // absorbed: [_handleNip04Event] dedups a message, and a deletion
        // already applied is a no-op.
        final minCreatedAt = events
            .map((event) => event.createdAt)
            .reduce((a, b) => a < b ? a : b);
        final next = minCreatedAt < cursor ? minCreatedAt : cursor - 1;
        if (next <= 0) return !sawUnansweredPage;
        cursor = next;
      }
      // Page budget exhausted. These passes read low-volume kinds after the
      // gift-wrap drain already reached the end, so treat this as done rather
      // than looping a re-drain for a pathologically long history.
      return !sawUnansweredPage;
    } on Object catch (e, stackTrace) {
      // Relay/IO failures are expected on flaky networks. Returning false
      // defers drain completion so recovery retries later rather than
      // silently skipping it and marking complete. See #5304.
      Log.warning(
        '$label did not finish for ${pubkeyForLogs(pubkey)}: '
        '$e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      // A programming-invariant failure would otherwise defer the drain on
      // every retry while reading like an ordinary relay failure.
      if (e is StateError || e is TypeError || e is RangeError) {
        _errorReporter?.call(
          e,
          stackTrace,
          site: DmRepositoryReportableSites.historyDrainUnexpectedFailure,
        );
      }
      return false;
    } finally {
      // A pending read can finish after logout, account switch, or teardown.
      // _resetState clears this memory for the next session; do not let the
      // stale sweep repopulate it with another account's refusal signatures.
      if (!_ingestSessionEnded(pubkey, generation)) {
        _previousRecoveryRefusals = {
          ...currentRefusals,
          for (final sighting in _previousRecoveryRefusals)
            if (!_recoverySightingAnswered(sighting, pageAnswers)) sighting,
        };
      }
    }
  }

  /// Whether this sweep heard back about [sighting]'s page from its relay.
  /// The relay closing the page again answers it; so does any relay sending
  /// EOSE, since the result counts EOSE without naming the relay.
  static bool _recoverySightingAnswered(
    String sighting,
    Map<int, _RecoveryPageAnswer> pageAnswers,
  ) {
    final parts = sighting.split('|');
    final answer = pageAnswers[int.parse(parts.first)];
    if (answer == null) return false;
    final relay = parts.sublist(1, parts.length - 1).join('|');
    return answer.anyRelaySentEose || answer.closedRelays.contains(relay);
  }

  /// Whether a DM history recovery (the backfill drain or a failed-decrypt
  /// replay) is actively doing work right now. The inbox surfaces this as a
  /// restore progress indicator so the user knows chats are still being
  /// recovered after a reinstall. See #5202.
  bool get isRecoveringHistory => _activeRecoveryOps > 0;

  /// Broadcasts changes to [isRecoveringHistory]. Does not replay the current
  /// value, so callers should seed with [isRecoveringHistory] (e.g.
  /// `historyRecoveryStream.startWith(repo.isRecoveringHistory)`). See #5202.
  Stream<bool> get historyRecoveryStream => _recoveryStateController.stream;

  /// Whether history recovery has completed at least once for the current user.
  ///
  /// Until this is `true` — notably the post-reinstall window while the drain
  /// pages back through history — the inbox MUST NOT segregate conversations
  /// into message requests. After a wipe a previously-accepted chat
  /// re-materializes from the peer's message before the user's own
  /// (self-wrapped) message is re-ingested, so `currentUserHasSent` is still
  /// `false` and the conversation would transiently classify as a request even
  /// though the user had replied. Gating the request split on this flag closes
  /// that window; it flips `true` (and re-fires the recovery stream via
  /// [_endRecovery]) when the drain reaches relay exhaustion. Falls back to
  /// `true` when uninitialized so the inbox never hides the split forever.
  /// See #5304.
  ///
  /// It stays `true` through a later forced recovery pass — a drain-version
  /// bump, or the own-inbox coverage re-arm — on an install that already
  /// completed a drain once. That install's own replies are already in its
  /// database, so the misclassification this guards against cannot happen,
  /// while a closed gate would hide every request the user could see
  /// yesterday and raise the "haven't finished restoring" banner each time
  /// the pass deferred. Those passes recover history the user never saw;
  /// they must not read as history the user lost. See #8550.
  bool get hasCompletedHistoryRecoveryBefore {
    final syncState = _syncState;
    if (syncState == null || _userPubkey.isEmpty) return true;
    return syncState.historyDrainCompletedBefore(_userPubkey);
  }

  /// Whether history recovery has run, completed, or is currently running for
  /// the current user.
  ///
  /// A fresh install starts with `historyDrainComplete == false`, but that does
  /// not mean every brand-new empty conversation should be qualified as
  /// incomplete before the user has ever opened Messages and armed the drain.
  /// The drain stamps the current logic version before it does relay work, so
  /// this distinguishes "not attempted yet" from "attempted but still not
  /// complete" without inventing per-conversation sync state.
  bool get hasAttemptedHistoryRecovery {
    final syncState = _syncState;
    if (syncState == null || _userPubkey.isEmpty) return true;
    return isRecoveringHistory ||
        syncState.historyDrainComplete(_userPubkey) ||
        syncState.drainVersion(_userPubkey) >= DmSyncState.currentDrainVersion;
  }

  void _beginRecovery() {
    _activeRecoveryOps++;
    if (_activeRecoveryOps == 1 && !_recoveryStateController.isClosed) {
      _recoveryStateController.add(true);
    }
  }

  void _endRecovery() {
    if (_activeRecoveryOps == 0) return;
    _activeRecoveryOps--;
    if (_activeRecoveryOps == 0 && !_recoveryStateController.isClosed) {
      _recoveryStateController.add(false);
    }
  }

  /// Recovers the user's full DM history from relays once per install.
  ///
  /// On reinstall the local DB and [DmSyncState] are wiped, so the live
  /// subscription's bounded first-open window (`limit:50`) only persists
  /// the most-recent conversations; the rest are absent from the
  /// conversation list (a pure local-DB projection) with no UI path to
  /// recover them. This drains older pages newest→oldest until the relay
  /// is exhausted (or [DmHistoryDrainConfig.maxPages] is reached),
  /// backfilling every conversation that still has events on a relay.
  /// See #4953.
  ///
  /// Idempotent and resumable: once a clean drain has completed for the user
  /// ([DmSyncState.historyDrainComplete]) a call only re-reads the stamps
  /// below the live window, at most once a day (#8439); an interrupted drain
  /// resumes from the persisted boundary on the next call. Concurrent
  /// callers share one in-flight run. Runs in the background — per-event
  /// decryption already offloads to a [compute] isolate — so it is safe to
  /// fire-and-forget whenever a DM surface opens.
  Future<void> backfillHistoryIfNeeded() {
    return _backfillHistoryIfNeeded();
  }

  /// [allowRefusalConfirmation] is passed only for the bounded retry
  /// timer's pass, whose delay is what separates two sightings of an ambiguous
  /// refusal. If that timer fires during a non-confirming drain while a
  /// refusal awaits confirmation, its confirmation pass is queued to run as
  /// soon as the active drain finishes.
  Future<void> _backfillHistoryIfNeeded({
    bool allowRefusalConfirmation = false,
  }) {
    final existing = _historyDrain;
    if (existing != null) {
      if (allowRefusalConfirmation && !_historyDrainCanConfirmRefusal) {
        if (_armedRecoveryRefusals.isNotEmpty) {
          _pendingRefusalConfirmation = true;
          Log.info(
            'DM history retry for ${pubkeyForLogs(_userPubkey)} will confirm '
            'a relay refusal after the active drain finishes',
            category: LogCategory.system,
          );
        } else {
          Log.info(
            'DM history retry for ${pubkeyForLogs(_userPubkey)} joined a '
            'drain already in flight; no relay refusal awaits confirmation',
            category: LogCategory.system,
          );
        }
      }
      return existing;
    }
    final drain = _sessionReads.run(
      () => _runHistoryDrain(
        allowRefusalConfirmation: allowRefusalConfirmation,
      ),
    );
    _historyDrain = drain;
    _historyDrainCanConfirmRefusal = allowRefusalConfirmation;
    unawaited(
      drain.whenComplete(() {
        if (!identical(_historyDrain, drain)) return;
        _historyDrain = null;
        _historyDrainCanConfirmRefusal = false;
        if (!_pendingRefusalConfirmation) return;
        _pendingRefusalConfirmation = false;
        if (_syncState?.historyDrainComplete(_userPubkey) ?? false) return;
        unawaited(
          _backfillHistoryIfNeeded(allowRefusalConfirmation: true),
        );
      }),
    );
    return drain;
  }

  /// Replays gift wraps that previously failed NIP-44 decryption.
  ///
  /// On remote-signer accounts (Keycast RPC) each gift-wrap decrypt is a
  /// network call, so a transient failure during the history-drain burst
  /// would otherwise silently drop the conversation. Those wraps are
  /// persisted raw (see [_handleGiftWrapEvent]); this replays each back
  /// through the decrypt + persist pipeline, newest first, capped at
  /// [DmHistoryDrainConfig.maxDecryptRetries] attempts per wrap so a
  /// permanently-undecryptable wrap cannot loop forever (rows that exhaust
  /// the cap are dropped). Each replay routes through [_handleIncomingEvent]
  /// so it serializes on the same `_eventLock` as the live subscription and
  /// the drain. Concurrent callers share one in-flight pass. A no-op when no
  /// failed-decrypt DAO is wired. Safe to fire-and-forget from the inbox
  /// BLoC on every open. See #5202.
  Future<void> retryPendingDecryptions() {
    final existing = _pendingDecryptRetry;
    if (existing != null) return existing;
    final run = _runPendingDecryptRetry();
    _pendingDecryptRetry = run;
    unawaited(
      run.whenComplete(() {
        if (identical(_pendingDecryptRetry, run)) _pendingDecryptRetry = null;
      }),
    );
    return run;
  }

  /// Whether the session a background ingest pass started under has ended —
  /// the repository was torn down, the user switched, or an explicit
  /// [stopListening] bumped the session token.
  ///
  /// Every ingest-loop guard reads this one predicate so they cannot drift
  /// apart: #7318 was six guards that all tested `_disposed || _userPubkey`
  /// while the live-subscription path had already moved on to the token.
  bool _ingestSessionEnded(String pubkey, int generation) =>
      _disposed || _userPubkey != pubkey || _resetGeneration != generation;

  /// Ends the outgoing session's restore and catch-up reads, and gives the
  /// next session a scope of its own.
  void _endSessionReads() {
    _sessionReads.end();
    _sessionReads = ReadScope();
  }

  Future<void> _runPendingDecryptRetry() async {
    // Same shape as the drain: deleteExhausted below is a write, and it runs
    // ahead of the first session guard. See #7318.
    if (_disposed || !isInitialized) return;
    final dao = _pendingGiftWrapsDao;
    if (dao == null) return;
    final pubkey = _userPubkey;
    final gen = _resetGeneration;
    var began = false;
    try {
      // Drop wraps that exhausted the retry cap so the queue cannot grow
      // without bound — a permanently-undecryptable wrap or spammed kind-1059
      // events addressed to the user would otherwise linger forever. See #5202.
      final abandoned = await dao.deleteExhausted(
        ownerPubkey: pubkey,
        maxAttempts: DmHistoryDrainConfig.maxDecryptRetries,
      );
      if (abandoned > 0) {
        final summary =
            'Removed $abandoned unprocessed gift wraps from the local retry '
            'queue after ${DmHistoryDrainConfig.maxDecryptRetries} attempts';
        Log.warning(
          '$summary for ${pubkeyForLogs(pubkey)}',
          category: LogCategory.system,
        );
        _errorReporter?.call(
          StateError(summary),
          StackTrace.current,
          site: DmRepositoryReportableSites.pendingDecryptExhausted,
        );
      }
      final pending = await dao.getRetryable(
        ownerPubkey: pubkey,
        maxAttempts: DmHistoryDrainConfig.maxDecryptRetries,
      );
      if (pending.isEmpty) return;
      // Only signal "recovering" once there is genuine work, so a normal
      // inbox open (empty queue) never flickers the progress indicator.
      _beginRecovery();
      began = true;
      for (var i = 0; i < pending.length; i++) {
        if (_ingestSessionEnded(pubkey, gen)) return;
        final row = pending[i];
        // Already recovered by the live sub / drain — clear the stale row so
        // it does not linger and re-query on every inbox open.
        if (await _directMessagesDao.hasGiftWrap(
          row.giftWrapId,
          ownerPubkey: pubkey,
        )) {
          await dao.deletePending(
            giftWrapId: row.giftWrapId,
            ownerPubkey: pubkey,
          );
          continue;
        }
        final Event giftWrapEvent;
        try {
          giftWrapEvent = Event.fromJson(
            jsonDecode(row.rawJson) as Map<String, dynamic>,
          );
        } on Object catch (e, stackTrace) {
          // Corrupt stored JSON — drop it so it cannot loop. We wrote this
          // JSON ourselves, so a parse failure is a programming invariant and
          // costs the user an inbound message; report it rather than dropping
          // silently.
          Log.error(
            'Corrupt pending gift wrap ${row.giftWrapId} for '
            '${pubkeyForLogs(pubkey)}; '
            'dropping an unrecoverable inbound message',
            category: LogCategory.system,
            error: e,
            stackTrace: stackTrace,
          );
          _errorReporter?.call(
            e,
            stackTrace,
            site: DmRepositoryReportableSites.pendingDecryptCorruptPayload,
          );
          await dao.deletePending(
            giftWrapId: row.giftWrapId,
            ownerPubkey: pubkey,
          );
          continue;
        }
        // Re-check after the awaits above so an account switch or a teardown
        // mid-pass never replays the old user's wrap under the new session.
        if (_ingestSessionEnded(pubkey, gen)) return;
        // Route through _handleIncomingEvent so the replay serializes on the
        // same _eventLock as the live subscription and the drain. A
        // successful decrypt deletes the pending row inside
        // _handleGiftWrapEvent; a failure increments its attempts.
        // A wrap recovered while a catch-up is still holding stamps back is
        // held with them, or saving its stamp could move the window past the
        // older wraps of that batch (#10191).
        final catchUp = _liveCatchUp;
        if (catchUp != null && catchUp.holdsStamps) {
          await _handleHeld(catchUp, giftWrapEvent);
        } else {
          await _handleIncomingEvent(giftWrapEvent);
        }
        // WS3: yield periodically so a large retry queue cannot starve frame
        // rendering. See #5391.
        await _maybeYieldDuringDrain(i);
      }
    } on Object catch (e, stackTrace) {
      // Relay/DB/IO failures here are expected (e.g. a transient read-only
      // DB) and NOT reportable; the pass resumes on the next inbox open since
      // rows are removed only on success, cap, or corruption.
      Log.error(
        'DM decrypt-retry pass failed (will resume on next inbox open): $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    } finally {
      if (began) _endRecovery();
    }
  }

  Future<void> _runHistoryDrain({
    required bool allowRefusalConfirmation,
  }) async {
    // Ahead of isInitialized, which stopListening() deliberately leaves true so
    // a restart can re-open: the preamble below writes before reaching the
    // first session guard. upgradeDrainVersionIfNeeded re-stamps the drain
    // version, and an absent key reads as version 0, so once the account
    // cleanup has wiped DmSyncState this pass always writes. See #7318.
    if (_disposed || !isInitialized) return;
    final syncState = _syncState;
    if (syncState == null) return;
    // Pin the user for the whole drain so an account switch mid-drain can
    // never mark the wrong pubkey complete or query for the new user.
    final pubkey = _userPubkey;
    // Pin the session token alongside the user. _disposed alone would stop a
    // drain on the stopListening() path, but a stop immediately followed by a
    // restart on this instance clears it again under an in-flight drain.
    final gen = _resetGeneration;
    // A run in progress supersedes a resume armed by an earlier deferral; if
    // this run defers too it arms a fresh one against the pool it saw, unless
    // a refusal window's one reconnect sweep is already spent.
    unawaited(_drainRelayReadySubscription?.cancel());
    _drainRelayReadySubscription = null;
    // Heal poisoned boundaries before the drain reads them, as startListening
    // does: a drain can run before any subscription has opened, and one seeded
    // from a floor below 2020 skips the real history and latches complete.
    await syncState.repairPoisonedBoundaries(pubkey);
    // Run this before the ordinary version stamp: that ordering distinguishes
    // a pre-fix generation-5 install from a fresh install starting its first
    // drain on this build. See #8550 and #8646.
    await syncState.migrateHistoryDrainCompletion(pubkey);
    // One-time forced re-drain: installs that completed under an older,
    // buggy drain (pre-#5202) are stuck with historyDrainComplete=true while
    // the relay still holds unrecovered history. A drain-version bump clears
    // the stale flag once so recovery runs again. No-op once at the current
    // version, so it does not loop on every inbox open. See #5202.
    await syncState.upgradeDrainVersionIfNeeded(pubkey);
    if (syncState.historyDrainComplete(pubkey) &&
        !syncState.drainCoveredOwnInbox(pubkey)) {
      // Completed before the drain recorded whether it knew the user's
      // advertised inbox relays — so it may have declared history complete
      // having never asked them. Fixing that forward helps nobody already
      // latched, and there is no user-facing resync, so spend one conclusive
      // read to find out.
      final recovery = await _drainOwnInboxRelays(pubkey, gen);
      if (_ingestSessionEnded(pubkey, gen)) return;
      if (recovery.conclusive) {
        // Either answer settles it. A list means the earlier run may have
        // missed whole relays, so re-arm once. No list means the pool was
        // always the whole story and the completion was honest. Recording it
        // either way is what stops this costing a read on every inbox open.
        await syncState.setDrainCoveredOwnInbox(pubkey);
        if (recovery.relays != null) {
          await syncState.rearmDrainForOwnInbox(pubkey);
          Log.info(
            'DM history drain re-armed for ${pubkeyForLogs(pubkey)}: the '
            "completed run never read the account's own DM inbox relays, "
            'which are now known',
            category: LogCategory.system,
          );
        }
      }
    }
    if (syncState.historyDrainComplete(pubkey)) {
      Log.info(
        'DM history drain skipped for ${pubkeyForLogs(pubkey)}: already '
        'complete',
        category: LogCategory.system,
      );
      await _requeryBelowWindowIfDue(syncState, pubkey, gen);
      return;
    }

    Log.info(
      'DM history drain starting for ${pubkeyForLogs(pubkey)} '
      '(connected relays ${_nostrClient.connectedRelayCount}/'
      '${_nostrClient.configuredRelayCount})',
      category: LogCategory.system,
    );

    _beginRecovery();
    DmDecryptWorker? drainDecryptIsolate;
    try {
      // Spawn one drain-scoped decrypt isolate for local-key signers so the
      // whole backfill pays a single isolate spawn instead of one per chunk
      // (#5391 review). Remote / test signers leave it null and the batch path
      // falls through to the unchanged per-event decryptor. Inside the `try`
      // so the `finally` always reclaims it. See #5391.
      final drainSigner = _signer;
      if (drainSigner is IsolateDecryptSigner &&
          drainSigner.canDecryptInIsolate) {
        try {
          final spawned = await _decryptIsolateSpawner(
            drainSigner.withPrivateKeyHex((k) => k),
          );
          if (_ingestSessionEnded(pubkey, gen)) {
            spawned.close();
            return;
          }
          drainDecryptIsolate = spawned;
          _drainDecryptIsolate = spawned;
        } on Object catch (e, stackTrace) {
          Log.error(
            'DM decrypt isolate spawn failed; using per-event decrypt: $e',
            category: LogCategory.system,
            error: e,
            stackTrace: stackTrace,
          );
        }
      }

      // Remote signers (no decrypt isolate) validate each gift wrap on the
      // main isolate inside GiftWrapUtil.getRumorEvent. Bring up the shared
      // key-less verify isolate so that id + Schnorr work moves off the main
      // isolate; local-key signers already validate inside their decrypt
      // isolate, so they skip this. On spawn failure _ensureVerifyIsolate
      // logs, returns null, and wraps validate inline. See #5424.
      if (drainDecryptIsolate == null) {
        await _ensureVerifyIsolate();
        if (_ingestSessionEnded(pubkey, gen)) return;
      }

      // The relay filters `until:` on the OUTER gift-wrap created_at, which
      // NIP-59 randomizes up to 2 days into the past — so the cursor tracks
      // fetched events' outer timestamps, NOT the rumor times recorded in
      // oldestSyncedAt. Resume from the persisted drain cursor when an
      // earlier run was interrupted or page-capped; otherwise seed below
      // the live subscription's discovered boundary (oldestSyncedAt); else
      // now.
      var cursor =
          syncState.historyDrainCursor(pubkey) ??
          syncState.oldestSyncedAt(pubkey) ??
          DateTime.now().millisecondsSinceEpoch ~/ 1000;

      // Resolve the user's OWN kind-10050 inbox relays once for the whole
      // drain and dial every page at them as well as the pool, so the backfill
      // reads gift wraps delivered outside the default pool. `null` keeps
      // default-pool-only behavior. See #4974.
      final inbox = await _drainOwnInboxRelays(pubkey, gen);
      if (_ingestSessionEnded(pubkey, gen)) return;
      final ownInbox = inbox.relays;

      var reachedEnd = false;
      // Set by any page not every relay settled — empty or not. Freezes the
      // durable cursor and blocks completion for the rest of this run, so a
      // window one relay never answered is re-requested rather than skipped
      // past. See the partial-page guard below. #8209.
      //
      // Seeded true when the inbox itself could not be read: that is the same
      // defect one level up — the fan-out is missing whole relays rather than
      // one relay in it staying silent — and it must not latch completion
      // either.
      var sawUnansweredPage = !inbox.conclusive;
      var partialViewReason = 'an earlier page was not fully settled';
      if (sawUnansweredPage) {
        partialViewReason = ownInbox == null
            ? "the account's own DM inbox relays could not be read, so this "
                  'run paged the default pool only'
            : "the account's own DM inbox list could not be confirmed by a "
                  'relay, so this run paged the pool and the relays the '
                  'session memo holds';
        // Pin the resume point before paging, for the same reason the in-loop
        // pins exist: this run persists messages, which drags oldestSyncedAt
        // down, and an unpinned next run would seed below the windows the
        // inbox relays still have to be asked for.
        await syncState.setHistoryDrainCursor(pubkey, cursor);
        Log.warning(
          'DM history drain for ${pubkeyForLogs(pubkey)}: $partialViewReason; '
          'holding the resume cursor at $cursor and deferring completion to '
          'the next inbox open.',
          category: LogCategory.system,
        );
      }
      var pagesRun = 0;
      var totalEvents = 0;
      var unsettledRetriesRemaining =
          DmHistoryDrainConfig.unsettledPageRetriesPerRun;
      for (var page = 0; page < DmHistoryDrainConfig.maxPages; page++) {
        // Bail if the user switched or the repository was torn down.
        if (_ingestSessionEnded(pubkey, gen)) return;
        final subscriptionId = dmHistoryDrainSubscriptionId(pubkey, page);
        final firstHistoryPage = await _fetchHistoryPage(
          until: cursor,
          limit: DmHistoryDrainConfig.pageSize,
          subscriptionId: subscriptionId,
          pubkey: pubkey,
          generation: gen,
          tempRelays: ownInbox,
        );
        if (firstHistoryPage == null) return;
        var historyPage = firstHistoryPage;
        while (!historyPage.authoritative && unsettledRetriesRemaining > 0) {
          unsettledRetriesRemaining--;
          final retryPage = await _fetchHistoryPage(
            until: cursor,
            limit: DmHistoryDrainConfig.pageSize,
            subscriptionId: subscriptionId,
            pubkey: pubkey,
            generation: gen,
            tempRelays: ownInbox,
          );
          if (retryPage == null) return;
          historyPage = retryPage;
        }
        final events = historyPage.events;
        // _fetchHistoryPage's own guard sits at the top of its persist loop,
        // so the last event's persist and the yield after it are both
        // suspension points it cannot see past — it returns the page either
        // way. Re-check here or a teardown landing in that gap still reaches
        // setHistoryDrainCursor below and re-seeds the wiped state. See #7318.
        if (_ingestSessionEnded(pubkey, gen)) return;
        pagesRun++;
        totalEvents += events.length;
        if (events.isEmpty) {
          // An empty page is genuine history exhaustion ONLY if a relay
          // actually ANSWERED it. Connected is not answered: a write-only
          // relay and one whose socket died since its last status update both
          // still count as connected, so the old `connectedRelayCount` test
          // could not see a fan-out nobody took, a relay that refused the REQ
          // with `CLOSED`, or a page the settle window completed on the
          // relays that did answer. Marking the drain complete on any of those
          // permanently strands unrecovered history (#5202 root cause, #8209).
          // Defer instead: leave historyDrainComplete unset and resume on the
          // next inbox open from the window this run pins below.
          if (!historyPage.authoritative) {
            if (!sawUnansweredPage) {
              // Pin the resume point at this window before giving up on the
              // run. Falling back to the seed is not safe: with no cursor
              // persisted the next run seeds from oldestSyncedAt, which this
              // run's own persisted messages drag downward (recordSeen), so
              // the window would be skipped by the events it did return.
              await syncState.setHistoryDrainCursor(pubkey, cursor);
              Log.warning(
                'DM history drain page $subscriptionId saw an empty page '
                'that no relay answered for '
                '${pubkeyForLogs(pubkey)}; holding the resume cursor at '
                '$cursor and deferring completion to the next inbox open.',
                category: LogCategory.system,
              );
            }
            _resumeDrainWhenRelayConnects(pubkey, gen);
            return;
          }
          reachedEnd = true;
          break;
        }

        if (!historyPage.authoritative) {
          // A page that carried events but which not every relay settled: one
          // relay answered while another never did, so this window can still
          // hold events this page did not see. The events it did return are
          // real and already persisted. What must not happen is the durable
          // cursor moving below a window we have only partly seen — the
          // unanswered relay's events in it would never be requested again,
          // and a later authoritative empty page would then latch completion
          // over the gap. That is the same permanent strand as latching on an
          // empty page, one window wide instead of the whole tail.
          //
          // So: keep paging, because this run should still recover everything
          // the relays that DID answer hold; stop persisting, so the next run
          // resumes from the last window every relay settled and re-requests
          // this one (dedup absorbs the overlap); and do not complete off this
          // run. See #8209.
          if (!sawUnansweredPage) {
            // Pin the resume point at the top of this window, for the same
            // reason as the empty case above: an unpinned run falls back to
            // oldestSyncedAt, which this page's own persisted messages have
            // already dragged below the window we still need to re-read.
            await syncState.setHistoryDrainCursor(pubkey, cursor);
            Log.warning(
              'DM history drain page $subscriptionId saw a page not every '
              'relay settled for '
              '${pubkeyForLogs(pubkey)}; holding the resume cursor at '
              '$cursor and deferring completion to the next inbox open.',
              category: LogCategory.system,
            );
          }
          sawUnansweredPage = true;
        }

        // Step strictly below the oldest event seen so the loop always
        // makes progress. `until` is inclusive, so re-requesting the
        // boundary on a saturated page is absorbed by hasGiftWrap dedup
        // rather than lost.
        final resumeAt = historyPage.resumeAt!;
        cursor = resumeAt < cursor ? resumeAt : cursor - 1;
        if (cursor <= 0) {
          reachedEnd = true;
          break;
        }
        // Persist the boundary so an interrupted or page-capped run
        // resumes from here on the next inbox open rather than restarting
        // from the top. Frozen once a page went unanswered, so the resume
        // point never moves below a window that page may not have seen whole.
        if (!sawUnansweredPage) {
          await syncState.setHistoryDrainCursor(pubkey, cursor);
          _resetAutomaticDrainRetriesAfterProgress();
        }
      }

      if (reachedEnd && !sawUnansweredPage) {
        // Before declaring history complete, recover the user's OWN outgoing
        // NIP-04 messages. The paged drain above filters `p:[self]`, which
        // matches incoming NIP-04 and the user's NIP-17 self-wraps but never
        // the user's outgoing kind-4 (`author=self, p=recipient`, per NIP-04),
        // so a legacy conversation the user only ever replied to over NIP-04
        // could not re-prove `currentUserHasSent` and stayed stranded under
        // "Message requests". See #5304.
        //
        // Defer completion if this pass couldn't run against a live relay
        // (e.g. a momentary disconnect in this window) or a relay refused it
        // ambiguously, so a flaky network never silently skips recovery AND
        // marks the drain complete. It resumes on the bounded delayed retry,
        // a relay reconnect or the next inbox open; only the delayed retry can
        // confirm an ambiguous refusal.
        final nip04Recovered = await _recoverOutgoingNip04(
          pubkey,
          gen,
          allowRefusalConfirmation: allowRefusalConfirmation,
        );
        // Deletions last, once every message they can name is stored. The
        // same deferral applies: an unsettled pass leaves history incomplete.
        final deletionsRecovered =
            nip04Recovered &&
            await _recoverDeletions(
              pubkey,
              gen,
              tempRelays: ownInbox,
              allowRefusalConfirmation: allowRefusalConfirmation,
            );
        if (deletionsRecovered) {
          // This run reached a conclusive answer about the account's own
          // inbox relays — completion is only reachable when it did — so a
          // later session never has to spend a read finding that out.
          await syncState.setDrainCoveredOwnInbox(pubkey);
          await syncState.markHistoryDrainComplete(pubkey);
          _resetAutomaticDrainRetriesAfterProgress();
          if (!_ingestSessionEnded(pubkey, gen)) {
            // A retry kept to confirm a refusal would only re-enter a drain
            // that is now complete.
            _drainRetryTimer?.cancel();
            _drainRetryTimer = null;
          }
          // Restore read state now that the full conversation set is present:
          // last-sent floor + any stashed read markers. #4977.
          await _restoreReadStateAfterDrain(pubkey, gen);
          Log.info(
            'DM history drain complete for ${pubkeyForLogs(pubkey)}: '
            'pages=$pagesRun, eventsFetched=$totalEvents',
            category: LogCategory.system,
          );
        } else {
          final pass = nip04Recovered
              ? 'DM deletion recovery'
              : 'outgoing NIP-04 recovery';
          Log.warning(
            'DM history drain reached the end for ${pubkeyForLogs(pubkey)} but '
            '$pass could not complete (a relay did not settle the read, or '
            'refused it and the refusal is not confirmed yet); deferring '
            'completion.',
            category: LogCategory.system,
          );
          _resumeDrainWhenRelayConnects(pubkey, gen);
        }
      } else if (reachedEnd) {
        // Reached the end of what the answering relays hold, but an earlier
        // page in this run was not fully settled, so the run has no standing
        // to call history exhausted. The resume cursor is still parked above
        // that window; the next inbox open re-requests it. #8209.
        Log.warning(
          'DM history drain reached the end for ${pubkeyForLogs(pubkey)} but '
          '$partialViewReason; deferring completion to the '
          'next inbox open.',
          category: LogCategory.system,
        );
        _resumeDrainWhenRelayConnects(pubkey, gen);
      } else {
        // Page cap hit: leave historyDrainComplete unset and the cursor
        // persisted so the next inbox open resumes the remaining history
        // instead of permanently truncating it for heavy users. See #4953.
        // Report the DURABLE cursor, not the loop's: once a page goes
        // unsettled the persist above is frozen while `cursor` keeps
        // descending, so the two diverge in exactly the case a reader of
        // this line is trying to diagnose. See #8209.
        Log.warning(
          'DM history drain paused at the page cap '
          '(${DmHistoryDrainConfig.maxPages}) for ${pubkeyForLogs(pubkey)} '
          'after '
          '$totalEvents events; will resume from the persisted cursor '
          '(${syncState.historyDrainCursor(pubkey) ?? cursor}) on the next '
          'inbox open.',
          category: LogCategory.system,
        );
      }
    } on Object catch (e, stackTrace) {
      // Relay/IO failures are expected on flaky networks and are NOT
      // reportable (see error_handling.md). Leaving historyDrainComplete
      // unset lets the next inbox open resume the drain.
      Log.error(
        'DM history drain failed (will resume on next inbox open): $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      if (e is StateError || e is TypeError || e is RangeError) {
        _errorReporter?.call(
          e,
          stackTrace,
          site: DmRepositoryReportableSites.historyDrainUnexpectedFailure,
        );
      }
    } finally {
      // Kill the drain-scoped decrypt isolate (reclaiming the resident key)
      // before clearing the recovery flag. Runs on every exit path — page
      // cap, exhaustion, user-switch / teardown bail, or error. See #5391.
      // The shared verify isolate deliberately survives the drain: it holds
      // no key, and live-subscription wraps keep verifying through it.
      drainDecryptIsolate?.close();
      if (identical(_drainDecryptIsolate, drainDecryptIsolate)) {
        _drainDecryptIsolate = null;
      }
      _endRecovery();
    }
  }

  /// Resumes a deferred history drain once a relay connects that was not
  /// connected the last time the pool was observed.
  ///
  /// Every relay-availability deferral leaves `historyDrainComplete` unset
  /// and waits for "the next inbox open". But the inbox is already open,
  /// showing the restore-paused banner, and its Retry re-runs the drain
  /// against whatever the pool looks like at that instant — against an
  /// idle-disconnected pool that is the same failure again. Like the labeler
  /// and feed services, this holds a one-shot relay-status listener, but uses
  /// a finer trigger: a rising edge. It re-runs the drain when a relay becomes
  /// connected that was not connected at the previous observation — one the
  /// deferral did not have, or one it had whose socket has since dropped and
  /// come back. The second case is how a relay that took the REQ and never
  /// answered gets a second chance: it still counts as connected when the
  /// drain gives up, the SDK's silent-relay repair then cycles that socket,
  /// and only the reconnection can say the relay is answering again. Keyed on
  /// the deferral-time snapshot alone, that reconnection was ignored and the
  /// banner stayed up until a manual retry (verified against a paused relay,
  /// #8643). A relay merely reporting again while still connected is not an
  /// edge. A relay that repeatedly reconnects without answering can therefore
  /// re-drive the bounded drain, at most once per armed refusal-confirmation
  /// window. Other deferrals keep their reconnect behavior. At most
  /// one listener is armed at a time, a new run supersedes it, and teardown
  /// cancels it. A page-cap pause deliberately does not arm one: that budget
  /// resumes on the next inbox open by design. See #8550.
  void _resumeDrainWhenRelayConnects(String pubkey, int generation) {
    // A drain that outlived its session must not cancel the retry the current
    // session armed; _resetState already cancelled the stale session's own.
    if (_ingestSessionEnded(pubkey, generation)) return;
    unawaited(_drainRelayReadySubscription?.cancel());
    _drainRelayReadySubscription = null;
    // A non-confirming sweep can defer while the delayed confirmation remains
    // pending. While an ambiguous recovery refusal awaits confirmation, any
    // deferral keeps that deadline and slot, whatever made it defer; with none
    // awaiting, each reconnect resumes the drain as before.
    if (_armedRecoveryRefusals.isNotEmpty &&
        (_drainRetryTimer != null || _pendingRefusalConfirmation)) {
      // A queued confirmation starts as this drain ends and cancels any
      // listener armed here, so only a kept timer needs one.
      if (_drainRetryTimer != null) {
        if (!_confirmationWindowRelayEdgeUsed) {
          _listenForDrainRelayReconnect(pubkey, generation);
        } else {
          Log.info(
            'DM history drain for ${pubkeyForLogs(pubkey)} keeps its delayed '
            'retry to confirm a relay refusal; further reconnects wait for it',
            category: LogCategory.system,
          );
        }
      }
      return;
    }
    _drainRetryTimer?.cancel();
    _drainRetryTimer = null;
    if (_automaticDrainRetryCount >=
        DmHistoryDrainConfig.deferredRetryDelays.length) {
      Log.warning(
        'DM history drain for ${pubkeyForLogs(pubkey)} exhausted its '
        'automatic no-progress retry budget; waiting for a manual retry or '
        'a later session.',
        category: LogCategory.system,
      );
      return;
    }
    _confirmationWindowRelayEdgeUsed = false;
    // _previousRecoveryRefusals is only ever reassigned to a fresh set, never
    // mutated in place, so aliasing it here needs no defensive copy.
    _armedRecoveryRefusals = _previousRecoveryRefusals;
    _listenForDrainRelayReconnect(pubkey, generation);
    final delay =
        DmHistoryDrainConfig.deferredRetryDelays[_automaticDrainRetryCount++];
    _drainRetryTimer = Timer(delay, () {
      _drainRetryTimer = null;
      unawaited(_drainRelayReadySubscription?.cancel());
      _drainRelayReadySubscription = null;
      if (_ingestSessionEnded(pubkey, generation)) return;
      Log.info(
        'Resuming DM history drain for ${pubkeyForLogs(pubkey)} after the '
        'bounded retry delay',
        category: LogCategory.system,
      );
      unawaited(_backfillHistoryIfNeeded(allowRefusalConfirmation: true));
    });
  }

  void _listenForDrainRelayReconnect(String pubkey, int generation) {
    final lastConnected = <String>{
      for (final entry in _nostrClient.relayStatuses.entries)
        if (entry.value.isConnected) entry.key,
    };
    Log.info(
      'DM history drain for ${pubkeyForLogs(pubkey)} will resume when a relay '
      'connects (connected now: ${lastConnected.length}/'
      '${_nostrClient.configuredRelayCount})',
      category: LogCategory.system,
    );
    _drainRelayReadySubscription = _nostrClient.relayStatusStream.listen((
      statuses,
    ) {
      final nowConnected = <String>{
        for (final entry in statuses.entries)
          if (entry.value.isConnected) entry.key,
      };
      final newlyConnected = nowConnected.any(
        (url) => !lastConnected.contains(url),
      );
      lastConnected
        ..clear()
        ..addAll(nowConnected);
      if (!newlyConnected) return;
      unawaited(_drainRelayReadySubscription?.cancel());
      _drainRelayReadySubscription = null;
      if (_ingestSessionEnded(pubkey, generation)) return;
      if (_armedRecoveryRefusals.isNotEmpty) {
        _confirmationWindowRelayEdgeUsed = true;
      } else {
        _drainRetryTimer?.cancel();
        _drainRetryTimer = null;
      }
      Log.info(
        'Resuming DM history drain for ${pubkeyForLogs(pubkey)} after a relay '
        'connected',
        category: LogCategory.system,
      );
      unawaited(backfillHistoryIfNeeded());
    });
  }

  /// Stops listening for incoming DMs and tears this repository down.
  ///
  /// This is the production disposal path — `dmRepositoryProvider` wires it to
  /// `ref.onDispose`, and the account cleanup awaits it before wiping the DM
  /// tables — so it stops the background ingest loops too, not just the
  /// subscription. See #7318.
  Future<void> stopListening() async {
    // _disposed is what stops the history drain and the decrypt-retry pass:
    // their guards read it, and nothing else those guards check flips here
    // (_userPubkey is cleared only by _resetState, which the provider never
    // reaches). It also suppresses the onDone reconnect. A later
    // startListening() on this instance still re-opens cleanly — it clears the
    // flag as its first statement, precisely so a stop can be followed by a
    // restart, and nothing user-facing reads it.
    _disposed = true;
    final postAuthMaintenance = _postAuthMaintenance;
    // Bump the session token too: an intentional stop must invalidate any
    // startListening()/ensureDmRelayListPublished() resolve already in flight,
    // so its post-await continuation bails instead of re-opening the
    // subscription (or completing a publish) after the stop. See #4974.
    _resetGeneration++;
    _clearPendingLiveGiftWraps();
    _endSessionReads();
    // Keep the persisted cursor and pending in-memory cursors for a restart.
    _resetReadMarkerFlush();
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _liveCatchUp?.cancelHoldLimit();
    _liveCatchUp = null;
    _earlyDeletions.clear();
    _cancelNip04CopyRetries();
    _cancelRecipientAlertTimers();
    // The stopped session's deliveries bail on the generation bump, as after
    // an account switch, and a restarted session must not queue behind them.
    _backgroundDeliveryTail = Future<void>.value();
    _resetTicketHandoffs(forgetResumed: false);
    _resetRecoveryRefusalConfirmationState();
    await _drainRelayReadySubscription?.cancel();
    _drainRelayReadySubscription = null;
    // Drop the loop handles so a later startListening() starts a fresh pass
    // rather than re-awaiting a stale future, and reclaim the drain-scoped
    // decrypt isolate holding this user's key now rather than whenever the
    // bailing drain unwinds. The drain's own `finally` is idempotent if it
    // also runs. Mirrors _resetState. See #7318.
    final historyDrain = _historyDrain;
    final pendingDecryptRetry = _pendingDecryptRetry;
    _historyDrain = null;
    _pendingDecryptRetry = null;
    _drainDecryptIsolate?.close();
    _drainDecryptIsolate = null;
    // Close the shared verify isolate: in production this is the disposal
    // path — dmRepositoryProvider rebuilds construct a fresh repository and
    // dispose the old one via stopListening, never via _resetState — so
    // without this close every provider rebuild would orphan a live worker
    // (PR #5957 review). Re-spawns lazily on the next wrap; a spawn in
    // flight is invalidated by the generation bump above.
    _verifyIsolate?.close();
    _verifyIsolate = null;
    _verifyIsolateSpawnFailed = false;
    unawaited(_dismissalSubscription?.cancel());
    _dismissalSubscription = null;
    final dms = _giftWrapSubscription;
    final deletions = _deletionsSubscription;
    _giftWrapSubscription = null;
    _deletionsSubscription = null;
    await dms?.cancel();
    await deletions?.cancel();
    try {
      await _nostrClient.unsubscribe(_subscriptionId);
      await _nostrClient.unsubscribe(
        dmDeletionsSubscriptionId(_subscriptionId),
      );
    } on Object {
      // Ignore if subscription doesn't exist
    }

    // stopListening() is awaited immediately before account cleanup wipes the
    // DM tables. Session guards stop future iterations, but the current event
    // persist can already be past its final guard, and the drain can still
    // have cursor/read-state writes after it. Preserve the handles captured
    // above and wait for every writer to observe the teardown before declaring
    // the repository quiescent. See #7318.
    await _readStateWriter.drain();
    await postAuthMaintenance;
    await historyDrain;
    await pendingDecryptRetry;
    while (_eventLock != null) {
      await _eventLock;
    }
  }

  // -------------------------------------------------------------------------
  // Receive pipeline
  // -------------------------------------------------------------------------

  /// Hands an event from the live subscription to [_handleIncomingEvent].
  ///
  /// Whether its wire stamp is held back is decided here, on arrival, and not
  /// when its turn to be handled comes: by then the pool may already have
  /// reported the batch's end. An event that arrives while held-back events
  /// are still being handled is held back too, live or not. The processing
  /// locks do not keep arrival order, and a kind 4 does not wait behind gift
  /// wraps at all, so an event saved on its own could otherwise move the
  /// window past stored events that are not handled yet.
  Future<void> _handleLiveEvent(_LiveCatchUp catchUp, Event event) {
    final hold = catchUp.holdsStamps;
    catchUp.arrived();
    if (!hold) {
      return event.kind == EventKind.giftWrap
          ? _enqueueLiveGiftWrap(event)
          : _handleIncomingEvent(event);
    }
    return _handleHeld(catchUp, event);
  }

  /// Handles [event] with its wire stamp held on [catchUp], and saves the
  /// held stamps if this was the last held-back event still being handled.
  Future<void> _handleHeld(_LiveCatchUp catchUp, Event event) {
    catchUp.beginHandling();
    final future = event.kind == EventKind.giftWrap
        ? _enqueueLiveGiftWrap(event, deferWireTo: catchUp)
        : _handleIncomingEvent(event, deferWireTo: catchUp);
    return future.whenComplete(() {
      catchUp.endHandling();
      _maybeCommitCatchUp(catchUp);
    });
  }

  void _clearPendingLiveGiftWraps() {
    _liveGiftWrapFlushScheduled = false;
    if (_pendingLiveGiftWraps.isEmpty) return;
    final dropped = List.of(_pendingLiveGiftWraps);
    _pendingLiveGiftWraps.clear();
    for (final item in dropped) {
      if (!item.done.isCompleted) item.done.complete();
    }
  }

  Future<void> _enqueueLiveGiftWrap(
    Event event, {
    _LiveCatchUp? deferWireTo,
  }) {
    final done = Completer<void>();
    _pendingLiveGiftWraps.add((
      event: event,
      deferWireTo: deferWireTo,
      done: done,
    ));
    if (!_liveGiftWrapFlushScheduled) {
      _liveGiftWrapFlushScheduled = true;
      scheduleMicrotask(_flushPendingLiveGiftWraps);
    }
    return done.future;
  }

  void _flushPendingLiveGiftWraps() {
    _liveGiftWrapFlushScheduled = false;
    if (_pendingLiveGiftWraps.isEmpty) return;
    final gen = _resetGeneration;
    final ownerPubkey = _userPubkey;
    unawaited(
      _withGiftWrapProcessingLock(() async {
        while (_pendingLiveGiftWraps.isNotEmpty) {
          if (_disposed ||
              _resetGeneration != gen ||
              _userPubkey != ownerPubkey ||
              ownerPubkey.isEmpty) {
            // Reset and stop already cleared the outgoing session. Anything
            // queued now belongs to a newer listener waiting for this lock.
            return;
          }
          final count = _pendingLiveGiftWraps.length < _liveGiftWrapBatchMax
              ? _pendingLiveGiftWraps.length
              : _liveGiftWrapBatchMax;
          final batch = _pendingLiveGiftWraps.sublist(0, count);
          _pendingLiveGiftWraps.removeRange(0, count);
          try {
            if (batch.length == 1) {
              final item = batch.single;
              await _handleGiftWrapEvent(
                item.event,
                deferWireTo: item.deferWireTo,
              );
            } else {
              await _handleLiveGiftWrapBatch(
                batch,
                gen: gen,
                ownerPubkey: ownerPubkey,
              );
            }
          } finally {
            for (final item in batch) {
              if (!item.done.isCompleted) item.done.complete();
            }
          }
        }
      }),
    );
  }

  Future<void> _handleLiveGiftWrapBatch(
    List<({Event event, _LiveCatchUp? deferWireTo, Completer<void> done})>
    batch, {
    required int gen,
    required String ownerPubkey,
  }) async {
    final ids = {for (final item in batch) item.event.id};
    Set<String> alreadyProcessed;
    try {
      alreadyProcessed = await _alreadyProcessedBatch(
        ids,
        ownerPubkey: ownerPubkey,
      );
    } on Object catch (error, stackTrace) {
      // This lookup is an optimization. The single-event path checks both
      // stores itself and keeps its existing per-message retry handling.
      Log.warning(
        'Live DM batch lookup failed, checking each gift wrap separately',
        category: LogCategory.system,
        error: error,
        stackTrace: stackTrace,
      );
      alreadyProcessed = const <String>{};
    }
    if (_disposed || _resetGeneration != gen || _userPubkey != ownerPubkey) {
      return;
    }

    var skipped = 0;
    for (var i = 0; i < batch.length; i++) {
      if (_disposed || _resetGeneration != gen || _userPubkey != ownerPubkey) {
        return;
      }
      final item = batch[i];
      if (alreadyProcessed.contains(item.event.id)) {
        skipped++;
        await _recordWireSeen(
          ownerPubkey,
          item.event.createdAt,
          deferTo: item.deferWireTo,
        );
        continue;
      }
      await _handleGiftWrapEvent(
        item.event,
        deferWireTo: item.deferWireTo,
      );
      await _maybeYieldDuringDrain(i);
    }
    if (skipped > 0 && _historyDrain == null) {
      Log.debug(
        'Skipping $skipped already-processed gift wrap(s) in live batch',
        category: LogCategory.system,
      );
    }
  }

  /// Drops [catchUp]'s held stamps with its subscription, which ended before
  /// its batch did. The next subscription asks for the same window again.
  void _dropLiveCatchUp(_LiveCatchUp catchUp) {
    catchUp.cancelHoldLimit();
    if (identical(_liveCatchUp, catchUp)) _liveCatchUp = null;
  }

  /// Cancels both live REQs, the DMs and the deletions. They end together,
  /// so a re-subscribe never runs beside a REQ left over from the previous
  /// pair.
  void _endLiveSubscriptions() {
    unawaited(_giftWrapSubscription?.cancel());
    unawaited(_deletionsSubscription?.cancel());
    _giftWrapSubscription = null;
    _deletionsSubscription = null;
  }

  /// Saves the stamps [catchUp] holds once the stored batch has fully
  /// arrived and every held-back event has been handled, after recording any
  /// relay that may have withheld part of the window at its result cap.
  ///
  /// A relay sends a stored batch newest first, so saving each stamp as it is
  /// handled would move the next launch's `since:` past the rest of the batch
  /// before it is handled; if the app stops in between, those events are
  /// never asked for again (#10191). A relay that stopped at its result cap
  /// never sends the rest at all, so the part it withheld is recorded as
  /// catch-up debt before the window moves past it (#10192).
  void _maybeCommitCatchUp(_LiveCatchUp catchUp) {
    if (!identical(_liveCatchUp, catchUp)) {
      catchUp.cancelHoldLimit();
      return;
    }
    if (!catchUp.holdsBatch) catchUp.cancelHoldLimit();
    if (!catchUp.readyToSave && !catchUp.hasCappedRelays) return;
    unawaited(
      _withGiftWrapProcessingLock(
        () => _withEventLock(() async {
          if (_disposed ||
              _resetGeneration != catchUp.generation ||
              _userPubkey != catchUp.owner) {
            return;
          }
          // A record that fails leaves the relays held, and with them every
          // stamp, so no later save moves the window past what they withheld.
          final capped = catchUp.cappedRelaysToRecord();
          final recorded = await _recordCatchUpDebt(catchUp, capped);
          catchUp.settleCappedRelays(capped);
          if (recorded) _readCatchUpDebt(catchUp);
          // A reconnect may have reopened the batch or reported more capped
          // debt while this waited. Keep the stamps until that debt is saved
          // by the next commit attempt too.
          if (catchUp.hasCappedRelays ||
              !catchUp.readyToSave ||
              _disposed ||
              _resetGeneration != catchUp.generation ||
              _userPubkey != catchUp.owner) {
            return;
          }
          final (:wire, :oldestRumor, :newestRumor) = catchUp.takeHeld();
          if (newestRumor != null) {
            await _syncState?.recordSeen(catchUp.owner, createdAt: newestRumor);
          }
          if (oldestRumor != null && oldestRumor != newestRumor) {
            await _syncState?.recordSeen(catchUp.owner, createdAt: oldestRumor);
          }
          if (wire != null) {
            await _syncState?.recordWireSeen(catchUp.owner, createdAt: wire);
          }
        }),
      ).catchError((Object error, StackTrace stackTrace) {
        // A failure keeps every stamp held for the rest of the session, so a
        // broken invariant is reported rather than only logged; a store that
        // refuses the debt is expected, and the next save tries it again.
        Log.error(
          'Failed to save the DM catch-up boundary: $error',
          category: LogCategory.system,
          error: error,
          stackTrace: stackTrace,
        );
        if (error is StateError || error is TypeError || error is RangeError) {
          _errorReporter?.call(
            error,
            stackTrace,
            site: DmRepositoryReportableSites.catchUpDebtUnexpectedFailure,
          );
        }
      }),
    );
  }

  /// Whether a URL is a relay [catchUp]'s subscription reads: one of the
  /// pool's configured relays or the account's own inbox relays it was sent
  /// to. The debt walk sends the account's DM filter, which a relay the
  /// subscription was never sent to must not get.
  bool Function(String url) _relaysReadBy(_LiveCatchUp catchUp) {
    final relays = _relayUrlsReadBy(catchUp);
    return (url) => relays.contains(normalizeRelayUrl(url) ?? url);
  }

  /// The normalized URLs of the relays [catchUp]'s subscription reads; see
  /// [_relaysReadBy].
  Set<String> _relayUrlsReadBy(_LiveCatchUp catchUp) => {
    for (final url in _nostrClient.configuredRelays)
      normalizeRelayUrl(url) ?? url,
    ...catchUp.inboxRelays,
  };

  /// Durably records, for each of [capped], the part of the window it may
  /// have withheld at its result cap: from the `since:` [catchUp]'s
  /// subscription asked from up to the oldest stamp it sent, or the whole
  /// window for a relay that refused the deletions REQ. Returns whether
  /// anything was recorded.
  ///
  /// Every REQ of the subscription, a reconnect's replay included, asks from
  /// that `since:`. A relay that sent its first batch only after a save moved
  /// the window, because it connected late or was still sending at the hold
  /// limit, may have withheld any of it.
  ///
  /// The cost falls on a relay that caps again on a reconnect's replay after
  /// it already sent a batch: its whole range is recorded and read again,
  /// most of it already handled, at most [DmHistoryDrainConfig.maxPages]
  /// pages per walk, each wrap skipped by the dedup check before decrypting.
  Future<bool> _recordCatchUpDebt(
    _LiveCatchUp catchUp,
    Map<String, int?> capped,
  ) async {
    final syncState = _syncState;
    final floor = catchUp.since;
    if (capped.isEmpty || syncState == null || floor == null) return false;
    final reads = _relaysReadBy(catchUp);
    final debts = [
      for (final MapEntry(key: url, value: oldest) in capped.entries)
        if (reads(url) && (oldest == null || oldest >= floor))
          DmCatchUpDebt(
            relay: normalizeRelayUrl(url) ?? url,
            floor: floor,
            until: oldest,
          ),
    ];
    if (debts.isEmpty) return false;
    await syncState.addCatchUpDebt(catchUp.owner, debts);
    return true;
  }

  /// Starts reading the catch-up debt recorded for [catchUp]'s account,
  /// unless a walk is already running or there is none.
  void _readCatchUpDebt(_LiveCatchUp catchUp) {
    final syncState = _syncState;
    if (_readingCatchUpDebt ||
        syncState == null ||
        !identical(_liveCatchUp, catchUp) ||
        syncState.catchUpDebt(catchUp.owner).isEmpty) {
      return;
    }
    _readingCatchUpDebt = true;
    unawaited(
      _sessionReads
          .run(() => _walkCatchUpDebt(catchUp, syncState))
          .catchError((Object error, StackTrace stackTrace) {
            // Relay and storage failures are expected and leave the debt for
            // the next walk; a broken invariant is reported.
            Log.error(
              'Failed to read the DM catch-up debt: $error',
              category: LogCategory.system,
              error: error,
              stackTrace: stackTrace,
            );
            if (error is StateError ||
                error is TypeError ||
                error is RangeError) {
              _errorReporter?.call(
                error,
                stackTrace,
                site: DmRepositoryReportableSites.catchUpDebtUnexpectedFailure,
              );
            }
          })
          .whenComplete(() {
            _readingCatchUpDebt = false;
            // A session that started while this walk was reading found it
            // busy, so its debt is read from here.
            final live = _liveCatchUp;
            if (live != null && !identical(live, catchUp)) {
              _readCatchUpDebt(live);
            }
          }),
    );
  }

  /// Reads the catch-up debt, relay by relay: each newest first from where
  /// its last walk stopped down to its floor, a page at a time, saving the
  /// position after every page so a later walk resumes there.
  ///
  /// A relay's debt is forgotten once a page comes back empty and not capped,
  /// or reaches below its floor. A relay this session does not read, or
  /// stops reading mid-walk, keeps its debt for a later one: its inbox lookup
  /// may have failed, or relay discovery may not have added it yet. The walk
  /// stops on a page the relay does not settle, when its subscription ends,
  /// and after [DmHistoryDrainConfig.maxPages] pages; the next end of stored
  /// events, the next subscription or the next launch resumes it.
  ///
  /// A filter cannot page within one second, so a capped page whose events
  /// all share its top may have left more of that second unsent. The walk
  /// reads on below it, but keeps its saved position at the highest such
  /// second, and at the floor keeps those seconds as the relay's debt rather
  /// than forgetting it. A settled read that is empty but may be capped, from
  /// a NIP-67 `more` or frames the pool dropped, proves nothing read, even
  /// beside a read that sent events, and leaves the debt for a later walk.
  ///
  /// Each write names the debt it read. A catch-up can record more of a
  /// relay's debt between two pages, and a write from the old range would
  /// lose it, so the write is refused and the walk reads the debt again,
  /// from its new top.
  Future<void> _walkCatchUpDebt(
    _LiveCatchUp catchUp,
    DmSyncState syncState,
  ) async {
    final owner = catchUp.owner;
    // Relays this walk read as far as it can, which a later pass skips.
    final leftForLater = <String>{};
    var pages = 0;
    walk:
    while (true) {
      final reads = _relaysReadBy(catchUp);
      final debts = [
        for (final debt in syncState.catchUpDebt(owner))
          if (reads(debt.relay) && !leftForLater.contains(debt.relay)) debt,
      ];
      if (debts.isEmpty) return;
      for (final recorded in debts) {
        var debt = recorded;
        var until = debt.until;
        if (until == null) {
          // Bound the top before reading, so a record that leaves it
          // unbounded again is told apart from this one.
          until = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final bounded = DmCatchUpDebt(
            relay: debt.relay,
            floor: debt.floor,
            until: until,
          );
          if (!await syncState.replaceCatchUpDebt(owner, debt, bounded)) {
            continue walk;
          }
          debt = bounded;
        }
        int? unresolvedTop;
        int? unresolvedBottom;
        while (true) {
          if (pages >= DmHistoryDrainConfig.maxPages) return;
          if (_ingestSessionEnded(owner, catchUp.generation)) return;
          // A relay the user removes while it is read is not asked again.
          if (!_relaysReadBy(catchUp)(debt.relay)) break;
          pages++;
          final page = await _fetchHistoryPage(
            until: until!,
            since: debt.floor,
            limit: DmHistoryDrainConfig.pageSize,
            subscriptionId: dmCatchUpDebtSubscriptionId(owner, pages),
            pubkey: owner,
            generation: catchUp.generation,
            onlyRelay: debt.relay,
            holdFor: catchUp,
            withDeletions: true,
          );
          if (page == null) return;
          if (!page.authoritative) {
            Log.warning(
              'DM catch-up debt walk for ${pubkeyForLogs(owner)} stopped at '
              '$until: ${debt.relay} did not settle the page; resuming at the '
              'next end of stored events.',
              category: LogCategory.system,
            );
            return;
          }
          final oldest = page.resumeAt;
          if (oldest == null && page.possiblyCapped) {
            Log.warning(
              'DM catch-up debt walk for ${pubkeyForLogs(owner)} kept '
              '${debt.relay} at $until: it settled a read that may have more '
              'and sent nothing.',
              category: LogCategory.system,
            );
            leftForLater.add(debt.relay);
            break;
          }
          int? next;
          if (oldest != null && oldest < until) {
            // `until` is inclusive, so the oldest second is read again: the
            // page may not have held all of it.
            next = oldest;
          } else if (oldest != null) {
            if (page.possiblyCapped) {
              unresolvedTop ??= until;
              unresolvedBottom = until;
            }
            next = until - 1;
          }
          if (next == null || next < debt.floor) {
            if (unresolvedTop == null) {
              // Kept if a catch-up recorded more of it meanwhile, which the
              // next pass reads.
              await syncState.clearCatchUpDebt(owner, debt);
              break;
            }
            final unresolved = DmCatchUpDebt(
              relay: debt.relay,
              floor: unresolvedBottom!,
              until: unresolvedTop,
            );
            // Refused if a catch-up recorded more of it meanwhile, which a
            // later walk reads.
            await syncState.replaceCatchUpDebt(owner, debt, unresolved);
            leftForLater.add(debt.relay);
            break;
          }
          until = next;
          // Past an unresolved second the saved position stays at it, so a
          // walk that stops early reads that second again.
          if (unresolvedTop != null) continue;
          final moved = DmCatchUpDebt(
            relay: debt.relay,
            floor: debt.floor,
            until: next,
          );
          if (!await syncState.replaceCatchUpDebt(owner, debt, moved)) {
            continue walk;
          }
          debt = moved;
        }
      }
    }
  }

  /// Records [createdAt] as a processed rumor timestamp for [owner], or holds
  /// it on [deferTo] when it came from a stored batch still being received.
  ///
  /// The live subscription falls back to this boundary when no wire stamp
  /// has been saved yet, so it is held with the wire stamp.
  Future<void> _recordSeen(
    String owner,
    int createdAt, {
    _LiveCatchUp? deferTo,
  }) async {
    if (deferTo != null && deferTo.owner == owner) {
      deferTo.holdRumor(createdAt);
      return;
    }
    await _syncState?.recordSeen(owner, createdAt: createdAt);
  }

  /// Records [createdAt] as a processed wire stamp for [owner], or holds it
  /// on [deferTo] when it came from a stored batch still being received.
  Future<void> _recordWireSeen(
    String owner,
    int createdAt, {
    _LiveCatchUp? deferTo,
  }) async {
    if (deferTo != null && deferTo.owner == owner) {
      deferTo.holdWire(createdAt);
      return;
    }
    await _syncState?.recordWireSeen(owner, createdAt: createdAt);
  }

  /// Routes an incoming event to the correct handler based on kind.
  ///
  /// Serialized via [_eventLock] so that subscription events never race
  /// into the dedup/insert path concurrently. With [holdEarlyDeletions]
  /// false, a deletion naming a message not stored yet is not held.
  Future<void> _handleIncomingEvent(
    Event event, {
    _LiveCatchUp? deferWireTo,
    bool holdEarlyDeletions = true,
  }) async {
    if (event.kind == EventKind.giftWrap) {
      final gen = _resetGeneration;
      final ownerPubkey = _userPubkey;
      await _withGiftWrapProcessingLock(() async {
        if (_disposed ||
            _resetGeneration != gen ||
            _userPubkey != ownerPubkey) {
          return;
        }
        await _handleGiftWrapEvent(event, deferWireTo: deferWireTo);
      });
      return;
    }
    await _withEventLock(() async {
      if (event.kind == EventKind.eventDeletion) {
        await _handleDeletionEvent(event, holdIfAbsent: holdEarlyDeletions);
      } else if (event.kind == EventKind.directMessage) {
        await _handleNip04Event(event, deferWireTo: deferWireTo);
      }
    });
  }

  Future<void> _withGiftWrapProcessingLock(Future<void> Function() body) async {
    while (_giftWrapProcessingLock != null) {
      await _giftWrapProcessingLock;
    }
    final completer = Completer<void>();
    _giftWrapProcessingLock = completer.future;
    try {
      await body();
    } finally {
      _giftWrapProcessingLock = null;
      completer.complete();
    }
  }

  /// Runs [body] under the [_eventLock] so dedup/insert work is serialized,
  /// whether it comes from the live subscription ([_handleIncomingEvent]) or
  /// the batched history-drain persist path ([_fetchHistoryPage]). The lock
  /// guards only persistence; batched decryption runs off-lock. See #5391.
  Future<void> _withEventLock(Future<void> Function() body) async {
    // Wait for any in-flight event processing to complete.
    while (_eventLock != null) {
      await _eventLock;
    }
    final completer = Completer<void>();
    final lock = completer.future;
    _eventLock = lock;
    try {
      await body();
    } finally {
      // [_resetState] drops the lock, and the next session may hold its own
      // by the time a previous session's handler ends. Clearing that one
      // would let two of its handlers run at once.
      if (identical(_eventLock, lock)) _eventLock = null;
      completer.complete();
    }
  }

  /// Handles an incoming NIP-09 kind 5 deletion event.
  ///
  /// For each `e` tag, validates that the event author matches the original
  /// message sender (NIP-09 requirement) before soft-deleting. With
  /// [holdIfAbsent], a target not stored yet is held until it is; see
  /// [_applyEarlyDeletions].
  Future<void> _handleDeletionEvent(
    Event deletionEvent, {
    required bool holdIfAbsent,
  }) async {
    final owner = _userPubkey;
    final generation = _resetGeneration;
    try {
      for (final tag in deletionEvent.tags) {
        if (tag.length < 2 || tag[0] != 'e') continue;
        final target = tag[1];
        final outcome = await _applyMessageDeletion(
          rumorId: target,
          deletion: deletionEvent,
        );
        // The message it names can still arrive, from another relay or out
        // of order on this one. Only an event id can name a stored message.
        if (holdIfAbsent &&
            outcome == null &&
            !_ingestSessionEnded(owner, generation) &&
            _eventIdPattern.hasMatch(target)) {
          _earlyDeletions.hold(target, deletionEvent);
        }
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to process kind 5 event: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Applies a wrapped NIP-09 kind-5 rumor to whichever store holds each
  /// target it names — the reaction rows, the message rows, or both.
  ///
  /// Routing resolves each `e` target against local state rather than
  /// believing the rumor's `k` tag. `k` is only a hint for which store to try
  /// first. Three reasons, and each one has bitten:
  ///
  ///  * NIP-09 makes `k` a SHOULD (`09.md:9`), so a conforming foreign client
  ///    may omit it entirely (#7329).
  ///  * Our own sender hardcoded `['k','14']` even when deleting a kind-15
  ///    file message, and deletions sent or queued then still carry it.
  ///  * Before this, *every* wrapped kind-5 went to the reactions handler,
  ///    which answered `processed` for anything not tagged `['k','7']`. That
  ///    recorded the wrap terminally and lost message deletions for good
  ///    (#7809).
  ///
  /// The outcome across targets is a conjunction that only ever downgrades:
  /// [DmWrapOutcome.processed] requires *every* target to have reached a
  /// terminal state. NIP-09 permits several `e` tags, and a rumor naming one
  /// known and one unsynced target must not be recorded — doing so would lose
  /// the unsynced one permanently, which is the very bug this fixes.
  Future<DmWrapOutcome> _routeWrappedDeletion({
    required Event rumor,
    required String giftWrapId,
  }) async {
    final reactions = _reactionsRepository;
    final tryReactionsFirst = _hasKindHint(rumor.tags, EventKind.reaction);

    var outcome = DmWrapOutcome.processed;
    final unresolved = <String>[];
    for (final tag in rumor.tags) {
      if (tag.length < 2 || tag[0] != 'e') continue;
      final rumorId = tag[1];

      Future<DmWrapOutcome?> asReaction() async => reactions?.applyDeletion(
        rumorId: rumorId,
        deleterPubkey: rumor.pubkey,
        giftWrapId: giftWrapId,
      );
      Future<DmWrapOutcome?> asMessage() async =>
          _applyMessageDeletion(rumorId: rumorId, deletion: rumor);

      var resolved = tryReactionsFirst
          ? await asReaction() ?? await asMessage()
          : await asMessage() ?? await asReaction();

      // Removal deleted this target for good: settle by its id, never by a
      // timestamp or the rumor's tags (#8179).
      if (resolved == null &&
          await _wasRemovedWithConversation(rumorId, _ownerPubkey)) {
        resolved = DmWrapOutcome.processed;
      }

      // Neither store holds the target — it may still arrive, since NIP-59
      // randomizes gift-wrap `created_at` and a deletion can drain ahead of
      // the event it names. A null `_reactionsRepository` (legacy fixtures)
      // lands here too: that is "cannot resolve", not "nothing to do", and
      // cementing it would skip the wrap on every later delivery.
      if ((resolved ?? DmWrapOutcome.deferred) == DmWrapOutcome.deferred) {
        unresolved.add(rumorId);
        outcome = DmWrapOutcome.deferred;
      }
    }
    if (unresolved.isNotEmpty) _logDeferredDeletion(giftWrapId, unresolved);
    return outcome;
  }

  /// Wrap ids already logged by [_logDeferredDeletion] this session.
  final Set<String> _loggedDeferredDeletions = <String>{};

  /// Kind-5 deletions that named a message this session had not stored yet,
  /// applied by [_applyEarlyDeletions] once it is. Cleared with the session.
  final DmEarlyDeletions _earlyDeletions = DmEarlyDeletions(
    capacity: maxHeldEarlyDeletions,
  );

  static final _eventIdPattern = RegExp(r'^[0-9a-f]{64}$');

  /// Logs why [giftWrapId] stays deferred, once per wrap and for at most
  /// [maxLoggedDeferredDeletions] wraps a session, because a deferred wrap is
  /// routed again on every launch. The target is sender text: only a
  /// well-formed event id is printed.
  void _logDeferredDeletion(String giftWrapId, List<String> targets) {
    if (_loggedDeferredDeletions.length >= maxLoggedDeferredDeletions) return;
    if (!_loggedDeferredDeletions.add(giftWrapId)) return;
    final first = targets.first;
    final shown = _eventIdPattern.hasMatch(first) ? first : '<not an event id>';
    final more = targets.length > 1 ? ' (+${targets.length - 1} more)' : '';
    Log.debug(
      'Deferred wrapped deletion $giftWrapId: target $shown$more is not '
      'resolved yet',
      category: LogCategory.system,
    );
  }

  /// Whether [rumorId] is a message or reaction that [removeConversation] or
  /// [removeConversations] deleted for [ownerPubkey].
  ///
  /// Takes the owner rather than reading the live one: the ingest paths pass
  /// the owner they started under.
  Future<bool> _wasRemovedWithConversation(
    String rumorId,
    String? ownerPubkey,
  ) async {
    if (ownerPubkey == null) return false;
    return await _removedMessageIdsDao?.contains(
          rumorId: rumorId,
          ownerPubkey: ownerPubkey,
        ) ??
        false;
  }

  /// Whether another member's message stamped [createdAt] stays out of a
  /// group the user left ([tombstone]).
  ///
  /// It is let back in only once the user has written in the group again,
  /// and what members sent while the user was out stays out (#10150).
  static bool _keptOutOfLeftGroup(
    RemovedConversation? tombstone,
    int createdAt,
  ) {
    if (tombstone == null) return false;
    final rejoinedAt = tombstone.rejoinedAt;
    return rejoinedAt == null || createdAt < rejoinedAt;
  }

  /// Whether [tags] carries a `['k', <kind>]` hint naming [kind].
  static bool _hasKindHint(List<List<String>> tags, int kind) {
    final wanted = kind.toString();
    for (final tag in tags) {
      if (tag.length >= 2 && tag[0] == 'k' && tag[1] == wanted) return true;
    }
    return false;
  }

  /// Applies [deletion] to [rumorId], the
  /// single place the NIP-09 author rule is enforced for messages.
  ///
  /// Returns `null` when this account holds no message with that id, so the
  /// wrapped classifier can try the reaction store instead — the apply
  /// doubles as the probe, keeping routing to one DAO read when the `k` hint
  /// is right.
  ///
  /// Every other outcome is [DmWrapOutcome.processed] — applied, already
  /// deleted, or refused for author mismatch. A mismatch will never become
  /// valid, so re-decrypting it forever buys nothing.
  ///
  /// The deletion author's pubkey must be authenticated. For a wrapped
  /// deletion that is `rumor.pubkey`, which `getRumorEvent` rebuilds from the
  /// signed seal — never the gift wrap's own pubkey, which is an ephemeral
  /// NIP-59 key carrying no identity.
  Future<DmWrapOutcome?> _applyMessageDeletion({
    required String rumorId,
    required Event deletion,
  }) async {
    final row = await _directMessagesDao.getMessageById(
      rumorId,
      ownerPubkey: _ownerPubkey,
    );
    if (row == null) return null;

    // NIP-09: only the original author may delete.
    if (row.senderPubkey != deletion.pubkey) {
      Log.debug(
        'Ignoring kind 5 for $rumorId: author mismatch '
        '(event=${pubkeyForLogs(deletion.pubkey)}, '
        'sender=${pubkeyForLogs(row.senderPubkey)})',
        category: LogCategory.system,
      );
      return DmWrapOutcome.processed;
    }

    // A self-wrap proves that another device requested the retraction, not
    // that every recipient accepted it. Start a local pending lifecycle only
    // when this row has no deletion lifecycle of its own. An echo carries a
    // distinct kind-5 from the local attempt, so overwriting an existing
    // pending/blocked rumor would defeat replay identity; reopening `sent`
    // would resurrect a confirmed-deleted bubble and re-publish it.
    if (deletion.pubkey == _ownerPubkey) {
      if (row.deletionPublishStatus != null) {
        return DmWrapOutcome.processed;
      }
      await _directMessagesDao.markMessageDeletionPending(
        rumorId,
        deletionRumorJson: jsonEncode(deletion.toJson()),
        ownerPubkey: _ownerPubkey,
      );
      await _refreshConversationPreview(row.conversationId);
      return DmWrapOutcome.processed;
    }

    if (row.isDeleted) return DmWrapOutcome.processed; // Already processed.

    await _directMessagesDao.markMessageDeleted(
      rumorId,
      ownerPubkey: _ownerPubkey,
    );
    await _refreshConversationPreview(row.conversationId);

    Log.debug(
      'Applied kind 5 deletion for message $rumorId',
      category: LogCategory.system,
    );
    return DmWrapOutcome.processed;
  }

  /// Applies the kind-5 deletions held for [messageId], now that it is stored
  /// for [ownerPubkey]. Each one goes through [_applyMessageDeletion], so it
  /// takes effect only if its author sent the message.
  ///
  /// When the account changed while the message was stored, what is held now
  /// belongs to the next account, so it stays held.
  Future<void> _applyEarlyDeletions(
    String messageId, {
    required String ownerPubkey,
  }) async {
    if (_ownerPubkey != ownerPubkey) return;
    for (final deletion in _earlyDeletions.take(messageId)) {
      Log.debug(
        'Applying kind 5 deletion ${deletion.id}, which arrived before message '
        '$messageId',
        category: LogCategory.system,
      );
      try {
        await _applyMessageDeletion(rumorId: messageId, deletion: deletion);
      } on Object catch (e, stackTrace) {
        Log.error(
          'Failed to apply kind 5 deletion ${deletion.id} to message '
          '$messageId: $e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
      }
    }
  }

  /// Pre-decrypt dedup: has this gift wrap (or NIP-04 event) already been
  /// processed, by either path? Text/file messages (kind 14/15) leave a
  /// `directMessages` row; the outcomes that write no message row (reactions,
  /// deletions, unsupported kinds, cross-protocol dups, degenerate
  /// participants, messages suppressed by a removed-conversation tombstone)
  /// leave a `processed_gift_wraps` ledger row instead. Checking both means a
  /// re-delivered wrap of any kind is skipped before paying a decrypt. #5452.
  ///
  /// Scoped to [ownerPubkey]: did THIS account handle it? A wrap id is unique
  /// to one account only for an inbound kind 1059. An outgoing row stores the
  /// *recipient's* wrap id, and a kind 4 has no envelope — one signed event,
  /// one author, one `p` recipient — so its id is shared by both ends. With
  /// both accounts on one device, a global probe made the account that never
  /// stored the message skip it before decrypting it (#6645).
  Future<bool> _alreadyProcessed(
    String giftWrapId, {
    required String ownerPubkey,
  }) async {
    if (await _directMessagesDao.hasGiftWrap(
      giftWrapId,
      ownerPubkey: ownerPubkey,
    )) {
      return true;
    }
    final ledger = _processedGiftWrapsDao;
    if (ledger == null) return false;
    return ledger.hasGiftWrapForOwner(
      giftWrapId: giftWrapId,
      ownerPubkey: ownerPubkey,
    );
  }

  /// Batched form of [_alreadyProcessed] for the history-drain dedup probe.
  /// Resolves which of [giftWrapIds] [ownerPubkey] already has persisted or in
  /// the dedup ledger with TWO `IN` queries instead of 2×N sequential
  /// single-id lookups, collapsing a full page's probe from ~200 bg-isolate
  /// round trips to 2. The in-transaction `hasGiftWrap` re-check in the
  /// persist path still guards TOCTOU races, so this is purely a fast-path
  /// filter. #5452.
  Future<Set<String>> _alreadyProcessedBatch(
    Set<String> giftWrapIds, {
    required String ownerPubkey,
  }) async {
    if (giftWrapIds.isEmpty) return const <String>{};
    final present = <String>{
      ...await _directMessagesDao.giftWrapIdsPresent(
        giftWrapIds,
        ownerPubkey: ownerPubkey,
      ),
    };
    final ledger = _processedGiftWrapsDao;
    if (ledger != null) {
      present.addAll(
        await ledger.giftWrapIdsPresent(giftWrapIds, ownerPubkey: ownerPubkey),
      );
    }
    return present;
  }

  /// Records a terminally-processed gift wrap (or suppressed NIP-04 event) in
  /// the dedup ledger so it is not re-decrypted on a later launch. No-op when
  /// the ledger DAO is absent (older test fixtures). Recorded AFTER the
  /// outcome write so a crash in between only ever costs a benign re-decrypt,
  /// never a lost reaction/deletion. #5452.
  Future<void> _recordProcessedWrap(
    String giftWrapId, {
    String? ownerPubkey,
  }) async {
    final owner = ownerPubkey ?? _ownerPubkey;
    if (owner == null) return;
    await _processedGiftWrapsDao?.record(
      giftWrapId: giftWrapId,
      ownerPubkey: owner,
    );
  }

  /// Single-event gift-wrap entry (live subscription + retry replay): dedup,
  /// decrypt, then persist. The persist body is shared with the batched
  /// history-drain path via [_persistDecryptedGiftWrap]. Callers must already
  /// hold the [_eventLock] (via [_handleIncomingEvent]).
  Future<void> _handleGiftWrapEvent(
    Event giftWrapEvent, {
    _LiveCatchUp? deferWireTo,
  }) async {
    final gen = _resetGeneration;
    final ownerPubkey = _userPubkey;
    if (ownerPubkey.isEmpty) return;
    final Event? rumorEvent;
    try {
      // Dedup: skip if already processed (message row or ledger). #5452.
      if (await _alreadyProcessed(
        giftWrapEvent.id,
        ownerPubkey: ownerPubkey,
      )) {
        // Still advance the wire boundary. A duplicate is by definition a
        // wrap we have processed, so its outer stamp belongs in the maximum
        // this boundary tracks, and without this an install that upgraded
        // into the #8209 fix keeps the old eroded window until its next
        // genuinely new message — every wrap already in the window returns
        // here first. Monotonic, so the drain replaying old pages cannot
        // drag it backwards.
        await _recordWireSeen(
          ownerPubkey,
          giftWrapEvent.createdAt,
          deferTo: deferWireTo,
        );
        // History drain pass 2 re-routes already-persisted wraps through this
        // handler (preDecrypted miss). Per-wrap debug would fill the 50k
        // capture ring and evict the persist lines that diagnose #7631.
        if (_historyDrain == null) {
          Log.debug(
            'Skipping already-processed gift wrap ${giftWrapEvent.id}',
            category: LogCategory.system,
          );
        }
        return;
      }

      // Decrypt: gift wrap → seal → rumor
      final signer = _signer;
      if (signer == null) return;
      final nostr = Nostr(signer, [], _dummyRelay);
      await nostr.refreshPublicKey();

      // A stop or account switch landed during the awaits above (a
      // multi-hundred-ms RPC for remote signers): bail before _decryptRumor,
      // whose _ensureVerifyIsolate would otherwise start a spawn that only
      // sees post-stop session values — installing a verify worker into the
      // torn-down repository that nothing ever closes (PR #5957 review).
      // The wrap re-arrives via the next session's subscription window /
      // history drain, so nothing is lost.
      if (_disposed || _resetGeneration != gen || _userPubkey != ownerPubkey) {
        return;
      }

      rumorEvent = await _decryptRumor(nostr, giftWrapEvent);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to process gift wrap event: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      // A THROWING decrypt must queue for retry exactly like a null return.
      // Only the null path reached the queue, so a remote-signer (Keycast RPC)
      // failure that raised — the very case #5202's queue exists for — dropped
      // the wrap permanently with no retry. Skip when the session moved on:
      // Queue only under the immutable owner that began this operation.
      if (_disposed || _resetGeneration != gen || _userPubkey != ownerPubkey) {
        return;
      }
      await _withEventLock(() async {
        if (_disposed ||
            _resetGeneration != gen ||
            _userPubkey != ownerPubkey) {
          return;
        }
        await _persistDecryptedGiftWrap(
          giftWrapEvent,
          null,
          ownerPubkey: ownerPubkey,
          deferWireTo: deferWireTo,
        );
      });
      return;
    }

    // A successful remote decrypt can outlive the account that started it.
    // Never enter persistence after teardown or under a replacement identity;
    // relay replay will deliver the wrap to the correct session later.
    if (_disposed || _resetGeneration != gen || _userPubkey != ownerPubkey) {
      return;
    }
    await _withEventLock(() async {
      if (_disposed || _resetGeneration != gen || _userPubkey != ownerPubkey) {
        return;
      }
      await _persistDecryptedGiftWrap(
        giftWrapEvent,
        rumorEvent,
        ownerPubkey: ownerPubkey,
        deferWireTo: deferWireTo,
      );
    });
  }

  /// Persists a single (already-decrypted) gift wrap. [rumorEvent] is the
  /// decrypted inner rumor, or `null` when decryption failed (the wrap is
  /// then queued for a later retry). Shared by the single-event path
  /// ([_handleGiftWrapEvent]) and the batched history-drain path. Callers must
  /// hold the [_eventLock]. See #5391.
  Future<void> _persistDecryptedGiftWrap(
    Event giftWrapEvent,
    Event? rumorEvent, {
    required String ownerPubkey,
    _LiveCatchUp? deferWireTo,
  }) async {
    try {
      if (rumorEvent == null) {
        // Persist the still-encrypted wrap so a later retry can recover the
        // conversation instead of losing it — flaky remote-signer (Keycast
        // RPC) decryption must not be permanent data loss. See #5202.
        await _pendingGiftWrapsDao?.recordFailedDecrypt(
          giftWrapId: giftWrapEvent.id,
          ownerPubkey: ownerPubkey,
          rawJson: jsonEncode(giftWrapEvent.toJson()),
          createdAt: giftWrapEvent.createdAt,
        );
        Log.debug(
          'Failed to decrypt gift wrap event ${giftWrapEvent.id}; '
          'queued for retry',
          category: LogCategory.system,
        );
        return;
      }
      // The pending row is dropped in the `finally` below, AFTER the
      // writes commit — deliberately not here. Deleting it first is what
      // made a persist failure unrecoverable: the transaction rolls back,
      // no ledger row is written, and the queue row that would have
      // replayed this wrap is already gone, so it survives in no table at
      // all. It also erased the attempt count, so a wrap that kept failing
      // re-inserted at 1 on every pass and [DmHistoryDrainConfig
      // .maxDecryptRetries] could never be reached. See #5202 for the
      // queue itself.
      var persistFailed = false;
      try {
        // Bind to a final local so the non-null type promotes inside the
        // runInTransaction closure below (a nullable parameter would not).
        final rumor = rumorEvent;

        // A NIP-59 rumor is unsigned, so `created_at` is chosen freely by the
        // sender. Keep the message, but clamp the timestamp used for local
        // ordering/cursors so a bad clock cannot blackhole future subscriptions
        // or pin the thread above honest messages forever.
        final clock = DmClock.now();
        final persistedCreatedAt = clock.atMostNow(rumor.createdAt);
        if (rumor.createdAt >
            clock.nowSeconds + DmSyncState.maxFutureSkewSeconds) {
          Log.warning(
            'Clamped DM (kind ${rumor.kind}) from '
            '${pubkeyForLogs(rumor.pubkey)}: rumor '
            'created_at ${rumor.createdAt} is beyond the expected skew of '
            '${DmSyncState.maxFutureSkewSeconds}s (now ${clock.nowSeconds})',
            category: LogCategory.system,
          );
        }

        // NIP-17 spec line 14 explicitly permits kind 7 reactions inside
        // the gift-wrap envelope. Reaction deletions are also wrapped by
        // this feature so the remove path preserves DM privacy. Route both
        // before the DM-only kinds gate below. #4633.
        if (rumor.kind == EventKind.reaction) {
          final outcome = await _reactionsRepository?.persistIncoming(
            rumorEvent: rumor,
            giftWrapId: giftWrapEvent.id,
          );
          // Record only terminal outcomes: a reaction whose target message has
          // not synced is left out so it re-decrypts and lands later. #5452.
          if (outcome == DmWrapOutcome.processed) {
            await _recordProcessedWrap(
              giftWrapEvent.id,
              ownerPubkey: ownerPubkey,
            );
          }
          return;
        }
        if (rumor.kind == EventKind.eventDeletion) {
          final outcome = await _routeWrappedDeletion(
            rumor: rumor,
            giftWrapId: giftWrapEvent.id,
          );
          if (outcome == DmWrapOutcome.processed) {
            await _recordProcessedWrap(
              giftWrapEvent.id,
              ownerPubkey: ownerPubkey,
            );
          }
          return;
        }

        // Cross-device DM read-state marker (#4977). Route only Divine's read
        // marker d-tag to the reconciler before the DM-only kinds gate so it is
        // never rendered as a message, then record it terminally so it is not
        // re-decrypted every launch. The account's own other app-data wraps
        // stay unrecorded so a future handler can still process them instead
        // of losing them to the processed-wrap ledger. Another account's
        // can never be this account's app data, so those are recorded too.
        // #10023.
        if (rumor.kind == EventKind.appSpecificData) {
          if (_hasReadMarkerDTag(rumor)) {
            await _reconcileReadMarker(rumor);
            await _recordProcessedWrap(
              giftWrapEvent.id,
              ownerPubkey: ownerPubkey,
            );
          } else if (_hasDTag(rumor, DmPushTickets.handoffDTag)) {
            // A hidden ticket handoff, the account's own self-copy included:
            // store the ticket and nothing else, no message and no
            // conversation, then record it so it is not opened again.
            if (!await _ingestPushTicket(ownerPubkey, rumor)) {
              // It holds the only copy of its ticket: back on the retry
              // queue, unrecorded, like a message that failed to persist.
              persistFailed = true;
              await _pendingGiftWrapsDao?.recordFailedDecrypt(
                giftWrapId: giftWrapEvent.id,
                ownerPubkey: ownerPubkey,
                rawJson: jsonEncode(giftWrapEvent.toJson()),
                createdAt: giftWrapEvent.createdAt,
              );
              return;
            }
            await _recordProcessedWrap(
              giftWrapEvent.id,
              ownerPubkey: ownerPubkey,
            );
          } else if (rumor.pubkey != ownerPubkey) {
            await _recordProcessedWrap(
              giftWrapEvent.id,
              ownerPubkey: ownerPubkey,
            );
            Log.debug(
              'Ignoring kind-30078 app data ${rumor.id} (gift wrap '
              '${giftWrapEvent.id}) from ${pubkeyForLogs(rumor.pubkey)}: it '
              'is not app data this account wrote',
              category: LogCategory.system,
            );
          }
          return;
        }

        // Accept kind 14 (text) and kind 15 (file). Any other kind is
        // terminally
        // unsupported — record it so it is not re-decrypted on every launch.
        // Note: the ledger survives upgrades, so a future version that adds
        // support for a new kind will not reprocess wraps already recorded
        // here;
        // such a kind would need a one-off backfill. Acceptable vs.
        // re-decrypting
        // every unknown wrap on every launch today. #5452.
        if (!_supportedDmKinds.contains(rumor.kind)) {
          await _recordProcessedWrap(
            giftWrapEvent.id,
            ownerPubkey: ownerPubkey,
          );
          return;
        }

        // Extract common tags. Read before the participants are resolved: the
        // reply target decides whether an extra p tag is a mention (#7338).
        String? replyToId;
        final subject = dmSubjectOfTags(rumor.tags);
        String? sendBatchId;
        for (final tag in rumor.tags) {
          if (tag.length >= 2) {
            if (tag[0] == 'e') replyToId = tag[1];
            // Stamp the batch id from the sender's OWN self-wrap echo so a
            // group send's local persist / recovery dedups (both owner-scoped
            // via hasMessageWithSendBatchId) against this pre-persisted row
            // instead of inserting a duplicate bubble. Honour the tag only on
            // a self-authored rumor: hasMessageWithSendBatchId is owner-scoped,
            // so accepting a peer-authored 'batch' tag would let a sender
            // suppress the local user's own in-flight group persist. The
            // well-formed-hex check keeps this keyspace disjoint from the
            // legacy (content, createdAt) dedup tuple.
            if (tag[0] == _sendBatchTagKey &&
                rumor.pubkey == ownerPubkey &&
                _isValidSendBatchId(tag[1])) {
              sendBatchId = tag[1];
            }
          }
        }

        // Extract conversation participants from pubkey + p tags, then
        // resolve them against the rooms and mentions this install knows.
        final rawParticipants = _extractParticipants(rumor);
        final List<String> participants;
        if (_isNoteToSelf(rumor, rawParticipants, ownerPubkey)) {
          // Keyed `[me, me]`, as the send path keys it, so the copy another
          // device receives lands in the thread the sending device wrote.
          participants = [ownerPubkey, ownerPubkey];
        } else {
          if (rawParticipants.length < 2) {
            await _recordProcessedWrap(
              giftWrapEvent.id,
              ownerPubkey: ownerPubkey,
            );
            Log.debug(
              'Discarding NIP-17 DM ${rumor.id} (gift wrap '
              '${giftWrapEvent.id}) from ${pubkeyForLogs(rumor.pubkey)}: its '
              'p tags name nobody but the sender, so it has no counterparty',
              category: LogCategory.system,
            );
            return;
          }

          participants = await _resolveConversationParticipants(
            rawParticipants,
            rumor.pubkey,
            replyToId: replyToId,
          );

          // A peer's rumor that resolves to one key, spelled in different
          // letter cases, names nobody to reply to. The count above compares
          // strings exactly, so it lets that list through.
          if (!containsDistinctPubkeys(participants)) {
            await _recordProcessedWrap(
              giftWrapEvent.id,
              ownerPubkey: ownerPubkey,
            );
            Log.debug(
              'Discarding NIP-17 DM ${rumor.id} (gift wrap '
              '${giftWrapEvent.id}) from ${pubkeyForLogs(rumor.pubkey)}: every '
              'participant it resolves to is the same key, so it has no '
              'counterparty',
              category: LogCategory.system,
            );
            return;
          }
        }

        final conversationId = computeConversationId(participants);

        // Before the dedup and removal returns below: a ticket is valid
        // whether or not this copy of the message is kept.
        if (_pushTickets != null && participants.length == 2) {
          await _ingestPushTicket(ownerPubkey, rumor);
        }

        // Extract file metadata for kind 15
        final fileMetadata = rumor.kind == EventKind.fileMessage
            ? _extractFileMetadata(rumor)
            : null;

        // Cross-protocol dedup: if a NIP-04 copy of this message was
        // processed first (network reordering), skip the duplicate. Record the
        // wrap so the skipped NIP-17 copy is not re-decrypted every launch.
        // #5452.
        //
        // Only a NIP-04 copy may suppress a peer's rumor: a row that also
        // arrived over NIP-17 is a genuine earlier message (#7324).
        //
        // Our own self-wrap echo is the exception. A group send persists
        // one row
        // but publishes one self-wrap per recipient for the shared rumor. Every
        // echo dedups on the batch token, or the unfiltered window when
        // the send
        // predates it (#6046).
        final isSentByMe = rumor.pubkey == ownerPubkey;
        final isGroup = participants.length > 2;
        final bool isDuplicate;
        if (isSentByMe && sendBatchId != null) {
          isDuplicate = await _directMessagesDao.hasMessageWithSendBatchId(
            batchId: sendBatchId,
            ownerPubkey: ownerPubkey,
          );
        } else if (isSentByMe && isGroup) {
          isDuplicate = await _directMessagesDao.hasMatchingMessage(
            conversationId: conversationId,
            senderPubkey: rumor.pubkey,
            content: rumor.content,
            createdAt: persistedCreatedAt,
            ownerPubkey: ownerPubkey,
            counterpart: DmDedupCounterpart.unconstrained,
          );
        } else {
          // A peer's rumor may only be collapsed onto the ONE NIP-04 twin of
          // this same message, which the claim consumes so a second same-text
          // rumor in the window cannot be collapsed onto it too (#8211).
          isDuplicate = await _directMessagesDao.claimCrossProtocolTwin(
            conversationId: conversationId,
            senderPubkey: rumor.pubkey,
            content: rumor.content,
            createdAt: persistedCreatedAt,
            ownerPubkey: ownerPubkey,
            counterpart: DmDedupCounterpart.nip04Copy,
          );
        }
        if (isDuplicate) {
          // A twin from the PEER is proof they speak NIP-17, and it is the only
          // place that proof ever appears: the rumor is about to be
          // dropped as a
          // duplicate, so without this the evidence is discarded and the thread
          // stays latched to 'nip04' forever. That latch is what makes the
          // legacy dual-send the steady state rather than an edge case — every
          // later pair hits this same early return, so the decision the first
          // arrival race made is never revisited (#8499).
          //
          // `!isSentByMe` is load-bearing on this duplicate branch. The `else`
          // above is reached by a peer's rumor AND by a self-authored 1:1 rumor
          // with no send batch token; clearing here on our own self-wrap would
          // invert *this* path into "clear when *I* speak NIP-17". A unique
          // self-authored NIP-17 is not a twin; the persist upsert below keeps
          // the stored protocol for it, for the same reason.
          // Ledger first, unlatch second, and the unlatch can never throw
          // out of
          // here. It is an opportunistic upgrade on evidence we happen to be
          // holding; the dedup bookkeeping below it is what stops this wrap
          // being decrypted again on every redelivery. Ordering them the other
          // way round made a failed unlatch abort `_recordProcessedWrap`, so a
          // transient DB error would have cost a signer round trip per replay,
          // forever. A dropped unlatch costs nothing — the next message
          // from the
          // peer presents the same evidence again.
          await _recordProcessedWrap(
            giftWrapEvent.id,
            ownerPubkey: ownerPubkey,
          );
          if (!isSentByMe) {
            try {
              final cleared = await _conversationsDao.clearNip04ProtocolLatch(
                conversationId,
                ownerPubkey: ownerPubkey,
              );
              if (cleared) {
                Log.info(
                  'Cleared the nip04 protocol latch on conversation '
                  '$conversationId: ${pubkeyForLogs(rumor.pubkey)} sent '
                  'NIP-17, '
                  'so the legacy kind-4 copy is no longer published to them',
                  category: LogCategory.system,
                );
              }
            } on Object catch (e) {
              Log.warning(
                'Could not clear the nip04 protocol latch on conversation '
                '$conversationId: $e — the thread keeps dual-sending until the '
                'next NIP-17 message from the peer',
                category: LogCategory.system,
              );
            }
          }
          Log.debug(
            'Skipping duplicate NIP-17 DM ${rumor.id} in conversation '
            '$conversationId from ${pubkeyForLogs(rumor.pubkey)}: matching '
            'message already '
            'stored',
            category: LogCategory.system,
          );
          return;
        }

        // Persist message + conversation atomically inside a transaction.
        // The inner hasGiftWrap re-check guards against TOCTOU races where
        // a poll and subscription event both pass the outer fast-path check.
        final previewContent = rumor.kind == EventKind.fileMessage
            ? _filePreviewToken(fileMetadata?.fileType)
            : rumor.content;

        var inserted = false;
        var skippedByTransactionalGiftWrapDedup = false;
        var suppressedByRemovedConversation = false;
        var suppressedByLeftGroup = false;
        int? rejoinedAt;
        int? removedAt;
        // A peer's reply only opens a room while receiving rooms is on, so
        // putting one back under its parent ships behind the same flag.
        // TODO(realmeylisdev): Remove with the groupMessages flag (#8269).
        final refilesMentions = _receivesPeerRooms();
        final refiledRooms = <String, Set<String>>{};
        await _conversationsDao.runInTransaction(() async {
          // Re-check dedup inside transaction (TOCTOU protection). The skip is
          // logged after the transaction below; logging here too would emit one
          // line per skip twice.
          if (await _directMessagesDao.hasGiftWrap(
            giftWrapEvent.id,
            ownerPubkey: ownerPubkey,
          )) {
            skippedByTransactionalGiftWrapDedup = true;
            return;
          }

          removedAt = await _removedConversationsDao?.removedAtFor(
            conversationId: conversationId,
            ownerPubkey: ownerPubkey,
          );
          if (refilesMentions) await _roomsAwaitingReady(ownerPubkey);
          // A sender picks `created_at`, so only the id proves a removal.
          if ((removedAt != null && persistedCreatedAt <= removedAt!) ||
              await _wasRemovedWithConversation(rumor.id, ownerPubkey)) {
            suppressedByRemovedConversation = true;
            return;
          }
          // A group the user left stays left until they write in it again,
          // here or on another device (#10150), and comes back from the
          // earliest such message: the user's own copies arrive out of order.
          // A one-to-one reopens on any newer message, as before.
          if (isGroup && removedAt != null) {
            if (isSentByMe) {
              await _removedConversationsDao?.markRejoined(
                conversationId: conversationId,
                ownerPubkey: ownerPubkey,
                at: persistedCreatedAt,
              );
            } else {
              final tombstone = await _removedConversationsDao?.tombstoneFor(
                conversationId: conversationId,
                ownerPubkey: ownerPubkey,
              );
              if (_keptOutOfLeftGroup(tombstone, persistedCreatedAt)) {
                suppressedByLeftGroup = true;
                rejoinedAt = tombstone?.rejoinedAt;
                return;
              }
            }
          }

          inserted = await _directMessagesDao.insertMessage(
            id: rumor.id,
            conversationId: conversationId,
            senderPubkey: rumor.pubkey,
            content: rumor.content,
            createdAt: persistedCreatedAt,
            giftWrapId: giftWrapEvent.id,
            messageKind: rumor.kind,
            replyToId: replyToId,
            subject: subject,
            tagsJson: jsonEncode(rumor.tags),
            fileType: fileMetadata?.fileType,
            encryptionAlgorithm: fileMetadata?.encryptionAlgorithm,
            decryptionKey: fileMetadata?.decryptionKey,
            decryptionNonce: fileMetadata?.decryptionNonce,
            fileHash: fileMetadata?.encryptedFileHash,
            originalFileHash: fileMetadata?.originalFileHash,
            fileSize: fileMetadata?.fileSize,
            dimensions: fileMetadata?.dimensions,
            blurhash: fileMetadata?.blurhash,
            thumbnailUrl: fileMetadata?.thumbnailUrl,
            ownerPubkey: ownerPubkey,
            sendBatchId: sendBatchId,
          );
          if (!inserted) {
            await _processedGiftWrapsDao?.record(
              giftWrapId: giftWrapEvent.id,
              ownerPubkey: ownerPubkey,
              verifiedDuplicate: isSentByMe
                  ? null
                  : (
                      messageId: rumor.id,
                      sender: rumor.pubkey,
                      conversationId: conversationId,
                    ),
            );
            return;
          }

          final existing = await _conversationsDao.getConversation(
            conversationId,
            ownerPubkey: ownerPubkey,
          );
          final roomSubject = subject == null
              ? null
              : await _roomSubjectAfterStoring(
                  conversationId: conversationId,
                  ownerPubkey: ownerPubkey,
                  messageSubject: subject,
                );

          await _conversationsDao.upsertConversation(
            id: conversationId,
            participantPubkeys: jsonEncode(participants),
            isGroup: isGroup,
            createdAt: existing?.createdAt ?? persistedCreatedAt,
            lastMessageId: rumor.id,
            lastMessageContent: previewContent,
            lastMessageTimestamp: persistedCreatedAt,
            // Unbounded on purpose: only the read-cursor pin reads it, and it
            // bounds the value by the clock itself (#10276).
            lastMessageCreatedAt: rumor.createdAt,
            lastMessageSenderPubkey: rumor.pubkey,
            subject: roomSubject,
            isRead: isSentByMe && !_holdsUnreadNotice(existing),
            isNewMessage: existing?.isDismissed ?? false,
            currentUserHasSent:
                isSentByMe || (existing?.currentUserHasSent ?? false),
            ownerPubkey: ownerPubkey,
            // A peer's NIP-17 proves they read it. Our own proves nothing
            // about them, and our copy can arrive before any local row (sent
            // from another device, or by a build that still published the
            // copy of a held send, #10012). Writing 'nip17' for it would
            // unlatch a legacy peer for good (#8506).
            dmProtocol: isSentByMe
                ? (existing?.dmProtocol ?? 'nip17')
                : 'nip17',
            ignoreOwnMessages: isRemovalProtectedParticipants(participants),
          );
          await _applyQueuedReadCursor(
            conversationId,
            ownerPubkey: ownerPubkey,
          );
          await _settleNoticeThread(
            conversationId,
            participants: participants,
            ownerPubkey: ownerPubkey,
            messageAt: persistedCreatedAt,
            isSentByMe: isSentByMe,
            isTyped: !_isSentFromOutsideThread(rumor),
          );
          // A newer message reopens a removed one-to-one, and the user's own
          // reopens a left group: the row is recreated above, while the
          // tombstone is deliberately kept so replayed history stamped at or
          // before the removal stays suppressed. #7804.

          // An early reaction is filed under the 1:1 of its reactor and the
          // target's author. For a one-to-one message that is this
          // conversation, so there is nothing to move and no UPDATE to pay.
          if (isGroup) {
            await _reactionsRepository?.adoptReceivedForStoredMessage(
              messageId: rumor.id,
              conversationId: conversationId,
              ownerPubkey: ownerPubkey,
            );
          }

          if (refilesMentions) {
            // A reply stored before this message could not tell what it
            // answered and opened a room for itself. Now it can (#10037).
            // Each room is looked at once per awaited message, and a reply
            // in this same conversation answers it here, not from a wider
            // room. The entry is dropped only once this transaction commits:
            // a rollback brings the message back for a retry, and the retry
            // needs the rooms to look at again.
            for (final roomId in {
              ...?_roomsAwaitingReplyTarget[rumor.id],
            }) {
              if (roomId == conversationId) continue;
              final movedTo = await _dissolveRoomOfMentions(
                roomId,
                ownerPubkey,
              );
              if (movedTo.isNotEmpty) refiledRooms[roomId] = movedTo;
            }
            // And this one may be such a reply itself. A room the user has
            // written in is never taken apart, so it is not worth watching.
            final answeredId = replyToId;
            if (isGroup &&
                !isSentByMe &&
                answeredId != null &&
                !(existing?.currentUserHasSent ?? false) &&
                await _directMessagesDao.getMessageById(
                      answeredId,
                      ownerPubkey: ownerPubkey,
                    ) ==
                    null) {
              _roomsAwaitingReplyTarget
                  .putIfAbsent(answeredId, () => <String>{})
                  .add(conversationId);
            }
          }
        });
        // The ingest transaction has committed, so queued journal persistence
        // can acquire the same database without a lock-order cycle.
        await _applyAccountDismissalsAfterCommit(
          conversationId: conversationId,
          ownerPubkey: ownerPubkey,
        );

        if (skippedByTransactionalGiftWrapDedup) {
          Log.debug(
            'Skipping NIP-17 gift wrap ${giftWrapEvent.id}: already persisted '
            'during transaction',
            category: LogCategory.system,
          );
          return;
        }
        if (suppressedByLeftGroup) {
          // Never final, so never ledgered, rejoined or not: the user's own
          // copy of an earlier message in the group may still be on its way
          // (gift wraps are backdated up to two days, history pages newest
          // first), and it moves the rejoin back, so a member message stamped
          // after it has to get in on a later replay. The cost is a
          // re-decrypt on each replay of every member message kept out after
          // the removal.
          final keptOutBecause = rejoinedAt == null
              ? 'they have not written in it since'
              : 'createdAt $persistedCreatedAt is before they wrote in it '
                    'again at $rejoinedAt';
          Log.debug(
            'Kept NIP-17 DM ${rumor.id} out of group $conversationId the '
            'user left at $removedAt: $keptOutBecause; not ledgered, so a '
            'replay after an earlier rejoin re-evaluates it',
            category: LogCategory.system,
          );
          return;
        }
        if (suppressedByRemovedConversation) {
          // Terminal: record the wrap so replays skip it before decryption.
          // The tombstone is authoritative for the account's lifetime, so the
          // ledger is not racing a reopening that clears it.
          await _recordProcessedWrap(
            giftWrapEvent.id,
            ownerPubkey: ownerPubkey,
          );
          Log.debug(
            'Suppressed NIP-17 DM ${rumor.id} in removed conversation '
            '$conversationId: removed with it, or createdAt '
            '$persistedCreatedAt is at or before removal at $removedAt',
            category: LogCategory.system,
          );
          return;
        }
        if (!inserted) {
          Log.debug(
            'Skipped duplicate NIP-17 DM ${rumor.id} in conversation '
            '$conversationId: insert was ignored by local dedup constraints',
            category: LogCategory.system,
          );
          return;
        }

        if (refilesMentions) _roomsAwaitingReplyTarget.remove(rumor.id);
        await _applyEarlyDeletions(rumor.id, ownerPubkey: ownerPubkey);
        // A soft-deleted reply can be the newest one moved; the preview has
        // to come from the newest message still shown.
        for (final refiledConversationId in {
          for (final movedTo in refiledRooms.values) ...movedTo,
        }) {
          await _refreshConversationPreview(refiledConversationId);
        }
        // After the commit: a listener opens the conversation it is told
        // about, and must find the messages there.
        for (final refiled in refiledRooms.entries) {
          if (_refiledRoomsController.isClosed) break;
          _refiledRoomsController.add((
            roomId: refiled.key,
            movedTo: refiled.value,
          ));
        }

        // Advance sync boundaries in BOTH clocks, because they answer two
        // different questions. The rumor timestamp is the honest send time the
        // UI orders by, and its randomized outer wrap must not be used for
        // that. But the relay indexes and filters the outer stamp, so the live
        // subscription's `since:` has to be derived from that one instead —
        // recording only the rumor clock is what made a backdated wrap fall
        // outside the window and never be requested again. See #8209.
        await _recordSeen(
          ownerPubkey,
          persistedCreatedAt,
          deferTo: deferWireTo,
        );
        await _recordWireSeen(
          ownerPubkey,
          giftWrapEvent.createdAt,
          deferTo: deferWireTo,
        );

        final contentCorrelation = _dmContentCorrelation(
          conversationId: conversationId,
          senderPubkey: rumor.pubkey,
          content: rumor.content,
        );
        Log.debug(
          // Process-local HMAC correlates equal content without exposing it
          // or its length in the support logs that carry this line. See #6522.
          'Persisted NIP-17 DM ${rumor.id} (kind ${rumor.kind}) in '
          'conversation '
          '$conversationId from ${pubkeyForLogs(rumor.pubkey)} '
          'createdAt=$persistedCreatedAt '
          'contentCorrelation=$contentCorrelation',
          category: LogCategory.system,
        );
      } on Object catch (e, stackTrace) {
        persistFailed = true;
        // The wrap decrypted but did not persist, so it is in no table:
        // the transaction rolled back and nothing was ledgered. Put it
        // back on the retry queue rather than dropping it — this is the
        // same durable path a failed decrypt takes, under the same attempt
        // budget. Without this the wrap is lost the moment the live
        // window moves past its outer stamp, with one log line to show
        // for it.
        //
        // NIP-04 deliberately has no equivalent: `_handleNip04Event` has
        // no queue to re-enter, because [PendingGiftWraps] stores raw
        // kind-1059 JSON for `Event.fromJson` + `_decryptRumor` and a
        // kind 4 needs a different replay path. Out of scope here.
        Log.error(
          'Persisting decrypted gift wrap ${giftWrapEvent.id} failed after '
          'the decrypt succeeded; re-queued for retry: $e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        await _pendingGiftWrapsDao?.recordFailedDecrypt(
          giftWrapId: giftWrapEvent.id,
          ownerPubkey: ownerPubkey,
          rawJson: jsonEncode(giftWrapEvent.toJson()),
          createdAt: giftWrapEvent.createdAt,
        );
      } finally {
        // Every exit that got here without throwing has handled the wrap
        // terminally — persisted, deduped, or recorded in the ledger — so
        // the queue row is stale and goes. A `return` inside the `try`
        // runs this first, which is what keeps parity with the twelve
        // early returns above that relied on the delete happening up top.
        if (!persistFailed) {
          await _pendingGiftWrapsDao?.deletePending(
            giftWrapId: giftWrapEvent.id,
            ownerPubkey: ownerPubkey,
          );
        }
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to process gift wrap event: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Decrypts a page's gift wraps in chunks on the drain-scoped long-lived
  /// decrypt isolate ([_drainDecryptIsolate]), returning a
  /// `{giftWrapId: rumor}` map of the SUCCESSFUL decrypts only. Each
  /// `DmHistoryDrainConfig.decryptBatchSize`-wrap chunk is one hop fed to the
  /// *same* worker over a port, so the whole backfill pays a single isolate
  /// spawn instead of one per chunk (#5391 review). Wraps that are already
  /// persisted, fail to decrypt, or belong to a remote signer (the isolate is
  /// absent) are missing from the map — the caller routes those through the
  /// unchanged per-event path (which preserves the isolate→main-isolate
  /// fallback and failed-decrypt bookkeeping). Runs OFF the [_eventLock].
  Future<Map<String, Event>> _batchDecryptGiftWraps(List<Event> events) async {
    final isolate = _drainDecryptIsolate;
    if (isolate == null) {
      // Remote signer (Keycast RPC / Amber / NIP-46), or the drain isolate
      // could not spawn: there is no batch worker. Rather than serialize one
      // network decrypt at a time on the _eventLock, decrypt this page with a
      // bounded worker pool OFF the lock — persistence still serializes in the
      // caller. This is the difference between a multi-minute and a few-second
      // drain for remote-signer accounts.
      return _parallelDecryptGiftWraps(events);
    }

    // Only wraps not already persisted, to avoid re-decrypting on resume
    // drains. One batched dedup probe per page instead of 2 queries per wrap;
    // the in-transaction hasGiftWrap re-check still protects races. #5452.
    final giftWraps = [
      for (final event in events)
        if (event.kind == EventKind.giftWrap) event,
    ];
    final processed = await _alreadyProcessedBatch({
      for (final event in giftWraps) event.id,
    }, ownerPubkey: _userPubkey);
    final pending = [
      for (final event in giftWraps)
        if (!processed.contains(event.id)) event,
    ];
    if (pending.isEmpty) return const {};

    final decrypted = <String, Event>{};
    for (
      var start = 0;
      start < pending.length;
      start += DmHistoryDrainConfig.decryptBatchSize
    ) {
      if (_disposed) break;
      final end = start + DmHistoryDrainConfig.decryptBatchSize;
      final chunk = pending.sublist(
        start,
        end < pending.length ? end : pending.length,
      );
      try {
        final results = await isolate.decryptBatch([
          for (final event in chunk) event.toJson(),
        ]);
        for (var i = 0; i < chunk.length; i++) {
          final result = results[i];
          if (result.isSuccess) {
            decrypted[chunk[i].id] = Event.fromJson(result.rumor!);
          }
        }
      } on Object catch (e, stackTrace) {
        // Whole-chunk isolate failure: leave these wraps out of the map so
        // they fall back to the per-event decryptor in the caller.
        Log.error(
          'Batch gift-wrap decrypt threw: $e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
      }
      // WS3: yield an event-loop turn between isolate hops so a large
      // backfill cannot starve frame rendering. See #5391.
      await _yieldToEventLoop();
    }
    return decrypted;
  }

  /// Decrypts a page's gift wraps for a REMOTE signer (Keycast RPC / Amber /
  /// NIP-46) using a bounded worker pool, OFF the [_eventLock].
  ///
  /// Remote signers cannot cross the [compute] isolate boundary, so each wrap
  /// is decrypted by a network round trip to the signer. Doing that one wrap at
  /// a time — the previous behaviour, where every wrap fell through to the
  /// serial per-event path under the lock — serializes hundreds of ~250-400 ms
  /// RPCs into a multi-minute drain. Keeping
  /// [DmHistoryDrainConfig.remoteDecryptConcurrency] decrypts in flight
  /// collapses the wall-clock to roughly 1/N; the Keycast server does not
  /// serialize per-token decrypts, so the concurrency is real.
  ///
  /// When the remote signer is Keycast (a [GiftWrapBatchUnwrapper]), the page
  /// is FIRST run through [_serverBatchUnwrapGiftWraps] — one
  /// `nip17_unwrap_batch` round trip per chunk that unwraps both NIP-59 layers
  /// server-side (#5471). Only the wraps that path leaves behind — an older
  /// keycast without the verb, a transient chunk error, or a per-item failure —
  /// fall back to the bounded worker pool described above.
  ///
  /// Returns a `{giftWrapId: rumor}` map of the SUCCESSFUL decrypts only, with
  /// the same contract as [_batchDecryptGiftWraps]: wraps that are already
  /// persisted, undecryptable, or fail are absent and fall through to the
  /// per-event path in the caller (which preserves failed-decrypt bookkeeping
  /// for the retry queue, see #5202). Only *decryption* is parallelized here —
  /// the caller persists each result serially under the [_eventLock], so
  /// dedup and transaction integrity are unchanged.
  Future<Map<String, Event>> _parallelDecryptGiftWraps(
    List<Event> events,
  ) async {
    final signer = _signer;
    if (signer == null) return const {};

    // Probe the dedup index before paying any network decrypt, so a resume
    // drain over already-persisted history costs DB reads, not RPCs. One
    // batched probe per page instead of 2 queries per wrap; the
    // in-transaction hasGiftWrap re-check in the caller still guards races.
    final giftWraps = [
      for (final event in events)
        if (event.kind == EventKind.giftWrap) event,
    ];
    final processed = await _alreadyProcessedBatch({
      for (final event in giftWraps) event.id,
    }, ownerPubkey: _userPubkey);
    final pending = [
      for (final event in giftWraps)
        if (!processed.contains(event.id)) event,
    ];
    if (pending.isEmpty) return const {};
    if (_disposed) return const {};

    final decrypted = <String, Event>{};

    // #5471: when the remote signer is Keycast, unwrap a whole chunk of gift
    // wraps in ONE server round trip (`nip17_unwrap_batch`) instead of two
    // `nip44Decrypt` RPCs per wrap. Wraps the batch cannot handle — an older
    // keycast without the verb, a transient error, or a per-item failure — fall
    // back to the per-wrap pool below, preserving the #5426 behaviour.
    var fallback = pending;
    if (signer case final GiftWrapBatchUnwrapper unwrapper
        when !_batchUnwrapUnsupported) {
      fallback = await _serverBatchUnwrapGiftWraps(
        unwrapper,
        pending,
        decrypted,
      );
    }
    if (fallback.isEmpty || _disposed) return decrypted;

    // Per-wrap fallback pool (#5426): a bounded set of decrypts in flight, each
    // two RPCs (gift wrap -> seal, seal -> rumor). Shares one signer handle
    // with the public key refreshed once up front. Used for non-Keycast remote
    // signers (Amber / NIP-46), an older keycast without the batch verb, or
    // wraps a transient batch error skipped.
    final nostr = Nostr(signer, [], _dummyRelay);
    await nostr.refreshPublicKey();
    await _workerPoolDecrypt(nostr, fallback, decrypted);
    return decrypted;
  }

  /// Per-wrap fallback decrypt pool: keeps
  /// [DmHistoryDrainConfig.remoteDecryptConcurrency] gift-wrap decrypts in
  /// flight, each via the per-wrap [_decryptRumor] path (two RPCs to a remote
  /// signer). Successful rumors land in [decrypted]; failures are left out so
  /// the caller routes them to the per-event path and the failed-decrypt retry
  /// queue. See #5426 / #5202.
  Future<void> _workerPoolDecrypt(
    Nostr nostr,
    List<Event> events,
    Map<String, Event> decrypted,
  ) async {
    var next = 0;

    Future<void> worker() async {
      while (true) {
        if (_disposed) return;
        // Read-then-increment with no await in between, so two workers never
        // claim the same index on a single isolate.
        final index = next;
        if (index >= events.length) return;
        next = index + 1;
        final event = events[index];
        try {
          final rumor = await _decryptRumor(nostr, event);
          if (rumor != null) decrypted[event.id] = rumor;
        } on Object catch (e, stackTrace) {
          // Leave the wrap out of the map so it falls through to the per-event
          // path, which records the failed decrypt for the retry queue. See
          // #5202.
          Log.error(
            'Parallel gift-wrap decrypt threw for ${event.id}: $e',
            category: LogCategory.system,
            error: e,
            stackTrace: stackTrace,
          );
        }
        // Hand back a real event-loop turn between decrypts so the backfill
        // cannot starve frame rendering — a real remote RPC await yields
        // anyway, but a fast/synthetic signer would otherwise drain a whole
        // page in one microtask burst. See #5391.
        await _yieldToEventLoop();
      }
    }

    final workerCount =
        events.length < DmHistoryDrainConfig.remoteDecryptConcurrency
        ? events.length
        : DmHistoryDrainConfig.remoteDecryptConcurrency;
    await Future.wait([for (var i = 0; i < workerCount; i++) worker()]);
  }

  /// #5471: unwraps [pending] gift wraps via the Keycast `nip17_unwrap_batch`
  /// verb in chunks of [DmHistoryDrainConfig.unwrapBatchSize], one server round
  /// trip per chunk. Successful slots are written into [decrypted]; per-item
  /// error slots are left out so they fall through to the per-event path and
  /// the failed-decrypt retry queue (the lenient per-wrap path recovers the
  /// rare sender mismatch the strict server rejects). Returns the wraps that
  /// still need the per-wrap fallback pool: every wrap from the chunk where the
  /// verb turned out to be unsupported onward, plus any chunk a transient error
  /// (e.g. a timeout) skipped.
  Future<List<Event>> _serverBatchUnwrapGiftWraps(
    GiftWrapBatchUnwrapper unwrapper,
    List<Event> pending,
    Map<String, Event> decrypted,
  ) async {
    final fallback = <Event>[];
    for (
      var start = 0;
      start < pending.length;
      start += DmHistoryDrainConfig.unwrapBatchSize
    ) {
      if (_disposed) break;
      final end = start + DmHistoryDrainConfig.unwrapBatchSize;
      final chunk = pending.sublist(
        start,
        end < pending.length ? end : pending.length,
      );

      // The verb was found missing on an earlier chunk: don't keep probing it.
      if (_batchUnwrapUnsupported) {
        fallback.addAll(chunk);
        continue;
      }

      List<GiftWrapUnwrapSlot>? slots;
      try {
        slots = await unwrapper.nip17UnwrapBatch([
          for (final event in chunk) event.toJson(),
        ]);
      } on Object catch (e, stackTrace) {
        // Transient failure (e.g. a TimeoutException): route this chunk to the
        // per-wrap pool but keep trying the verb for later chunks.
        Log.error(
          'Batch gift-wrap unwrap chunk threw: $e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        fallback.addAll(chunk);
        await _yieldToEventLoop();
        continue;
      }

      if (slots == null) {
        // Older keycast without the verb: latch off and fall the rest back.
        _batchUnwrapUnsupported = true;
        fallback.addAll(chunk);
        continue;
      }

      for (var i = 0; i < chunk.length; i++) {
        final slot = i < slots.length ? slots[i] : null;
        if (slot != null && slot.isSuccess) {
          final rumor = _rumorFromSlot(slot);
          if (rumor != null) decrypted[chunk[i].id] = rumor;
        }
        // Error or missing slots are intentionally omitted: the caller routes
        // them to the per-event path, which records the failed decrypt for the
        // retry queue and recovers a sender mismatch via the lenient per-wrap
        // path. See #5202.
      }

      // Yield between chunks so a large backfill cannot starve frame
      // rendering. See #5391.
      await _yieldToEventLoop();
    }
    return fallback;
  }

  /// Builds the kind:14 rumor [Event] from a successful unwrap [slot],
  /// attributing it to the server-authenticated [GiftWrapUnwrapSlot.sender].
  /// The server already verified both the gift-wrap and seal signatures and
  /// rejects a rumor whose author disagrees with the seal signer (#5471), so
  /// the client neither re-verifies nor re-checks the sender.
  ///
  /// Reads ONLY the fields it keeps — `kind`, `tags`, `content`, `created_at` —
  /// straight from [GiftWrapUnwrapSlot.rumor], NOT via [Event.fromJson] (which
  /// mandates `id` and `pubkey`). A NIP-59 rumor is unsigned, so its `id` is
  /// derivable and a sender may legitimately omit it; keycast forwards the
  /// rumor verbatim, so depending on those discarded fields would make such a
  /// slot throw → fall silently to the per-wrap pool, quietly degrading the
  /// batch verb to a no-op on prod while CI (which always injects `id`/`pubkey`)
  /// stayed green.
  ///
  /// The id is recomputed by the constructor from [GiftWrapUnwrapSlot.sender] —
  /// always the canonical NIP-01 id for the authenticated sender, the same
  /// unconditional recompute [GiftWrapUtil.getRumorEvent] performs locally.
  /// For a well-formed sender (every Divine client embeds the canonical id) it
  /// equals the claimed id, so there is no observable divergence; for a
  /// non-canonical claimed id the recompute is the more correct, interoperable
  /// choice (the DB primary key is the rumor id).
  Event? _rumorFromSlot(GiftWrapUnwrapSlot slot) {
    try {
      final rumor = slot.rumor!;
      final tags = (rumor['tags'] as List<dynamic>)
          .map((tag) => (tag as List<dynamic>).map((e) => e as String).toList())
          .toList();
      return Event(
        slot.sender!,
        rumor['kind'] as int,
        tags,
        rumor['content'] as String,
        createdAt: rumor['created_at'] as int,
      );
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to build rumor from unwrap slot: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Cooperative-scheduling yield (NOT UI timing): a zero-duration delay is a
  /// real event-loop turn that lets frame rendering run between drain steps;
  /// a microtask (`await null`) would not. dm_repository is a pure-Dart
  /// package, so SchedulerBinding is unavailable here. See #5391.
  Future<void> _yieldToEventLoop() => Future<void>.delayed(Duration.zero);

  /// Yields to the event loop every [DmHistoryDrainConfig.drainYieldInterval]
  /// events in a serial backfill loop ([index] is the 0-based position), so a
  /// large history drain cannot starve frame rendering. See #5391.
  Future<void> _maybeYieldDuringDrain(int index) async {
    if ((index + 1) % DmHistoryDrainConfig.drainYieldInterval == 0) {
      await _yieldToEventLoop();
    }
  }

  /// Decrypts a single gift-wrap rumor, routing through a [compute]
  /// isolate for local signers that can safely expose their private key
  /// bytes, and falling back to the injected [_rumorDecryptor] on the
  /// main isolate for remote signers (Amber, Keycast RPC, NIP-46) and
  /// test-injected decryptors.
  ///
  /// This single-event path serves the live subscription and the retry
  /// replay; the high-volume history drain instead batches many wraps per hop
  /// on a long-lived isolate via [_batchDecryptGiftWraps]. It intentionally
  /// stays on per-event [compute] (not the long-lived worker): it fires
  /// sporadically across the whole session, so a persistent worker here would
  /// hold the private key resident session-long for no spawn-cost win. See
  /// #5391.
  Future<Event?> _decryptRumor(Nostr nostr, Event giftWrapEvent) async {
    final signer = _signer;
    if (signer is IsolateDecryptSigner && signer.canDecryptInIsolate) {
      try {
        final hex = signer.withPrivateKeyHex((k) => k);
        final results = await compute(
          decryptGiftWrapBatch,
          DecryptBatchRequest(
            events: [giftWrapEvent.toJson()],
            privateKeyHex: hex,
          ),
        );
        final result = results.single;
        if (result.isSuccess) {
          return Event.fromJson(result.rumor!);
        }
        Log.debug(
          'Isolate decrypt returned failure for ${giftWrapEvent.id}: '
          '${result.error}; falling back to main-isolate decryptor',
          category: LogCategory.system,
        );
      } on Object catch (e, stackTrace) {
        Log.error(
          'Isolate decrypt threw for ${giftWrapEvent.id}: $e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        // Fall through to main-isolate decryptor.
      }
    }
    // Route the production decryptor's id + Schnorr verification through the
    // shared key-less verify isolate so the CPU-bound work leaves the main
    // isolate — spawned lazily here on the first wrap, since live-subscription
    // and retry wraps arrive outside a history drain too (two pure-Dart
    // Schnorr verifies per wrap were ~47% of main-isolate CPU in on-device
    // profiling of a live DM burst). Only GiftWrapUtil.getRumorEvent accepts
    // a verifier; a test-injected decryptor is used unchanged. If the isolate
    // is torn down mid-flight (account switch) verifyPart throws StateError.
    // The parallel-decrypt drain worker falls through to the per-event path,
    // and the live _handleGiftWrapEvent path records the failed decrypt for
    // retry as long as the session generation is still current.
    // See #5424.
    if (identical(_rumorDecryptor, GiftWrapUtil.getRumorEvent)) {
      final verifyWorker = await _ensureVerifyIsolate();
      if (verifyWorker != null) {
        return GiftWrapUtil.getRumorEvent(
          nostr,
          giftWrapEvent,
          verifyPart: verifyWorker.verifyPart,
        );
      }
    }
    return _rumorDecryptor(nostr, giftWrapEvent);
  }

  Future<void> _handleNip04Event(
    Event nip04Event, {
    _LiveCatchUp? deferWireTo,
  }) async {
    final gen = _resetGeneration;
    final ownerPubkey = _userPubkey;
    try {
      // Dedup: use event ID as giftWrapId for the unique index. The
      // processed-wraps ledger also carries NIP-04 event ids that were
      // suppressed by a removed-conversation tombstone, so replays skip
      // decryption entirely — matching the terminal NIP-17 behavior. #7804.
      //
      // Scoped to this account: a kind 4's id is shared by both ends, so when
      // the other end is also a local account its handling must not stand in
      // for this one's. Skipping on it would drop this account's copy, and
      // moving its boundary past a message it never stored raises the floor of
      // every future window over it (#6645, #8209).
      if (await _alreadyProcessed(nip04Event.id, ownerPubkey: ownerPubkey)) {
        // Advance the wire boundary for the same reason the gift-wrap dedup
        // path does. A kind 4 is its own envelope, so the stamp the relay
        // filtered to deliver this replay is the event's own `created_at`.
        await _recordWireSeen(
          ownerPubkey,
          nip04Event.createdAt,
          deferTo: deferWireTo,
        );
        if (_historyDrain == null) {
          Log.debug(
            'Skipping already-processed NIP-04 event ${nip04Event.id}',
            category: LogCategory.system,
          );
        }
        return;
      }

      // After an account switch during the probe above, the signer below holds
      // the next account's key. The event comes back in this account's next
      // session, as a gift wrap does.
      if (_disposed || _resetGeneration != gen || _userPubkey != ownerPubkey) {
        return;
      }

      // A kind-4's `created_at` is signed, but by its own author — nothing
      // binds it to real time. Bound it once here, before any store sees it,
      // the same way the NIP-17 rumor path does (#7343): the conversation
      // upsert only follows the newest timestamp, so a future-dated value pins
      // the thread to the top and stops its unread badge from ever flipping
      // back. Every use below reads this local, never the raw event, so a
      // later write site cannot reintroduce the gap. Placed after the replay
      // check so a replayed event does not re-log the warning. #8001.
      final clock = DmClock.now();
      final persistedCreatedAt = clock.atMostNow(nip04Event.createdAt);
      if (nip04Event.createdAt >
          clock.nowSeconds + DmSyncState.maxFutureSkewSeconds) {
        Log.warning(
          'Clamped DM (kind ${EventKind.directMessage}) from '
          '${pubkeyForLogs(nip04Event.pubkey)}: event created_at '
          '${nip04Event.createdAt} is '
          'beyond the expected skew of ${DmSyncState.maxFutureSkewSeconds}s '
          '(now ${clock.nowSeconds})',
          category: LogCategory.system,
        );
      }

      // Extract the recipient and optional reply target from their NIP-04
      // wire tags. Preserve only the first value for each tag type.
      String? recipientPubkey;
      String? replyToId;
      for (final tag in nip04Event.tags) {
        if (tag.length < 2) continue;
        if (tag[0] == 'p') recipientPubkey ??= tag[1];
        if (tag[0] == 'e') replyToId ??= tag[1];
      }
      // A missing recipient is rejected before decryption, so recording it in
      // the processed ledger would not avoid cryptographic work on replay.
      if (recipientPubkey == null) return;

      // Content that is not a NIP-04 payload, `<ciphertext>?iv=<iv>` with its
      // base64 read as leniently as common decoders read it, is dropped for
      // good instead of handed to a signer (#8712). An injected decryptor
      // replaces NIP-04 decryption and judges its own input.
      if (_nip04Decryptor == null &&
          !NIP04.isWellFormedPayload(nip04Event.content)) {
        await _recordProcessedWrap(nip04Event.id, ownerPubkey: ownerPubkey);
        Log.debug(
          'Dropped NIP-04 event ${nip04Event.id} from '
          '${pubkeyForLogs(nip04Event.pubkey)}: content is not a NIP-04 '
          'payload',
          category: LogCategory.system,
        );
        return;
      }

      // Determine sender and the other party's pubkey for decryption
      final senderPubkey = nip04Event.pubkey;
      final isSentByMe = senderPubkey == ownerPubkey;
      final peerPubkey = isSentByMe ? recipientPubkey : senderPubkey;

      // Decrypt with the injected decryptor, else with the account's key when
      // it is on this device, else through the signer.
      final signer = _signer;
      // Keep missing-decryptor events retryable: signer availability can
      // change without the relay event changing.
      if (signer == null && _nip04Decryptor == null) return;
      final String? decrypted;
      if (_nip04Decryptor == null &&
          signer is IsolateDecryptSigner &&
          signer.canDecryptInIsolate) {
        try {
          decrypted = signer.withPrivateKeyHex(
            (privateKeyHex) => NIP04.decrypt(
              nip04Event.content,
              NIP04.getAgreement(privateKeyHex),
              peerPubkey,
            ),
          );
        } on FormatException {
          // Record the failure only when no other account could be the one the
          // event was encrypted to: a row here is this account's outcome, and
          // an event meant for another recipient is not its to settle.
          final namesOneRecipient = nip04Event.tags.every(
            (tag) =>
                tag.length < 2 || tag[0] != 'p' || tag[1] == recipientPubkey,
          );
          if (!namesOneRecipient ||
              (!isSentByMe && recipientPubkey != ownerPubkey)) {
            Log.debug(
              'Skipped NIP-04 event ${nip04Event.id} from '
              '${pubkeyForLogs(nip04Event.pubkey)}: it does not decrypt under '
              "this account's key and names another recipient",
              category: LogCategory.system,
            );
            return;
          }
          // The key is on this device, so a retry would fail the same way.
          // Remote signers stay retryable below: their failure can be an
          // outage (#8712).
          await _recordProcessedWrap(nip04Event.id, ownerPubkey: ownerPubkey);
          Log.debug(
            'Dropped NIP-04 event ${nip04Event.id} from '
            '${pubkeyForLogs(nip04Event.pubkey)}: it does not decrypt under '
            "this account's key",
            category: LogCategory.system,
          );
          return;
        }
      } else {
        final decryptor =
            _nip04Decryptor ??
            (String pubkey, String ciphertext) =>
                signer!.decrypt(pubkey, ciphertext);
        decrypted = await decryptor(peerPubkey, nip04Event.content);
      }
      if (decrypted == null) {
        // Keep failed decryptions retryable; a later attempt may succeed.
        Log.debug(
          'Failed to decrypt NIP-04 event ${nip04Event.id}',
          category: LogCategory.system,
        );
        return;
      }
      final plaintext = decrypted;

      // Build participants and conversation ID
      final participants = [senderPubkey, recipientPubkey]..sort();
      final conversationId = computeConversationId(participants);

      // Cross-protocol dedup: when a Divine user sends a message, the
      // dual-send fires both NIP-17 and NIP-04 copies. The receiver (also
      // Divine) will process the NIP-17 first, then see the NIP-04 copy.
      // Since the two events have different IDs, hasGiftWrap won't catch it.
      // Match on sender+content within a narrow createdAt window because the
      // NIP-17 rumor and NIP-04 event may have slightly different timestamps.
      // The peer branch CLAIMS that twin, so one stored rumor can absorb only
      // the one kind-4 it was dual-sent with (#8211).
      //
      // Only the NIP-17 copy may suppress a PEER's event. Another NIP-04 row
      // with the same text is a genuine earlier message — the mirror of #7324
      // on this side of the dual-send.
      //
      // Our own replayed kind-4 is the exception, and takes no arrival-shape
      // filter. It matches the user's own persisted send rather than a
      // cross-protocol twin, and that send may carry either shape: every
      // NIP-17 send path before #2654 wrote the gift-wrap id into BOTH
      // columns, so a row from that window reads as NIP-04 and would be
      // missed by nip17Copy — inserting a second bubble for a message the
      // user already sent (#8211).
      final isDuplicate = isSentByMe
          ? await _directMessagesDao.hasMatchingMessage(
              conversationId: conversationId,
              senderPubkey: senderPubkey,
              content: plaintext,
              createdAt: persistedCreatedAt,
              ownerPubkey: _userPubkey,
              counterpart: DmDedupCounterpart.unconstrained,
            )
          : await _directMessagesDao.claimCrossProtocolTwin(
              conversationId: conversationId,
              senderPubkey: senderPubkey,
              content: plaintext,
              createdAt: persistedCreatedAt,
              ownerPubkey: _userPubkey,
              counterpart: DmDedupCounterpart.nip17Copy,
            );
      if (isDuplicate) {
        // Burn the suppressed event in the ledger, exactly as the NIP-17 side
        // does. Without it this decision is never remembered: the live
        // subscription's two-day `since` overlap re-delivers the same kind-4
        // on every launch, and each replay pays a full remote-signer
        // `nip04_decrypt` round trip to reach the same answer (#8211).
        await _recordProcessedWrap(nip04Event.id, ownerPubkey: _userPubkey);
        Log.debug(
          'Skipping NIP-04 duplicate (NIP-17 copy already stored) '
          '${nip04Event.id}',
          category: LogCategory.system,
        );
        return;
      }

      // Persist message + conversation atomically inside a transaction.
      var inserted = false;
      var skippedByTransactionalGiftWrapDedup = false;
      var suppressedByRemovedConversation = false;
      int? removedAt;
      await _conversationsDao.runInTransaction(() async {
        // Snapshot the owner for the whole transaction: an account switch
        // mid-flight must not mix one account's reads with another's writes.
        final ownerPubkey = _userPubkey;
        // Re-check dedup inside transaction (TOCTOU protection). The skip is
        // logged after the transaction below; logging here too would emit one
        // line per skip twice.
        if (await _directMessagesDao.hasGiftWrap(
          nip04Event.id,
          ownerPubkey: ownerPubkey,
        )) {
          skippedByTransactionalGiftWrapDedup = true;
          return;
        }

        removedAt = await _removedConversationsDao?.removedAtFor(
          conversationId: conversationId,
          ownerPubkey: ownerPubkey,
        );
        // See the NIP-17 path: the id, not the timestamp, says it was removed.
        if ((removedAt != null && persistedCreatedAt <= removedAt!) ||
            await _wasRemovedWithConversation(nip04Event.id, ownerPubkey)) {
          suppressedByRemovedConversation = true;
          return;
        }

        inserted = await _directMessagesDao.insertMessage(
          id: nip04Event.id,
          conversationId: conversationId,
          senderPubkey: senderPubkey,
          content: plaintext,
          createdAt: persistedCreatedAt,
          giftWrapId: nip04Event.id,
          messageKind: EventKind.directMessage,
          replyToId: replyToId,
          ownerPubkey: ownerPubkey,
        );
        if (!inserted) return;

        final existing = await _conversationsDao.getConversation(
          conversationId,
          ownerPubkey: ownerPubkey,
        );

        await _conversationsDao.upsertConversation(
          id: conversationId,
          participantPubkeys: jsonEncode(participants),
          isGroup: false,
          createdAt: existing?.createdAt ?? persistedCreatedAt,
          lastMessageId: nip04Event.id,
          lastMessageContent: plaintext,
          lastMessageTimestamp: persistedCreatedAt,
          // Unbounded on purpose: only the read-cursor pin reads it, and it
          // bounds the value by the clock itself (#10276).
          lastMessageCreatedAt: nip04Event.createdAt,
          lastMessageSenderPubkey: senderPubkey,
          isRead: isSentByMe,
          isNewMessage: existing?.isDismissed ?? false,
          currentUserHasSent:
              isSentByMe || (existing?.currentUserHasSent ?? false),
          ownerPubkey: ownerPubkey,
          dmProtocol: existing?.dmProtocol ?? 'nip04',
          ignoreOwnMessages: isRemovalProtectedParticipants(participants),
        );
        await _applyQueuedReadCursor(conversationId, ownerPubkey: ownerPubkey);
        await _settleNoticeThread(
          conversationId,
          participants: participants,
          ownerPubkey: ownerPubkey,
          messageAt: persistedCreatedAt,
          isSentByMe: isSentByMe,
          isTyped: true,
        );
        // A newer message reopens a removed conversation: the row is
        // recreated above, while the tombstone is deliberately kept so
        // replayed history stamped at or before the removal stays
        // suppressed. #7804.
      });
      await _applyAccountDismissalsAfterCommit(
        conversationId: conversationId,
        ownerPubkey: ownerPubkey,
      );

      if (skippedByTransactionalGiftWrapDedup) {
        Log.debug(
          'Skipping NIP-04 event ${nip04Event.id}: already persisted during '
          'transaction',
          category: LogCategory.system,
        );
        return;
      }
      if (suppressedByRemovedConversation) {
        // Terminal: record the event id in the processed-wraps ledger so
        // replays skip it before decryption. The tombstone is authoritative
        // for the account's lifetime, so the ledger is not racing a
        // reopening that clears it.
        await _recordProcessedWrap(nip04Event.id);
        Log.debug(
          'Suppressed NIP-04 DM ${nip04Event.id} in removed conversation '
          '$conversationId: removed with it, or createdAt '
          '$persistedCreatedAt is at or before removal at $removedAt',
          category: LogCategory.system,
        );
        return;
      }
      if (!inserted) {
        // Terminal: local uniqueness constraints already represent this
        // event in the message store. Record it even though hasGiftWrap will
        // normally catch the same row, preserving the terminal outcome if
        // the conflicting constraint was the message id instead.
        await _recordProcessedWrap(nip04Event.id);
        Log.debug(
          'Skipped duplicate NIP-04 event ${nip04Event.id}: insert was '
          'ignored by local dedup constraints',
          category: LogCategory.system,
        );
        return;
      }
      await _applyEarlyDeletions(nip04Event.id, ownerPubkey: ownerPubkey);

      // NIP-04 created_at values are not randomized (unlike NIP-17 gift
      // wraps), so this bounded timestamp is a real send time and safe to
      // record as a cursor. A kind 4 is its own envelope — the stamp the
      // relay filters and the stamp the UI orders by are the same value — so
      // it advances both boundaries. The live DM REQ's `since:` covers kinds
      // [1059, 4] with one filter, so the wire boundary has to track
      // whichever kind carried the newest wire stamp. See #8209.
      // Scoped to the delivering account, not whichever is current after the
      // decrypt and transaction return: nothing re-checks the session inside
      // that window, and a switch there would import this stamp into the next
      // account's maximum, narrowing its `since:`.
      await _recordSeen(ownerPubkey, persistedCreatedAt, deferTo: deferWireTo);
      await _recordWireSeen(
        ownerPubkey,
        nip04Event.createdAt,
        deferTo: deferWireTo,
      );

      Log.debug(
        'Persisted NIP-04 DM ${nip04Event.id} '
        '(kind ${EventKind.directMessage}) in conversation '
        '$conversationId from ${pubkeyForLogs(senderPubkey)} '
        'createdAt=$persistedCreatedAt',
        category: LogCategory.system,
      );
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to process NIP-04 event: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  // -------------------------------------------------------------------------
  // Send - Text (Kind 14)
  // -------------------------------------------------------------------------

  /// Resolves [pubkey]'s NIP-17 DM inbox relays and reports whether the lookup
  /// found an inbox, conclusively found none, or could not be completed.
  ///
  /// The returned relays are the recipient's preferred gift-wrap targets, or
  /// `null` when the caller must fall back to the default relay pool. The state
  /// preserves whether that fallback means the recipient advertised no inbox
  /// or the lookup was unreadable, because those cases route identically but
  /// carry different delivery evidence (#7317).
  ///
  /// The list is admitted on remote-supplied terms and capped at
  /// [RelayListCaps.dmInbox]: each entry becomes an outbound connection from
  /// this device carrying the gift wrap, so a counterparty decides neither
  /// how many hosts we dial nor whether any of them sit on the sender's own
  /// network (#6585).
  ///
  /// The read runs on every send, degrades to the default pool whether the
  /// list is absent or unreadable, and overwrites nothing (#8212). It still
  /// waits for every relay it asked before calling the list absent, and it
  /// never answers from the local event cache, so `found` always means a relay
  /// returned the list during this lookup (#8528).
  ///
  /// Callers that route a gift wrap need the relays; callers that also report
  /// delivery need the reason. A `null` list from [DmInboxResolution.absent]
  /// and from [DmInboxResolution.unreadable] send to the same place, but only
  /// the first means the default pool is where the recipient reads — so only
  /// the first may be scored as delivered (#7317).
  Future<DmInboxLookup> resolveDmInboxRelaysDetailed(String pubkey) async {
    final resolved = await _queryOwnDmInbox(
      pubkey,
      requireAuthoritative: false,
    );
    return (
      relays: resolved.relays,
      state: switch (resolved.state) {
        _OwnDmInboxState.found => DmInboxResolution.found,
        _OwnDmInboxState.absent => DmInboxResolution.absent,
        _OwnDmInboxState.failed => DmInboxResolution.unreadable,
      },
    );
  }

  /// End-to-end bound on one inbox resolution.
  ///
  /// [_dmInboxQueryTimeout] bounds the relay read; this bounds the whole
  /// resolution. The distinction matters because resolution runs OUTSIDE the
  /// publish backstop, and `OutgoingDmRetryService.interruptedMinAge` budgets
  /// a fixed margin for it — so any segment that escapes the read's own bound
  /// silently erodes that margin. On device the resolution took 51s on a real
  /// send while the capped publish took 10ms (#7091).
  ///
  /// Mutable only so a test can shorten it; nothing in the app writes it.
  @visibleForTesting
  static Duration inboxResolutionBudget = DmSendBudget.inboxResolution;

  /// Filters and bounds the relay URLs advertised in a kind-10050.
  ///
  /// A relay list is untrusted input and nothing in the protocol bounds its
  /// length, so the client bounds it. When [source] is
  /// [_DmRelayListSource.remote] the URLs came from the person being messaged,
  /// and each one becomes an outbound connection from this device carrying
  /// the gift wrap — so private, loopback and link-local targets are refused
  /// on top of the usual scheme rule. Our own list keeps the loopback
  /// allowance the local Docker stack needs.
  ///
  /// The cap is well above NIP-17's own "keep it to 1-3 relays" guidance:
  /// the point is to turn unbounded into a small constant, not to be tight,
  /// because truncating a real user silently costs them reachability.
  List<String> _admitDmRelays(
    Iterable<String> urls,
    String pubkey,
    _DmRelayListSource source,
  ) {
    if (source == _DmRelayListSource.selfAuthored) {
      final admitted = <String>{};
      for (final url in urls) {
        if (isRelayUrlAllowed(url)) {
          admitted.add(url);
          continue;
        }
        // Their own list, so a rejection is a typo they can fix — say so
        // rather than dropping the entry the way the remote branch does.
        Log.warning(
          'Ignoring unusable relay in own kind-10050: $url',
          category: LogCategory.system,
        );
      }
      if (admitted.length <= RelayListCaps.dmInbox) return admitted.toList();
      Log.warning(
        'Own kind-10050 lists ${admitted.length} relays; using the first '
        '${RelayListCaps.dmInbox}',
        category: LogCategory.system,
      );
      return admitted.take(RelayListCaps.dmInbox).toList();
    }
    return admitRemoteSuppliedRelays(
      urls,
      cap: RelayListCaps.dmInbox,
      onRejected: (url) => Log.warning(
        'Refusing DM inbox relay advertised by ${pubkeyForLogs(pubkey)}: $url',
        category: LogCategory.system,
      ),
      onTruncated: (kept, total) => Log.warning(
        'kind-10050 for ${pubkeyForLogs(pubkey)} lists $total relays; routing '
        'to the first '
        '$kept',
        category: LogCategory.system,
      ),
    );
  }

  /// Queries [pubkey]'s kind-10050 DM inbox relay list and reports a
  /// found / absent / failed outcome (#4974).
  ///
  /// Absent and failed both route through the default pool, but anything that
  /// reports delivery or replaces the list it read must tell them apart: see
  /// [resolveDmInboxRelaysDetailed] (#7317) and [ensureDmRelayListPublished]
  /// (#8212) respectively.
  ///
  /// [requireAuthoritative] is what makes `absent` trustworthy enough to
  /// publish over. RC3 REPLACES whatever the user advertises, so it may only
  /// act on an answer the relays actually gave: `useCache: false` stops a
  /// stale local row standing in for a relay answer, and
  /// `requireAllRelaysSettled: true` turns a fan-out nobody took and a REQ a
  /// relay refused with `CLOSED` into `timedOut` rather than a prompt empty
  /// list. Without it `queryEvents` reports every one of those as an ordinary
  /// empty result, `absent` swallows them, and the publish guard below can
  /// never fire — which is how a transient read replaced a real list (#8212).
  ///
  /// Resolving a COUNTERPARTY's inbox passes `false`: it runs on every send,
  /// degrades to the default pool on either outcome, and overwrites nothing.
  /// It still skips the local cache: a cached list is not a relay answer, and
  /// a counterparty's `found` clears a nip04 latch for good (#8528). Only the
  /// user's own memo reads the cache, and history restore does not trust it.
  Future<_OwnDmInboxRead> _queryOwnDmInbox(
    String pubkey, {
    required bool requireAuthoritative,
    // Defaults to the strict reading so a call site added later fails closed.
    // Every path here except the signed-in user's own inbox is resolving
    // somebody else's list.
    _DmRelayListSource source = _DmRelayListSource.remote,
    // Read as its own leg when given. Only the publish passes it — see the
    // leg comment below.
    String? advertisedRelay,
    // Read as one more leg, so a read that records something also asks where
    // the user's own list says it lives. History restore passes Divine's
    // inbox relay and the relays its held list names (#8528).
    List<String> listedRelays = const [],
    // History restore reads with the history-page policy instead of the
    // short budgets the send path and the publish need (#9472).
    bool forHistory = false,
  }) async {
    final elapsed = Stopwatch()..start();
    final budget = forHistory ? _historyInboxReadBudget : inboxResolutionBudget;
    try {
      final isRecipient = source == _DmRelayListSource.remote;
      final filter = [
        nostr_filter.Filter(
          authors: [pubkey],
          kinds: [EventKind.dmRelaysList],
          limit: 1,
        ),
        // A recipient's NIP-65 list rides in the same REQ, so reading their
        // write relays costs a round trip only when no leg carried the inbox.
        if (isRecipient)
          nostr_filter.Filter(
            authors: [pubkey],
            kinds: [EventKind.relayListMetadata],
            limit: 1,
          ),
      ];

      // A recipient lookup has two independent legs. The pool leg retains the
      // reconnect preflight that a temp relay used to suppress (#8550), while
      // the lookup-only leg dials the small indexer set in parallel. A cold or
      // dead indexer is capped independently, so it cannot consume the pool's
      // five-second budget. Both must settle before an empty answer means
      // `absent`; if either is incomplete the send stays pending and retries.
      // When neither returns an inbox, a third leg reads the recipient's own
      // write relays (see [_queryRecipientWriteRelays]).
      // The lookup leg asks the indexer alone: asking the pool again under its
      // shorter budget let a slow pool relay mark an answered lookup
      // unreadable, and let a dead indexer drop out of the judgement while
      // the pool's answers completed the leg (#7317).
      //
      // The live memo read keeps a single pool-only leg: the memo is in front
      // of the receiving subscription, and widening receipt is a separate
      // asynchronous concern (#8212). History restore's strict read adds
      // [listedRelays] (#8528). Only the publish passes [advertisedRelay],
      // and that leg asks it alone: a user can remove the relay from the
      // pool, and a read that never asks where the list was written can
      // neither confirm it nor see a list held only there (#8433).
      //
      // A build locked to its own relay host refuses the indexer, and a leg
      // whose every relay is refused never leaves this device. Read as
      // unreadable, it held every send to someone with no inbox list (#10148).
      final lookupRelays = isRecipient
          ? _relaysTheLockAdmits(
              _dmInboxLookupRelays,
              pubkey: pubkey,
              leg: 'the indexer',
            )
          : const <String>[];
      final listedLeg = listedRelays.isEmpty
          ? const <String>[]
          : _listedRelaysToAsk(
              listedRelays,
              pubkey: pubkey,
              alsoAsked: [...lookupRelays, ?advertisedRelay],
              lookup: isRecipient ? 'Recipient' : 'Own',
            );
      final inboxPriority = isRecipient
          ? QueryPriority.normal
          : QueryPriority.low;
      final queryFutures = [
        _observedLeg(
          () => runWithNostrQueryPriority(
            inboxPriority,
            () => _nostrClient.queryEventsDetailed(
              filter,
              // A counterparty's `found` must come from a relay (#8528).
              useCache: !requireAuthoritative && !isRecipient,
              requireAllRelaysSettled:
                  requireAuthoritative || source == _DmRelayListSource.remote,
              timeout: forHistory
                  ? DmHistoryDrainConfig.pageReadCap
                  : requireAuthoritative
                  ? _ownDmInboxAuthoritativeTimeout
                  : _dmInboxQueryTimeout,
              silentRelayTimeout: forHistory
                  ? DmHistoryDrainConfig.pageSilenceBound
                  : null,
            ),
          ),
        ),
        if (lookupRelays.isNotEmpty)
          _observedLeg(
            () => runWithNostrQueryPriority(
              inboxPriority,
              () => _nostrClient.queryEventsDetailed(
                filter,
                useCache: false,
                tempRelays: lookupRelays,
                relayTypes: const [RelayType.temp],
                requireAllRelaysSettled: true,
                timeout: _dmInboxDiscoveryQueryTimeout,
              ),
            ),
          ),
        if (listedLeg.isNotEmpty)
          _observedLeg(
            () => runWithNostrQueryPriority(
              inboxPriority,
              () => _nostrClient.queryEventsDetailed(
                filter,
                useCache: false,
                tempRelays: listedLeg,
                relayTypes: const [RelayType.temp],
                requireAllRelaysSettled: true,
                timeout: forHistory
                    ? DmHistoryDrainConfig.pageReadCap
                    : _ownDmInboxAuthoritativeTimeout,
                silentRelayTimeout: forHistory
                    ? DmHistoryDrainConfig.pageSilenceBound
                    : null,
              ),
            ),
          ),
        if (advertisedRelay != null)
          _observedLeg(
            () => runWithNostrQueryPriority(
              inboxPriority,
              () => _nostrClient.queryEventsDetailed(
                filter,
                useCache: false,
                tempRelays: [advertisedRelay],
                relayTypes: const [RelayType.temp],
                requireAllRelaysSettled: true,
                timeout: _ownDmInboxAuthoritativeTimeout,
              ),
            ),
          ),
      ];
      final legs = await Future.wait(queryFutures).timeout(budget);
      final results = [for (final leg in legs) leg.read];
      final events = [for (final result in results) ...result.events];
      // The advertised leg, when asked, is queued last.
      final advertisedEvents = advertisedRelay == null
          ? null
          : results.last.events;
      // Computed here but applied ONLY at the two exits below where nothing
      // matching came back. A read that DID return the list stays `found` even
      // when some relay never settled: the list is in hand, and RC3's job is
      // not to publish over it. Checking the flags before `events` — as the
      // obvious form of this fix does — would discard a real answer from a
      // relay that settled before another relay timed out.
      final _OwnDmInboxState absentOrFailed;
      String? inconclusiveReason;
      // NOT gated on [requireAuthoritative], so the send path can tell an
      // unreadable inbox from an absent one at no extra round trip and no
      // settle wait — #8220's decision to keep the strict read off the send
      // path is untouched (#7317).
      //
      // But the two modes do NOT produce the same flags, and treating a fast
      // read's `absent` as conclusive is a real defect rather than a
      // conservative approximation. `Nostr.queryEventsDetailed` composes
      // `timedOut` with `requireAllRelaysSettled` in the expression itself,
      // and more importantly the two modes complete at different moments: a
      // relay that stays connected and never sends a terminal frame is skipped
      // after the settle window for a fast caller, which still reports
      // `timedOut: false`. So a silent relay reaches here as an ordinary empty
      // answer and is classified `absent`. Only a full-settlement caller sees
      // that as `failed`. Callers that merely route to the default pool can
      // live with the guess; callers that latch something permanent must make
      // their own strict read — see [_drainOwnInboxRelays].
      final noRelayAnswered = results.any((result) => result.noRelays);
      final unsettledLegs = [
        for (final leg in legs)
          if (leg.read.timedOut) leg,
      ];
      if (noRelayAnswered || unsettledLegs.isNotEmpty) {
        absentOrFailed = _OwnDmInboxState.failed;
        // `noRelays` first: an offline device sets both flags, and reporting
        // that as a timeout misreads it. A skipped leg is still inconclusive
        // — nothing was read — so it holds the send exactly as an unsettled
        // relay does (#7317); only the log line tells them apart.
        inconclusiveReason = noRelayAnswered
            ? 'no relay took the REQ'
            : {
                for (final leg in unsettledLegs)
                  _unsettledLegReason(leg.skippedReason),
              }.join('; ');
      } else {
        absentOrFailed = _OwnDmInboxState.absent;
      }

      // Four callers reach this, and they act on it differently, so the line
      // has to say which one is speaking: RC3 is about to replace the list it
      // read, history restore is about to record what it covered, the send
      // path is about to route a gift wrap by it, and the own memo routes the
      // live subscription and the self-copy by it. Only RC3 passes
      // [advertisedRelay].
      void logInconclusiveRead() {
        final reason = inconclusiveReason;
        if (reason == null) return;
        final who = isRecipient ? 'Recipient' : 'Own';
        final consequence = switch ((
          requireAuthoritative,
          isRecipient,
          advertisedRelay != null,
        )) {
          (true, _, true) =>
            'not publishing over a list we could not read; will retry',
          (true, _, false) =>
            'history restore will not treat the inbox as read; will retry',
          (false, true, _) =>
            'routing to the default pool, and NOT scoring the publish as '
                'delivered (#7317)',
          (false, false, _) =>
            'the live subscription and self-copy use the default pool for now',
        };
        Log.warning(
          '$who kind-10050 lookup for ${pubkeyForLogs(pubkey)} was '
          'inconclusive ($reason) — $consequence',
          category: LogCategory.system,
        );
      }

      final matchingEvents = [
        for (final event in events)
          if (event.kind == EventKind.dmRelaysList && event.pubkey == pubkey)
            event,
      ];
      if (matchingEvents.isEmpty) {
        final relayLists = [
          for (final event in events)
            if (isRecipient &&
                event.kind == EventKind.relayListMetadata &&
                event.pubkey == pubkey)
              event,
        ];
        if (relayLists.length < events.length) {
          Log.warning(
            'Ignoring off-filter DM inbox relay response for '
            '${pubkeyForLogs(pubkey)}',
            category: LogCategory.system,
          );
        }
        // The write relays are asked even when an earlier leg did not settle:
        // a list found there is the answer whatever that leg would have said.
        // Anything short of finding one keeps the earlier verdict, so an
        // inconclusive read never becomes `absent` this way.
        if (isRecipient &&
            (absentOrFailed == _OwnDmInboxState.absent ||
                relayLists.isNotEmpty)) {
          final fromWriteRelays = await _queryRecipientWriteRelays(
            pubkey,
            relayLists,
            budget: inboxResolutionBudget - elapsed.elapsed,
          );
          if (absentOrFailed == _OwnDmInboxState.absent ||
              fromWriteRelays.state == _OwnDmInboxState.found) {
            return fromWriteRelays;
          }
        }
        logInconclusiveRead();
        return (
          state: absentOrFailed,
          relays: null,
          advertisedMissing: null,
          list: null,
        );
      }
      // Newest wins for a replaceable event served from multiple relays.
      matchingEvents.sort(_compareInboxLists);
      final inbox = _classifyInboxList(matchingEvents.first, pubkey, source);
      final relays = inbox.relays;
      if (relays == null) {
        return (
          state: inbox.state,
          relays: null,
          advertisedMissing: null,
          list: matchingEvents.first,
        );
      }
      final advertisedServesList =
          advertisedEvents == null ||
          advertisedEvents.any(
            (event) =>
                event.kind == EventKind.dmRelaysList && event.pubkey == pubkey,
          );
      return (
        state: _OwnDmInboxState.found,
        relays: relays,
        advertisedMissing: advertisedServesList ? null : matchingEvents.first,
        list: matchingEvents.first,
      );
    } on TimeoutException {
      // Deliberately `failed`, never `absent`. NIP-17 says an absent kind-10050
      // means the user "is not ready to receive messages"; a read we abandoned
      // says nothing about them. Collapsing the two is #7317, and routing a
      // new timeout into `absent` would make that defect more reachable.
      // The detailed result preserves that distinction for every caller.
      Log.warning(
        'DM inbox resolution for ${pubkeyForLogs(pubkey)} exceeded '
        '${budget.inMilliseconds}ms; treating as unread',
        category: LogCategory.system,
      );
      return (
        state: _OwnDmInboxState.failed,
        relays: null,
        advertisedMissing: null,
        list: null,
      );
    } on Object catch (e) {
      Log.warning(
        'Failed to resolve DM inbox relays for ${pubkeyForLogs(pubkey)}: $e',
        category: LogCategory.system,
      );
      return (
        state: _OwnDmInboxState.failed,
        relays: null,
        advertisedMissing: null,
        list: null,
      );
    }
  }

  /// Orders replaceable inbox lists newest first, with NIP-01's lower event ID
  /// winning when two signed lists share a timestamp.
  static int _compareInboxLists(Event a, Event b) {
    final timestampOrder = b.createdAt.compareTo(a.createdAt);
    return timestampOrder != 0 ? timestampOrder : a.id.compareTo(b.id);
  }

  /// Reads one kind-10050 into the relays a gift wrap may be routed to.
  ///
  /// A list with no relay tags advertises no inbox, so it is `absent`. A
  /// counterparty's list whose every relay this device refuses to dial is
  /// `failed`: they do have an inbox, we will not route to it, and a
  /// fallback-pool `OK` must not be scored as delivery there (#7317).
  ({_OwnDmInboxState state, List<String>? relays}) _classifyInboxList(
    Event list,
    String pubkey,
    _DmRelayListSource source,
  ) {
    final advertised = _advertisedInboxRelays(list);
    final relays = _admitDmRelays(advertised, pubkey, source);
    if (relays.isNotEmpty) {
      return (state: _OwnDmInboxState.found, relays: relays);
    }
    if (advertised.isEmpty || source != _DmRelayListSource.remote) {
      return (state: _OwnDmInboxState.absent, relays: null);
    }
    Log.warning(
      'Recipient kind-10050 for ${pubkeyForLogs(pubkey)} names only relays '
      'this device will not dial — treating the inbox as unreadable, NOT '
      'scoring a fallback-pool publish as delivered (#7317)',
      category: LogCategory.system,
    );
    return (state: _OwnDmInboxState.failed, relays: null);
  }

  /// A kind-10050 names its inbox relays with `relay` tags. Some clients
  /// use `r` instead, which also denotes an inbox relay in this event kind.
  static List<String> _advertisedInboxRelays(Event list) => [
    for (final tag in list.tags)
      if (tag.length >= 2 &&
          (tag[0] == 'relay' || tag[0] == 'r') &&
          tag[1].isNotEmpty)
        tag[1],
  ];

  /// Runs one kind-10050 lookup leg, keeping why the client skipped it when
  /// it did.
  ///
  /// A leg the client skipped without asking any relay — no query slot
  /// reached it in time — reports `timedOut` just as one a relay left
  /// unsettled does, so this is what tells the two apart (#10004).
  Future<({T read, String? skippedReason})> _observedLeg<T>(
    Future<T> Function() read,
  ) async {
    String? skippedReason;
    final result = await NostrClient.observeSkippedReads(
      read,
      onSkipped: (reason) => skippedReason = reason,
    );
    return (read: result, skippedReason: skippedReason);
  }

  /// The [relays] this build's relay lock admits. Any it refuses are logged
  /// for [pubkey]'s inbox lookup, so a lookup that skipped them reads as
  /// such in a support log rather than as a recipient with no list (#10148).
  List<String> _relaysTheLockAdmits(
    Iterable<String> relays, {
    required String pubkey,
    required String leg,
    String lookup = 'Recipient',
  }) {
    final admitted = <String>[];
    final refused = <String>[];
    for (final relay in relays) {
      (_nostrClient.isRelayAllowed(relay) ? admitted : refused).add(relay);
    }
    if (refused.isNotEmpty) {
      Log.info(
        '$lookup kind-10050 lookup for ${pubkeyForLogs(pubkey)}: not asking '
        '$leg ${refused.join(', ')} — this build locks relays to its own host '
        '(#10148)',
        category: LogCategory.system,
      );
    }
    return admitted;
  }

  /// The [listed] relays not already asked by the pool or [alsoAsked], and
  /// admitted by this build's relay lock.
  List<String> _listedRelaysToAsk(
    List<String> listed, {
    required String pubkey,
    required List<String> alsoAsked,
    required String lookup,
  }) {
    final asked = {
      for (final url in [..._nostrClient.configuredRelays, ...alsoAsked])
        RelayAddrUtil.handle(url),
    };
    return _relaysTheLockAdmits(
      {
        for (final url in listed)
          if (!asked.contains(RelayAddrUtil.handle(url))) url,
      },
      pubkey: pubkey,
      leg: 'the relays its list names',
      lookup: lookup,
    );
  }

  /// Why a leg that did not settle was inconclusive, for the log line.
  static String _unsettledLegReason(String? skippedReason) =>
      skippedReason == null
      ? 'not every relay settled'
      : 'a read never left this device: $skippedReason';

  /// Reads a recipient's kind-10050 from their own NIP-65 write relays, once
  /// the pool and indexer legs returned no inbox list but did return the
  /// recipient's NIP-65 list.
  ///
  /// NIP-65: "When downloading events from a user, clients SHOULD use the
  /// write relays of that user." Without this leg, a list held only where its
  /// author writes reads as `absent`, and the default-pool `OK` that follows
  /// is scored as delivery to relays the recipient never reads (#7317).
  /// [relayLists] are the recipient's kind-10002 events the earlier legs
  /// returned; the newest wins. Relays the earlier legs already asked are
  /// skipped, and the rest must pass the same remote-relay policy as an inbox
  /// list and this build's relay lock.
  Future<_OwnDmInboxRead> _queryRecipientWriteRelays(
    String pubkey,
    List<Event> relayLists, {
    required Duration budget,
  }) async {
    const absent = (
      state: _OwnDmInboxState.absent,
      relays: null,
      advertisedMissing: null,
      list: null,
    );
    if (relayLists.isEmpty) return absent;
    final newest = relayLists.reduce(
      (a, b) => b.createdAt > a.createdAt ? b : a,
    );
    final writeRelays = admitRemoteSuppliedRelays(
      [
        for (final tag in newest.tags)
          // NIP-65: an `r` tag with no marker is both read and write.
          if (tag.length >= 2 &&
              tag[0] == 'r' &&
              tag[1].isNotEmpty &&
              (tag.length < 3 || tag[2] != 'read'))
            tag[1],
      ],
      cap: RelayListCaps.nip65,
    );
    final asked = {
      for (final url in [
        ..._nostrClient.configuredRelays,
        ..._dmInboxLookupRelays,
      ])
        RelayAddrUtil.handle(url),
    };
    // Relays the policy or this build's relay lock refuses, or the cap leaves
    // out, are skipped the same way on every retry in this environment, so
    // reading them as "unreadable" would turn a recipient with no inbox list
    // into a permanent send failure (#10148).
    final targets = _relaysTheLockAdmits(
      writeRelays.where((url) => !asked.contains(RelayAddrUtil.handle(url))),
      pubkey: pubkey,
      leg: 'their write relays',
    ).take(_dmInboxOutboxRelayCap).toList();
    if (targets.isEmpty) return absent;

    // Write relays are cold connections, measured at 3.7 s and 4.8 s on a
    // phone, so the leg gets whatever the resolution has left rather than a
    // short fixed bound. A send is optimistic, so the wait costs no visible
    // latency. An overrun reaches the caller's `TimeoutException` arm, which
    // classifies it as unreadable.
    final remaining = budget > Duration.zero ? budget : Duration.zero;
    final legTimeout = remaining > _dmInboxOutboxSettleMargin
        ? remaining - _dmInboxOutboxSettleMargin
        : Duration.zero;
    final leg = await _observedLeg(
      () => _nostrClient.queryEventsDetailed(
        [
          nostr_filter.Filter(
            authors: [pubkey],
            kinds: [EventKind.dmRelaysList],
            limit: 1,
          ),
        ],
        useCache: false,
        tempRelays: targets,
        relayTypes: const [RelayType.temp],
        requireAllRelaysSettled: true,
        timeout: legTimeout,
      ),
    ).timeout(remaining);
    final result = leg.read;
    final lists = [
      for (final event in result.events)
        if (event.kind == EventKind.dmRelaysList && event.pubkey == pubkey)
          event,
    ];
    if (lists.isNotEmpty) {
      lists.sort(_compareInboxLists);
      final inbox = _classifyInboxList(
        lists.first,
        pubkey,
        _DmRelayListSource.remote,
      );
      return (
        state: inbox.state,
        relays: inbox.relays,
        advertisedMissing: null,
        list: lists.first,
      );
    }
    if (result.noRelays || result.timedOut) {
      final reason = result.noRelays
          ? 'no relay took the REQ'
          : _unsettledLegReason(leg.skippedReason);
      Log.warning(
        'Recipient kind-10050 lookup for ${pubkeyForLogs(pubkey)} on their '
        'write relays was inconclusive ($reason) — routing to the default '
        'pool, and NOT scoring the publish as delivered (#7317)',
        category: LogCategory.system,
      );
      return (
        state: _OwnDmInboxState.failed,
        relays: null,
        advertisedMissing: null,
        list: null,
      );
    }
    return absent;
  }

  /// Publishes a minimal NIP-17 kind-10050 DM inbox relay list for the
  /// current user when they don't already advertise one, so compliant
  /// senders deliver gift-wrapped DMs to the relay where divine receives
  /// them (#4974, #7336).
  ///
  /// Without this, NIP-17 §Publishing makes a divine account undeliverable to
  /// any spec-following sender: "If such a list is not found that indicates
  /// the user is not ready to receive messages and clients shouldn't try."
  /// Absence is a positive signal of unreadiness, not "unknown, try the
  /// defaults" — and the sender sees nothing worth surfacing, so the divine
  /// user never learns a message was withheld.
  ///
  /// Published to [_dmInboxRelayUrl] plus [_dmInboxDiscoveryRelays]. The
  /// advertised relay and [_dmInboxTaggedRelays] are tagged as DM inboxes;
  /// discovery-only relays receive the event but are not advertised.
  ///
  /// Publish-when-absent: a kind-10050 the user advertised from any client is
  /// left untouched. The own-inbox lookup distinguishes `found` / `absent` /
  /// `failed`, so a transient relay failure (`failed`) NEVER triggers a
  /// publish that could overwrite a real list divine simply couldn't fetch —
  /// it retries next login.
  ///
  /// The lookup is its OWN authoritative read, not the shared session memo.
  /// The memo is tuned for the live read — cached, and satisfied by the first
  /// relay that answers — which is right for a caller that falls back to the
  /// default pool but not for one about to replace what it read. Sharing it
  /// was what made the guard above unreachable (#8212). The extra query is
  /// bounded: this method returns early once `dmRelayListPublished` is set,
  /// and it is never awaited by login.
  ///
  /// `DmSyncState.dmRelayListPublished` is set only when [_dmInboxRelayUrl]
  /// itself returns the list — never on a publish's `OK`, and never on another
  /// relay's copy. That relay answers `OK` once the event is queued, commits
  /// it minutes later, and can lose it in between (#8433), so an `OK` proves
  /// the relay took the event, not that anyone can read it. The session after
  /// a publish reads it back: the advertised relay's copy records the flag, a
  /// list only other relays serve is sent there unchanged, and `absent`
  /// publishes again. A rejection, or a slow/failed signer, records nothing
  /// and the next login retries — the publish never blocks login and
  /// self-heals.
  ///
  /// No-op when uninitialized, when no signer / sync state is wired, or when
  /// no valid advertised relay URL is configured.
  Future<void> ensureDmRelayListPublished() async {
    if (!isInitialized) return;
    final syncState = _syncState;
    final signer = _signer;
    final relayUrl = _dmInboxRelayUrl;
    if (syncState == null || signer == null) return;
    if (relayUrl == null || !isRelayUrlAllowed(relayUrl)) return;
    final pubkey = _userPubkey;
    // Session-identity token: bail after any await if an account switch /
    // logout (or other teardown) bumped it while we were in flight.
    final gen = _resetGeneration;
    try {
      if (syncState.dmRelayListPublished(pubkey)) return;

      // Its own authoritative read, NOT the shared session memo: this is the
      // one caller that replaces what it read. See #8212. It also asks the
      // relay it publishes to on its own: only that relay's copy is recorded,
      // and the pool may not contain it (#8433).
      final resolution = await _queryOwnDmInbox(
        pubkey,
        requireAuthoritative: true,
        source: _DmRelayListSource.selfAuthored,
        advertisedRelay: relayUrl,
      );
      if (_disposed || _resetGeneration != gen) return;
      if (resolution.state == _OwnDmInboxState.found) {
        final missing = resolution.advertisedMissing;
        if (missing != null) {
          // Only other relays serve it: send that same signed list to the
          // advertised relay, and record it once that relay serves it.
          await _resendDmRelayList(missing, relayUrl);
          return;
        }
        // Already advertising an inbox — never overwrite a richer list.
        // Record the flag so we stop re-checking every login.
        await syncState.markDmRelayListPublished(pubkey);
        return;
      }
      if (resolution.state == _OwnDmInboxState.failed) {
        // Outcome unknown: do NOT publish (could clobber an existing list)
        // and do NOT set the flag — retry on the next login.
        return;
      }
      // _OwnDmInboxState.absent — safe to self-advertise.

      final taggedRelays = <String>[
        relayUrl,
        ..._dmInboxTaggedRelays
            .where(_nostrClient.isRelayAllowed)
            .where((relay) => relay != relayUrl),
      ];
      final unsigned = Event(
        pubkey,
        EventKind.dmRelaysList,
        taggedRelays.map((relay) => <String>['relay', relay]).toList(),
        '',
      );

      final Event? signed;
      try {
        signed = await signer
            .signEvent(unsigned)
            .timeout(_dmRelayListSignTimeout);
      } on TimeoutException {
        Log.warning(
          'kind-10050 publish: signer timed out after '
          '${_dmRelayListSignTimeout.inSeconds}s — will retry next login',
          category: LogCategory.system,
        );
        return;
      }
      if (signed == null || signed.sig.isEmpty) return;
      if (_disposed || _resetGeneration != gen) return;

      // Publish to the advertised relay AND the discovery relays. An
      // env-locked build drops the latter in `NostrClient._allowedRelays`, so
      // a LOCAL run still targets only its own relay.
      final discoveryTargets = _dmInboxDiscoveryRelays
          .where(_nostrClient.isRelayAllowed)
          .toList();
      final outcome = await _nostrClient.publishEventAwaitOk(
        signed,
        targetRelays: <String>[relayUrl, ...discoveryTargets],
      );
      if (_disposed || _resetGeneration != gen) return;
      // The advertised relay's `OK` only decides which line is logged (#8433).
      if (!outcome.acceptedBy.contains(relayUrl)) {
        Log.warning(
          'kind-10050 publish: $relayUrl did not accept '
          '(${_relayVerdictForLog(outcome, relayUrl)}) — '
          'will retry next login',
          category: LogCategory.system,
        );
        return;
      }
      for (final url in discoveryTargets) {
        if (outcome.acceptedBy.contains(url)) continue;
        // Best-effort by design: discoverability only. Logged so a relay
        // changing its kind policy is visible in a bug report, never retried.
        Log.warning(
          'kind-10050 discovery publish to $url did not land '
          '(${_relayVerdictForLog(outcome, url)}) — '
          'not retried',
          category: LogCategory.system,
        );
      }

      // The event id is the anchor: a relay serves only the newest revision of
      // a replaceable kind for a coordinate query, so an id is the one handle
      // that still reaches an earlier one. Logged whole.
      Log.info(
        'Published kind-10050 DM inbox relay list for ${pubkeyForLogs(pubkey)} '
        '-> $relayUrl (event ${signed.id}); recorded once $relayUrl serves it',
        category: LogCategory.system,
      );
    } on Object catch (e, stackTrace) {
      Log.error(
        'kind-10050 publish failed: $e — will retry next login',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Sends [list], the user's own signed kind-10050 found only on other
  /// relays, to [relayUrl] unchanged — nothing is re-signed or published over.
  /// Nothing is recorded either: the next session records it once [relayUrl]
  /// returns it (#8433).
  Future<void> _resendDmRelayList(Event list, String relayUrl) async {
    final outcome = await _nostrClient.publishEventAwaitOk(
      list,
      targetRelays: [relayUrl],
    );
    if (!outcome.acceptedBy.contains(relayUrl)) {
      Log.warning(
        'kind-10050 re-send to $relayUrl did not land '
        '(${_relayVerdictForLog(outcome, relayUrl)}) — '
        'will retry next login',
        category: LogCategory.system,
      );
      return;
    }
    Log.info(
      'Re-sent kind-10050 DM inbox relay list for '
      '${pubkeyForLogs(list.pubkey)} -> $relayUrl (event ${list.id}), which '
      'did not serve it; recorded once it does',
      category: LogCategory.system,
    );
  }

  /// Upserts a conversation for a LIVE outgoing send and marks it read in
  /// the same transaction as the caller. Sending a message implies the
  /// thread is read, except in an [_isNoticeThread].
  ///
  /// MUST be called from within a [ConversationsDao.runInTransaction] block
  /// so the upsert and the read flip stay atomic with the message insert.
  ///
  /// Scoped to live sends ONLY. The history-drain / ingest paths
  /// ([_persistDecryptedGiftWrap], NIP-04 ingest) MUST NOT call this — they
  /// pass an `isRead` of their own to [ConversationsDao.upsertConversation]
  /// directly, so re-ingesting our own historical sent wraps during a
  /// reinstall drain does not mark threads read.
  ///
  /// Read state is flipped via an explicit [ConversationsDao.markAsRead]
  /// rather than the upsert's `isRead` argument: the `isRead` conflict gate
  /// only writes when the incoming event is strictly newer, so a send that
  /// lands in the same epoch-second as the last received message (NIP-17
  /// timestamps are seconds) would otherwise leave the thread unread.
  Future<void> _upsertSentConversationAndMarkRead({
    required String id,
    required String participantPubkeys,
    required bool isGroup,
    required int createdAt,
    required int lastMessageTimestamp,
    required String lastMessageSenderPubkey,
    String? lastMessageContent,
    String? lastMessageId,
    String? ownerPubkey,
    String? dmProtocol,
    String? subject,
  }) async {
    final isNoticeThread = isRemovalProtectedParticipants(
      (jsonDecode(participantPubkeys) as List<dynamic>).cast<String>(),
    );
    final noticeRow = isNoticeThread
        ? await _conversationsDao.getConversation(id, ownerPubkey: ownerPubkey)
        : null;
    await _conversationsDao.upsertConversation(
      id: id,
      participantPubkeys: participantPubkeys,
      isGroup: isGroup,
      createdAt: createdAt,
      lastMessageId: lastMessageId,
      lastMessageContent: lastMessageContent,
      lastMessageTimestamp: lastMessageTimestamp,
      lastMessageSenderPubkey: lastMessageSenderPubkey,
      isRead: noticeRow?.isRead ?? true,
      currentUserHasSent: true,
      ownerPubkey: ownerPubkey,
      dmProtocol: dmProtocol,
      subject: subject,
      ignoreOwnMessages: isNoticeThread,
    );
    if (isNoticeThread) return;
    await _conversationsDao.markAsRead(id, ownerPubkey: ownerPubkey);
  }

  /// Whether [row] is a thread the removal policy protects.
  ///
  /// There only the read cursor says whether the notices were seen (#12038).
  /// Reports and shared videos are sent into it from anywhere in the app, so a
  /// message of the user's own proves nothing, unless they typed it on another
  /// device. A thread that is open marks itself read.
  bool _isNoticeThread(ConversationRow? row) =>
      row != null && isRemovalProtected(_conversationFromRow(row));

  bool _holdsUnreadNotice(ConversationRow? row) =>
      row != null && !row.isRead && _isNoticeThread(row);

  /// Whether [rumor], one of the user's own, was sent without opening the
  /// thread: a report, or a shared video.
  static bool _isSentFromOutsideThread(Event rumor) =>
      rumor.tags.any((tag) => tag.isNotEmpty && tag.first == _reportTypeTag) ||
      DmSharedVideoCitation.parse(rumor.tags) != null;

  /// Brings the read state of an [_isNoticeThread] in line with a message that
  /// was just stored in it, in whatever order the messages arrive.
  Future<void> _settleNoticeThread(
    String conversationId, {
    required List<String> participants,
    required String ownerPubkey,
    required int messageAt,
    required bool isSentByMe,
    required bool isTyped,
  }) async {
    if (!isRemovalProtectedParticipants(participants)) return;
    if (!isSentByMe) {
      await _conversationsDao.markUnreadPastCursor(
        conversationId,
        messageAt,
        ownerPubkey: ownerPubkey,
      );
    } else if (isTyped) {
      await _conversationsDao.applyReadCursor(
        conversationId,
        messageAt,
        ownerPubkey: ownerPubkey,
        ignoreOwnMessages: true,
      );
    }
  }

  /// The name to store on [conversationId] once a message carrying
  /// [messageSubject] is stored in it: the newest name among its stored
  /// messages (NIP-17), so a rename that arrives late does not replace a newer
  /// one.
  ///
  /// Callers skip it for a message that names nothing, which leaves the
  /// conversation's name alone: an `await` here would move every other
  /// message's storing by a turn of the event loop.
  Future<String> _roomSubjectAfterStoring({
    required String conversationId,
    required String ownerPubkey,
    required String messageSubject,
  }) async {
    final newest = await _directMessagesDao.newestSubject(
      conversationId: conversationId,
      ownerPubkey: ownerPubkey,
    );
    return newest ?? messageSubject;
  }

  /// Make a conversation with a queued first send visible in the inbox,
  /// including before a background send has received relay confirmation.
  /// Creates the `dm_conversations` row only when none exists —
  /// without this, the first-ever message of a new thread composed offline
  /// (or otherwise hard-failed) leaves no conversation row at all, so the
  /// thread is invisible in the inbox and the user cannot find the failed
  /// bubble to retry or delete it. Established threads are left untouched.
  /// Non-throwing: visibility is best-effort on an already-failing path.
  ///
  /// A group the user left while the send was out, which the send therefore
  /// did not rejoin, stays left: listed again, it would hear nothing from its
  /// members (#10150), and the leave took the queued send with it. Counted by
  /// [participants], as the send's rejoin is: a group send to one member is a
  /// one-to-one, which reopens on any newer message.
  ///
  /// The row previews the queued message as its send will store it: rumor id
  /// [messageId], dated [messageCreatedAt]. A row dated when it was made would
  /// be later than the message, and the send's own upsert, which only writes a
  /// newer preview, could then never put the message's id on it.
  Future<void> _ensureConversationVisibleAfterSendFailure({
    required String conversationId,
    required List<String> participants,
    required bool isGroup,
    required String content,
    required String messageId,
    required int messageCreatedAt,
    String? ownerPubkey,
    int? expectedGeneration,
  }) async {
    final owner = ownerPubkey ?? _userPubkey;
    final generation = expectedGeneration ?? _resetGeneration;
    bool isCurrent() =>
        !_disposed && _resetGeneration == generation && _userPubkey == owner;
    if (!isCurrent()) return;
    try {
      final existing = await _conversationsDao.getConversation(
        conversationId,
        ownerPubkey: owner,
      );
      if (!isCurrent() || existing != null) return;
      if (participants.length > 2 &&
          await _isLeftConversation(conversationId)) {
        Log.debug(
          'Not surfacing group $conversationId after a failed send: the '
          'user left it while the send was out',
          category: LogCategory.system,
        );
        return;
      }
      if (!isCurrent()) return;
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      await _conversationsDao.runInTransaction(() async {
        if (!isCurrent()) return;
        await _upsertSentConversationAndMarkRead(
          id: conversationId,
          participantPubkeys: jsonEncode(participants),
          isGroup: isGroup,
          createdAt: now,
          lastMessageId: messageId,
          lastMessageContent: content,
          lastMessageTimestamp: messageCreatedAt,
          lastMessageSenderPubkey: owner,
          ownerPubkey: owner,
        );
      });
    } on Object catch (e) {
      Log.warning(
        'Failed to surface conversation $conversationId after send failure: '
        '$e',
        category: LogCategory.system,
      );
    }
  }

  /// Refuses a rumor the NIP-17 double encryption cannot carry, or `null` when
  /// it fits.
  ///
  /// The NIP-44 plaintext is `jsonEncode(rumor)`, so tags count as much as the
  /// body — which is why this measures the rumor rather than the message text.
  /// The rumor ceiling is invariant in the tag set where a content ceiling is
  /// not, so one number covers a 1:1 send, a group fan-out and a reply alike.
  ///
  /// Callers invoke this BEFORE enqueuing, because NIP-44's throw is
  /// deterministic — the same rumor fails identically every time — and a
  /// hard-failed row is re-driven by `OutgoingDmRetryService.sweep()` on every
  /// foreground and reconnect, so a parked row would spend the whole retry
  /// budget on work that cannot succeed.
  ///
  /// Returns rather than throws so a caller that loops over recipients — such
  /// as `CollaboratorInviteService.sendInvites` — is not aborted mid-fan-out.
  NIP17SendResult? _refuseIfOversized(Event rumor) {
    final rumorBytes = dmRumorBytes(rumor);
    if (rumorBytes <= maxDmRumorBytes) return null;
    Log.info(
      'DM refused: rumor serializes to $rumorBytes bytes, over the '
      '$maxDmRumorBytes-byte limit',
      category: LogCategory.system,
    );
    return NIP17SendResult.tooLong(
      'message is too large to send: the rumor is $rumorBytes bytes, over '
      'the $maxDmRumorBytes-byte limit',
    );
  }

  /// The typing-signal marker for one outgoing rumor to [recipients].
  ///
  /// Decided once per rumor, when the rumor is built: a stored rumor is
  /// replayed byte for byte, so a later change of the preference never
  /// rewrites it.
  List<List<String>> _typingMarkerTags(
    String owner,
    Iterable<String> recipients,
  ) => dmSignalsMarkerTags(
    policy: _typingPolicy,
    ownerPubkey: owner.toLowerCase(),
    recipientPubkeys: recipients.map((pubkey) => pubkey.toLowerCase()),
  );

  /// Prepares an outgoing rumor and its durable row without writing or
  /// publishing. Batch shares collect these before committing any of them.
  Future<_SendPreparation> _prepareSend({
    required String owner,
    required int generation,
    required String recipientPubkey,
    required String content,
    String? replyToId,
    String? idempotencyKey,
    int? createdAt,
    List<List<String>> additionalTags = const [],
    bool skipNip04Fallback = false,
    bool isVideoShare = false,
  }) async {
    final messageService = _messageService!;
    const abandoned = (
      refusal: NIP17SendResult.failure(
        'account changed before send was queued',
      ),
      send: null,
    );
    validatePubkey(recipientPubkey);
    // A note to self is keyed `[me, me]` in the owner's spelling, as the
    // receive path keys it, so every device files it in the same thread
    // whatever letter case the recipient was given in.
    final recipient = pubkeysEqual(recipientPubkey, owner)
        ? owner
        : recipientPubkey;
    if (content.trim().isEmpty) {
      throw ArgumentError.value(content, 'content', 'must not be empty');
    }

    // Send gate (#176): block before building or enqueuing a doomed intent.
    // NIP17MessageService.sendRumor is the authoritative choke point (it also
    // covers the drain replay); this earlier check avoids storing a queue row
    // that would only ever re-fail the gate.
    final shareRefusal = _shareRefusal(isVideoShare, recipient);
    if (shareRefusal != null) return (refusal: shareRefusal, send: null);
    final permitted = await messageService.canSendTo(recipient);
    if (_ingestSessionEnded(owner, generation)) return abandoned;
    if (!permitted) {
      return (
        refusal: const NIP17SendResult.blocked(
          'blocked: recipient not permitted by send policy',
        ),
        send: null,
      );
    }

    // No ticket on an idempotent send: a replay must rebuild the same rumor
    // id, and a newer ticket minted in between would change it. Those sends
    // go to Divine service accounts, which never need one. Skipped outright
    // without a ticket store, so no await is added.
    final ticket = _pushTickets == null || idempotencyKey != null
        ? null
        : await _pushTicketFor(owner, recipientPubkey, generation);
    if (_ingestSessionEnded(owner, generation)) return abandoned;
    final rumorTags = <List<String>>[
      ...additionalTags,
      if (replyToId != null) ['e', replyToId],
      if (ticket != null && ticket.valid())
        _pushTickets!.ticketTag(ticket.ticket),
    ];
    final participants = [owner, recipient]..sort();
    final conversationId = computeConversationId(participants);

    // Durable, collision-proof identity for this send, minted BEFORE the
    // rumor is built — the 1:1 counterpart of the token [sendGroupMessage]
    // mints, for the same reason. A rumor's event id is
    // sha256([0, pubkey, created_at(seconds), kind, tags, content]) with no
    // nonce, so two sends of byte-identical text to the same recipient in the
    // SAME Unix second would otherwise build byte-identical rumors, and every
    // layer below keys on that id: the queue row PK (`OutgoingDm.id`, enqueued
    // with insertOrIgnore), the local message PK (likewise insertOrIgnore),
    // and — beyond this device — the RECIPIENT's own rumor-id dedup. The
    // second send would report success while vanishing from the queue, from
    // local history, and from the recipient, leaving no failure status and
    // nothing for the retry sweep to re-drive.
    //
    // The token is injected into the rumor as the same client-internal `batch`
    // tag the group path uses, so both paths stay symmetric and the ingest
    // side needs no new case. It rides inside the encrypted gift-wrapped rumor
    // (only the recipient and the sender's own self-wrap ever decrypt it) and
    // is independent secure random, so it discloses nothing. See #7326.
    final sendBatchId = idempotencyKey ?? _newSendBatchId();

    // Build the rumor up front so the queue row PK matches the rumor id
    // the relay will see — receiver-side gift-wrap dedup keys on this id
    // and a re-mint between enqueue and publish would defeat it.
    //
    // The batch tag is deliberately NOT part of [rumorTags]: that list is what
    // the happy path persists as the local row's `tagsJson`, and the group path
    // likewise keeps its wire-only token out of the happy-path persisted tags.
    // Recovery reconstructs `tagsJson` from the full stored rumor instead.
    //
    // The typing marker is wire-only like the batch tag, and is left off an
    // idempotent send, whose replay must rebuild the same rumor id.
    final rumor = messageService.buildRumor(
      recipientPubkey: recipient,
      content: content,
      createdAt: createdAt,
      additionalTags: [
        ...rumorTags,
        if (idempotencyKey == null) ..._typingMarkerTags(owner, [recipient]),
        [_sendBatchTagKey, sendBatchId],
      ],
    );

    final oversized = _refuseIfOversized(rumor);
    if (oversized != null) {
      return (
        refusal: oversized,
        send: null,
      );
    }

    return (
      refusal: null,
      send: (
        row: OutgoingDm(
          id: rumor.id,
          conversationId: conversationId,
          recipientPubkey: recipient,
          content: content,
          createdAt: rumor.createdAt,
          rumorEventJson: jsonEncode(rumor.toJson()),
          messageKind: rumor.kind,
          replyToId: replyToId,
          recipientWrapStatus: OutgoingWrapStatus.pending,
          selfWrapStatus: OutgoingWrapStatus.pending,
          queuedAt: DateTime.now(),
          ownerPubkey: owner,
          sendBatchId: sendBatchId,
          environment: _environment,
          skipNip04Fallback: skipNip04Fallback,
          isVideoShare: isVideoShare,
        ),
        rumor: rumor,
        rumorTags: rumorTags,
        participants: participants,
      ),
    );
  }

  Future<_SendPreparation> _prepareAndEnqueueSend({
    required String recipientPubkey,
    required String content,
    String? replyToId,
    String? idempotencyKey,
    int? createdAt,
    List<List<String>> additionalTags = const [],
    bool skipNip04Fallback = false,
  }) async {
    _assertInitialized();
    final owner = _userPubkey;
    final generation = _resetGeneration;
    final prep = await _prepareSend(
      owner: owner,
      generation: generation,
      recipientPubkey: recipientPubkey,
      content: content,
      replyToId: replyToId,
      idempotencyKey: idempotencyKey,
      createdAt: createdAt,
      additionalTags: additionalTags,
      skipNip04Fallback: skipNip04Fallback,
    );
    if (_ingestSessionEnded(owner, generation)) {
      return (
        refusal: const NIP17SendResult.failure(
          'account changed before send was queued',
        ),
        send: null,
      );
    }
    final send = prep.send;
    if (send != null) await _outgoingDmsDao?.enqueue(send.row);
    return prep;
  }

  /// Enqueues a NIP-17 DM durably WITHOUT publishing it, returning the parked
  /// rumor id so a caller can await only the fast local write and drive
  /// delivery afterward (via [recoverFullSend] or the retry sweep). The
  /// optimistic counterpart of [sendMessage]. #8053.
  ///
  /// Retry a returned rumor with [recoverFullSend]. For replayable durable
  /// intents, pass both [idempotencyKey] and [createdAt] (Unix seconds) with
  /// identical content, recipient, and tags on every call. This reproduces the
  /// same rumor across restarts. Omitting them creates a new message each time.
  @useResult
  Future<EnqueueSendResult> enqueueSend({
    required String recipientPubkey,
    required String content,
    String? replyToId,
    String? idempotencyKey,
    int? createdAt,
    List<List<String>> additionalTags = const [],
  }) async {
    if (_outgoingDmsDao == null) {
      throw StateError('enqueueSend requires a durable outgoing queue');
    }
    if ((idempotencyKey == null) != (createdAt == null)) {
      throw ArgumentError(
        'An idempotent send needs both its key and timestamp',
      );
    }
    final prep = await _prepareAndEnqueueSend(
      recipientPubkey: recipientPubkey,
      content: content,
      replyToId: replyToId,
      idempotencyKey: idempotencyKey,
      createdAt: createdAt,
      additionalTags: additionalTags,
    );
    final refusal = prep.refusal;
    if (refusal != null) {
      final message = refusal.error ?? 'send refused';
      if (refusal.blocked) return EnqueueSendResult.blocked(message);
      if (refusal.tooLong) return EnqueueSendResult.tooLong(message);
      return EnqueueSendResult.refused(message);
    }
    return EnqueueSendResult.enqueued(prep.send!.row.id);
  }

  /// Send a text message to a 1:1 conversation.
  ///
  /// Throws [StateError] if the repository has not been initialized.
  /// Throws [ArgumentError] if [recipientPubkey] is not a 64-character
  /// hex string or if [content] is empty.
  ///
  /// Returns a failure result, publishing nothing, when [recipientPubkey] is
  /// the sender — see the refusal below.
  ///
  /// Returns [NIP17SendResult.tooLong], publishing nothing and leaving no
  /// queue row, when the built rumor exceeds [maxDmRumorBytes].
  ///
  /// When an [OutgoingDmsDao] is injected, the send goes through the
  /// durable queue: build the rumor, enqueue a `pending`/`pending` row
  /// keyed by the rumor's id, publish, then transition the queue row
  /// by wrap outcome:
  ///
  /// - Full NIP-17 delivery (`selfWrapPublished == true`): delete the
  ///   queue row in the same transaction that inserts `direct_messages`.
  /// - Partial delivery (`selfWrapPublished == false`): keep the row,
  ///   mark the recipient wrap `sent`, and mark the self-wrap `failed`
  ///   so only the missing self-wrap is retried later.
  /// - Recipient publish failure: mark both wraps `failed` and leave
  ///   the row queued for replay.
  ///
  /// With [backgroundDelivery] and a durable queue, returns a pending handle
  /// after local persistence and starts delivery independently of the caller.
  /// Without a queue, retains awaited delivery so no intent is lost.
  ///
  /// A [recoverFullSend] for the same rumor issued before this call returns
  /// joins this attempt rather than publishing again.
  ///
  /// [createdAt] dates the message, in Unix seconds; it is now when null. A
  /// caller sending several messages at once dates them apart, so every
  /// device orders them as they were sent rather than settling a shared
  /// second by event id.
  @useResult
  Future<NIP17SendResult> sendMessage({
    required String recipientPubkey,
    required String content,
    String? replyToId,
    List<List<String>> additionalTags = const [],
    bool skipNip04Fallback = false,
    bool backgroundDelivery = false,
    int? createdAt,
  }) async {
    final generation = _resetGeneration;
    final prep = await _prepareAndEnqueueSend(
      recipientPubkey: recipientPubkey,
      content: content,
      replyToId: replyToId,
      createdAt: createdAt,
      additionalTags: additionalTags,
      skipNip04Fallback: skipNip04Fallback,
    );
    final refusal = prep.refusal;
    if (refusal != null) return refusal;
    return _deliverPreparedSend(
      prep.send!,
      generation: generation,
      backgroundDelivery: backgroundDelivery,
    );
  }

  Future<NIP17SendResult> _deliverPreparedSend(
    _PreparedSend prep, {
    required int generation,
    required bool backgroundDelivery,
  }) async {
    final rumor = prep.rumor;
    final row = prep.row;

    // Register the attempt under the per-rumor recovery key, as the group
    // send does for each member (#8627): a Retry or sweep recoverFullSend
    // that lands while this send is in flight JOINS it instead of publishing
    // a second recipient wrap of the same rumor (#10005).
    //
    // The key spans finalization, as the group send's keys do. A joiner must
    // receive an outcome the owner has already recorded against the row (see
    // [_joinOrStartRecovery]), and releasing the key before the row is
    // finalized would let a retry republish a row whose attempt has already
    // ended. The rumor carries a freshly minted batch token, so no recovery
    // can hold this key first: the closure always runs here, and this call
    // always owns the finalization.
    if (backgroundDelivery && _outgoingDmsDao != null) {
      await _ensureConversationVisibleAfterSendFailure(
        conversationId: row.conversationId,
        participants: prep.participants,
        isGroup: false,
        content: row.content,
        messageId: rumor.id,
        messageCreatedAt: rumor.createdAt,
        ownerPubkey: rumor.pubkey,
        expectedGeneration: generation,
      );
    }
    final previousDelivery = backgroundDelivery && _outgoingDmsDao != null
        ? _backgroundDeliveryTail
        : null;
    final delivery = _joinOrStartRecovery('full:${rumor.id}', () async {
      if (previousDelivery != null) await previousDelivery;
      if (_disposed || _resetGeneration != generation) {
        return _queuedForDelivery(rumor.id);
      }
      _setOriginalSendInFlight(rumor.id, inFlight: true);
      try {
        return await _publishPreparedSend(
          rumor: rumor,
          conversationId: row.conversationId,
          sendBatchId: row.sendBatchId!,
          rumorTags: prep.rumorTags,
          participants: prep.participants,
          recipientPubkey: row.recipientPubkey,
          content: row.content,
          replyToId: row.replyToId,
          skipNip04Fallback: row.skipNip04Fallback,
          isVideoShare: row.isVideoShare,
          generation: generation,
          checkCancelledBeforePublish: backgroundDelivery,
        );
      } finally {
        _setOriginalSendInFlight(rumor.id, inFlight: false);
      }
    });
    if (backgroundDelivery && _outgoingDmsDao != null) {
      _continueDelivery(delivery, [rumor.id], generation);
      return _queuedForDelivery(rumor.id);
    }
    return delivery;
  }

  /// A locally accepted intent, never a claim of relay delivery.
  NIP17SendResult _queuedForDelivery(String id) => NIP17SendResult.failure(
    'Message queued for delivery',
    retryablePending: true,
    queuedRumorId: id,
  );

  /// Owns the transport after the composer has returned. A durable row and
  /// stable rumor remain available to the retry service across restarts.
  Future<void> _backgroundDeliveryTail = Future<void>.value();

  /// Runs [delivery] behind earlier background deliveries. [onSettled] runs
  /// once it settles; after a throw, only once the failed rows are recorded.
  void _continueDelivery<T>(
    Future<T> delivery,
    List<String> queueIds,
    int generation, {
    void Function(T? result, Object? error)? onSettled,
  }) {
    // Queue writes remain fast even when a previous transport is slow.
    // Serialize initial transports to avoid a multi-share relay/signing burst.
    _backgroundDeliveryTail = () async {
      T? result;
      Object? failure;
      try {
        result = await delivery;
      } on Object catch (error, stackTrace) {
        failure = error;
        Log.error(
          'Background DM delivery failed; durable messages remain queued',
          category: LogCategory.system,
          error: error,
          stackTrace: stackTrace,
        );
        _errorReporter?.call(
          error,
          stackTrace,
          site: DmRepositoryReportableSites.backgroundDeliveryUnexpectedThrow,
        );
        if (_disposed || _resetGeneration != generation) return;
        final dao = _outgoingDmsDao;
        if (dao == null) return;
        for (final id in queueIds) {
          await _finalizeAfterRecipientFailure(
            outgoingDao: dao,
            rumorId: id,
            errorMessage: 'Background delivery failed: $error',
          );
        }
      } finally {
        onSettled?.call(result, failure);
        _notifyRetryableWork();
      }
    }();
  }

  /// Publishes a rumor [sendMessage] has built and enqueued, then finalizes
  /// its queue row by outcome. Runs under the rumor's recovery key.
  Future<NIP17SendResult> _publishPreparedSend({
    required Event rumor,
    required String conversationId,
    required String sendBatchId,
    required List<List<String>> rumorTags,
    required List<String> participants,
    required String recipientPubkey,
    required String content,
    required String? replyToId,
    required bool skipNip04Fallback,
    required int generation,
    required bool checkCancelledBeforePublish,
    required bool isVideoShare,
  }) async {
    final outgoingDao = _outgoingDmsDao;
    final owner = rumor.pubkey;

    // Route the gift wrap to the recipient's NIP-17 DM inbox relays
    // (kind 10050) when they advertise one; null falls back to the
    // default relay pool so reachability is preserved for recipients who
    // have not published a DM inbox. Resolved after the queue enqueue
    // above so the optimistic UI echo is never delayed by this lookup.
    // Both lookups together: the sender's own inbox is memoized per session,
    // so pairing it with the recipient's costs no extra round trip (#7328).
    // The recipient side resolves DETAILED: routing only needs the relays, but
    // reporting delivery needs to know whether we could read them at all
    // (#7317).
    final (inbox, selfWrapRelays) = await (
      resolveDmInboxRelaysDetailed(recipientPubkey),
      _selfWrapTargetRelays(),
    ).wait;

    // A recipient who advertises a kind-10050 implements NIP-17 — the kind is
    // defined by it (17.md:63) and NIP-51 scopes it to NIP-17 DMs explicitly
    // (51.md:42) — so they can read the gift wrap and do not need a cleartext
    // twin. #8505 already unlatches on a NIP-17 event FROM the peer, but that
    // needs them to send something. A one-way thread never gets that evidence,
    // so it dual-sent a kind 4 on every message forever (#8519).
    //
    // This runs BEFORE the persist transaction on purpose: the gate below
    // reads `dmProtocol` from the row that transaction loads, so clearing here
    // means THIS send already skips the kind 4 rather than only later ones.
    //
    // `found` only. `absent` and `unreadable` route to the same place but mean
    // different things — `unreadable` is a failed lookup, not evidence the
    // peer cannot read NIP-17 — and treating them alike is the #7317 mistake.
    if (_disposed || _resetGeneration != generation) {
      return _queuedForDelivery(rumor.id);
    }
    final currentRow = outgoingDao == null
        ? null
        : await outgoingDao.getById(rumor.id);
    if (_disposed || _resetGeneration != generation) {
      return _queuedForDelivery(rumor.id);
    }
    if (checkCancelledBeforePublish &&
        outgoingDao != null &&
        !_isLiveDelivery(currentRow)) {
      return const NIP17SendResult.failure('send cancelled before publish');
    }
    if (!isVideoShare &&
        outgoingDao != null &&
        currentRow?.recipientWrapStatus == OutgoingWrapStatus.withheld) {
      await _ensureConversationVisibleAfterSendFailure(
        conversationId: conversationId,
        participants: participants,
        isGroup: false,
        content: content,
        messageId: rumor.id,
        messageCreatedAt: rumor.createdAt,
        ownerPubkey: owner,
        expectedGeneration: generation,
      );
      _notifyRetryableWork();
      return _queuedForDelivery(rumor.id);
    }
    await _clearLatchOnAdvertisedInbox(conversationId, inbox.state);

    // OK-confirm the recipient wrap: a WebSocket frame-accept is a false
    // positive on a flaky single relay (the relay may never store the event),
    // so require a NIP-20 `OK` before treating the message as delivered. A
    // lost/late OK comes back soft (retryablePending) and keeps the durable
    // queue row pending for the sweep — never a false "delivered". See #5977
    // for the reaction precedent this mirrors.
    if (_disposed || _resetGeneration != generation) {
      return _queuedForDelivery(rumor.id);
    }
    // Checked after the inbox lookup, so a block that landed during it still
    // stops this send (#8353). Video shares keep their own refusal above.
    if (!isVideoShare) {
      final hiddenState = _dmHiddenState(recipientPubkey, owner: owner);
      if (hiddenState == true) {
        if (outgoingDao == null) return _hiddenRecipientRefusal;
        await outgoingDao.markRecipientWithheld(rumor.id);
        await _ensureConversationVisibleAfterSendFailure(
          conversationId: conversationId,
          participants: participants,
          isGroup: false,
          content: content,
          messageId: rumor.id,
          messageCreatedAt: rumor.createdAt,
          ownerPubkey: owner,
          expectedGeneration: generation,
        );
        _notifyRetryableWork();
        return _queuedForDelivery(rumor.id);
      }
      if (hiddenState == null) {
        if (outgoingDao == null) return _hiddenStatePendingDeferral;
        return _queuedForDelivery(rumor.id);
      }
    }
    // Before the recipient publish: a typing signal still in flight must not
    // be written once they have the message. It is released when their relay
    // accepts the message, not after the sender's own copy (#11819).
    _typingSender.messageStarting(recipientPubkey);
    final publishResult = await _sendRumorWithTimeout(
      generation: generation,
      rumor: rumor,
      recipientPubkey: recipientPubkey,
      notifyOutgoingId: outgoingDao == null ? null : rumor.id,
      onRecipientAccepted: () {
        if (_ingestSessionEnded(owner, generation)) return;
        _typingSender.messageSent(recipientPubkey, rumor.createdAt);
      },
      publishRefusal: _beforeDirectPublish(
        isVideoShare: isVideoShare,
        isGroupRow: false,
        recipient: recipientPubkey,
        owner: owner,
        generation: generation,
        rumorId: rumor.id,
      ),
      targetRelays: inbox.relays,
      selfWrapTargetRelays: selfWrapRelays,
      awaitRecipientOk: true,
      // Held by the downgrade below, so no self-copy yet (#10012).
      withholdSelfWrap:
          outgoingDao != null && inbox.state == DmInboxResolution.unreadable,
    );
    if (_disposed || _resetGeneration != generation) {
      return _queuedForDelivery(rumor.id);
    }
    if (!isVideoShare && identical(publishResult, _hiddenRecipientRefusal)) {
      if (outgoingDao == null) return _hiddenRecipientRefusal;
      await outgoingDao.markRecipientWithheld(rumor.id);
      await _ensureConversationVisibleAfterSendFailure(
        conversationId: conversationId,
        participants: participants,
        isGroup: false,
        content: content,
        messageId: rumor.id,
        messageCreatedAt: rumor.createdAt,
        ownerPubkey: owner,
        expectedGeneration: generation,
      );
      _notifyRetryableWork();
      return _queuedForDelivery(rumor.id);
    }
    if (!isVideoShare &&
        identical(publishResult, _hiddenStatePendingDeferral)) {
      if (outgoingDao == null) return _hiddenStatePendingDeferral;
      return _queuedForDelivery(rumor.id);
    }

    // An `OK` from the DEFAULT POOL is not delivery when we never read the
    // recipient's inbox. Absent and unreadable both routed here, but only
    // absent means the pool is where they read; on unreadable the wrap may sit
    // on relays the recipient never queries, and deleting the queue row would
    // destroy the only handle that could ever re-resolve and republish (#7317).
    //
    // Reuses the soft-unconfirmed contract verbatim: row stays `pending`,
    // `incrementRetry` charges the budget, and `recoverFullSend` re-resolves on
    // the next sweep. The bubble is unchanged — `pending` and `delivered`
    // render identically — so this buys durability, not a new indicator. The
    // row also records the wrap the pool accepted, so the sweep does not
    // publish another while the inbox stays unreadable (#10012).
    //
    // Only when the queue is wired: with no row to preserve there is nothing to
    // gain, and downgrading would skip the local persist and drop the message
    // from the conversation.
    if (_disposed || _resetGeneration != generation) {
      return _queuedForDelivery(rumor.id);
    }
    final result = outgoingDao == null
        ? publishResult
        : await _holdFallbackPoolDelivery(
            owner: owner,
            outgoingDao: outgoingDao,
            rowId: rumor.id,
            rowStatus: OutgoingWrapStatus.pending,
            published: publishResult,
            inboxState: inbox.state,
          );
    if (_disposed || _resetGeneration != generation) {
      return _queuedForDelivery(rumor.id);
    }

    if (result.success) {
      // Persist our own sent message locally so it appears immediately
      // without waiting for a relay round-trip.
      try {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

        // Persist message + conversation atomically. When the queue is
        // wired in, the queue transition also lives in this transaction
        // so a watcher never observes a window where the message is in
        // neither table and so partial delivery preserves the retry row.
        String? protocol;
        var persistedLocally = false;
        await _conversationsDao.runInTransaction(() async {
          if (_disposed || _resetGeneration != generation) return;
          // Cancel interlock (mirrors _recoverFullSendLocked): the row may be
          // gone by the time this publish lands — the user deleted the send
          // (cancelOutgoingSend) during the publish window (OK-confirmation
          // can legitimately take tens of seconds), or the retry sweep's
          // interrupted arm recovered and finalized the same rumor. The wire
          // copy is out and receiver dedup keeps it single, but do NOT
          // resurrect the message locally from a row that no longer exists.
          //
          // Naming only the cancel here actively misled: before #7326 a
          // colliding same-second sibling deleted the row, and this line
          // reported a cancellation that never happened.
          if (outgoingDao != null &&
              await outgoingDao.getById(rumor.id) == null) {
            Log.info(
              'Publish for ${rumor.id} landed after the queue row was '
              'already removed (cancelled mid-flight, or finalized by a '
              'concurrent recovery); skipping local persist.',
              category: LogCategory.system,
            );
            return;
          }
          if (_disposed || _resetGeneration != generation) return;
          await _directMessagesDao.insertMessage(
            id: result.rumorEventId!,
            conversationId: conversationId,
            senderPubkey: owner,
            content: content,
            // The rumor's canonical timestamp, NOT confirm-time `now`: the
            // optimistic bubble sorts by rumor.createdAt, so stamping the
            // persisted row with a later time (OK-confirm adds up to tens of
            // seconds) made the bubble jump on confirm.
            createdAt: rumor.createdAt,
            giftWrapId: result.messageEventId!,
            replyToId: replyToId,
            tagsJson: rumorTags.isEmpty ? null : jsonEncode(rumorTags),
            ownerPubkey: owner,
            sendBatchId: sendBatchId,
          );

          final existingSend = await _conversationsDao.getConversation(
            conversationId,
            ownerPubkey: owner,
          );
          // Mark the conversation as NIP-17 once we successfully publish
          // a NIP-17 message ourselves. Without this, `dmProtocol` only
          // ever flips when the peer sends us a NIP-17 message, so a
          // send-first conversation stayed `null` forever and every
          // subsequent send fired the NIP-04 fallback (#3663).
          //
          // `protocol` carries that decision out to the fallback gate
          // below, which runs after this transaction. Reading the
          // pre-upsert row there left it null on a conversation the user
          // initiates, so message #1 of every self-initiated thread also
          // published a cleartext kind-4 copy (#7342).
          if (_disposed || _resetGeneration != generation) return;
          final nextProtocol = existingSend?.dmProtocol ?? 'nip17';
          protocol = nextProtocol;
          await _upsertSentConversationAndMarkRead(
            id: conversationId,
            participantPubkeys: jsonEncode(participants),
            isGroup: false,
            createdAt: existingSend?.createdAt ?? now,
            lastMessageId: rumor.id,
            lastMessageContent: content,
            // The time the message row carries, so the preview follows the
            // thread's order however long the relays took to confirm.
            lastMessageTimestamp: rumor.createdAt,
            lastMessageSenderPubkey: owner,
            ownerPubkey: owner,
            dmProtocol: nextProtocol,
          );

          if (outgoingDao != null) {
            await _directMessagesDao.markRecipientAccepted(
              ownerPubkey: owner,
              rumorId: rumor.id,
              environment: _environment ?? '',
            );
            await _finalizeAfterRecipientSuccess(
              outgoingDao: outgoingDao,
              rumorId: rumor.id,
              result: result,
              owner: owner,
            );
          } else {
            await _markNotifyDelivered(owner, result.messageEventId);
          }
          persistedLocally = true;
        });

        if (persistedLocally) {
          Log.debug(
            'Persisted sent message locally in conversation '
            '$conversationId',
            category: LogCategory.system,
          );
          _settleNotifyDetached(owner, result.messageEventId);
        }

        // Fire NIP-04 fallback for interop with legacy clients. Skip
        // when the conversation is known NIP-17-only, or when the caller
        // opts out — structured DMs that cannot be represented in NIP-04
        // (e.g. collaborator invites) would degrade to a plaintext
        // duplicate. `persistedLocally` also covers the cancel interlock:
        // it stays false when the transaction bailed out, and a plaintext
        // copy of a message the user just deleted must not go out.
        if (!_disposed &&
            _resetGeneration == generation &&
            persistedLocally &&
            protocol != 'nip17' &&
            !skipNip04Fallback) {
          _fireNip04Copy(
            recipientPubkey: recipientPubkey,
            content: content,
            messageId: result.rumorEventId!,
            conversationId: conversationId,
            replyToId: replyToId,
          );
        }
      } on Object catch (e, stackTrace) {
        Log.error(
          'Failed to persist sent message locally: $e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        _errorReporter?.call(
          e,
          stackTrace,
          site: DmRepositoryReportableSites.sendMessageOuterTransaction,
        );
        // Don't rethrow — the message was published successfully.
        // Local persistence failure is a degraded state, not a send failure.
      }
    } else if (result.blocked && outgoingDao != null) {
      // A policy block is terminal, not a transient failure.
      // _finalizeAfterRecipientBlocked discards or retains the row per the
      // block's disposition, so the sweep stops re-driving a send the gate
      // refuses every time (no doomed Resend bubble). Mirrors
      // sendGroupMessage's per-recipient classification and the drain's
      // blocked arm.
      await _finalizeAfterRecipientBlocked(
        outgoingDao: outgoingDao,
        rumorId: rumor.id,
        result: result,
      );
    } else if (result.retryablePending && outgoingDao != null) {
      // Soft retry: the recipient frame was written but no NIP-20 OK arrived,
      // the pool confirmed it on an unreadable inbox (held above), or the
      // pre-publish wrap build timed out while a human-gated signer approval
      // may still be pending. Keep the row pending — it renders
      // as a plain optimistic bubble, never a red failure — and let the retry
      // sweep re-drive it.
      await _finalizeAfterRecipientUnconfirmed(
        outgoingDao: outgoingDao,
        rumorId: rumor.id,
        unconfirmedWrap: _unconfirmedWrapOf(result),
      );
      await _ensureConversationVisibleAfterSendFailure(
        conversationId: conversationId,
        participants: participants,
        isGroup: false,
        content: content,
        messageId: rumor.id,
        messageCreatedAt: rumor.createdAt,
        ownerPubkey: owner,
        expectedGeneration: generation,
      );
      return _stampQueuedRow(result, rumor.id);
    } else if (outgoingDao != null) {
      // Recipient publish hard-failed (explicit rejection / offline / error)
      // before the self-wrap could land, so both wrap statuses remain
      // retryable on the queue row.
      await _finalizeAfterRecipientFailure(
        outgoingDao: outgoingDao,
        rumorId: rumor.id,
        errorMessage: result.error ?? 'Unknown publish failure',
        reachedNoRelay: result.reachedNoRelay,
        wrapRefused: result.recipientWrapRefused,
        unconfirmedWrap: _unconfirmedWrapOf(result),
      );
      // Make a brand-new thread visible so the user can find the red bubble
      // to retry or delete it. A blocked result is handled terminally above
      // and never reaches here.
      await _ensureConversationVisibleAfterSendFailure(
        conversationId: conversationId,
        participants: participants,
        isGroup: false,
        content: content,
        messageId: rumor.id,
        messageCreatedAt: rumor.createdAt,
        ownerPubkey: owner,
        expectedGeneration: generation,
      );
      return _stampQueuedRow(result, rumor.id);
    }

    return result;
  }

  /// Tag a failure with the `outgoing_dms` row it left parked, so the caller
  /// can re-drive that row ([recoverFullSend]) instead of calling
  /// [sendMessage] again — a second call mints a fresh rumor and a second
  /// durable row, and the sweep then delivers one copy while the retry
  /// delivers another.
  ///
  /// Called only for a row that survives the call: retryable failures and
  /// partial successes whose recipient wrap landed but self-wrap did not.
  NIP17SendResult _stampQueuedRow(NIP17SendResult result, String rumorId) =>
      switch (result) {
        NIP17SendSuccess() when !result.selfWrapPublished => NIP17SendSuccess(
          rumorEventId: result.rumorEventId,
          messageEventId: result.messageEventId,
          recipientPubkey: result.recipientPubkey,
          selfWrapPublished: false,
          queuedRumorId: rumorId,
          timestamp: result.timestamp,
        ),
        NIP17SendSuccess() => result,
        NIP17SendFailure() => NIP17SendFailure(
          result.error,
          retryablePending: result.retryablePending,
          queuedRumorId: rumorId,
          reachedNoRelay: result.reachedNoRelay,
          unconfirmedRecipientWrap: result.unconfirmedRecipientWrap,
          recipientWrapRefused: result.recipientWrapRefused,
        ),
      };

  /// Queues one one-to-one share per recipient in a single local transaction,
  /// then starts background delivery for each. Never sends a kind-4 copy.
  ///
  /// Each accepted recipient gets its own stable rumor id for delivery and
  /// retry. Results are keyed by trimmed, lower-cased hex pubkey, so
  /// duplicates collapse.
  ///
  /// Throws:
  ///
  /// * [ShareSessionEndedException] if the account or session changes before
  ///   the commit; nothing is queued.
  /// * [StateError] if the repository is uninitialized or no outgoing queue
  ///   is wired in.
  @useResult
  Future<Map<String, ShareEnqueueOutcome>> enqueueSharedVideoBatch({
    required List<String> recipientPubkeys,
    required String baseContent,
    required int videoKind,
    required String videoAuthorPubkey,
    String? videoDTag,
    String? videoEventId,
    String? relayHint,
  }) async {
    _assertInitialized();
    final dao = _outgoingDmsDao;
    if (dao == null) {
      throw StateError('Video shares require a durable outgoing queue');
    }
    final owner = _userPubkey;
    final generation = _resetGeneration;
    bool isCurrent() => !_ingestSessionEnded(owner, generation);
    final share = _sharedVideoContent(
      baseContent: baseContent,
      videoKind: videoKind,
      videoAuthorPubkey: videoAuthorPubkey,
      videoDTag: videoDTag,
      videoEventId: videoEventId,
      relayHint: relayHint,
    );
    final outcomes = <String, ShareEnqueueOutcome>{};
    final prepared = <_PreparedSend>[];
    final recipients = recipientPubkeys
        .map((key) => key.trim().toLowerCase())
        .toSet();
    for (final recipient in recipients) {
      if (!NostrHexUtils.isValidPubkey(recipient)) {
        outcomes[recipient] = const ShareEnqueueOutcome.refused(
          'invalid recipient',
        );
        continue;
      }
      final prep = await _prepareSend(
        owner: owner,
        generation: generation,
        recipientPubkey: recipient,
        content: share.content,
        additionalTags: share.tags,
        skipNip04Fallback: true,
        isVideoShare: true,
      );
      if (!isCurrent()) throw const ShareSessionEndedException();
      final refusal = prep.refusal;
      if (refusal != null) {
        outcomes[recipient] = switch (refusal) {
          NIP17SendFailure(blocked: true) =>
            const ShareEnqueueOutcome.blocked(),
          NIP17SendFailure(tooLong: true) =>
            const ShareEnqueueOutcome.tooLong(),
          _ => ShareEnqueueOutcome.refused(refusal.error ?? 'send refused'),
        };
        continue;
      }
      final send = prep.send!;
      prepared.add(send);
      outcomes[recipient] = ShareEnqueueOutcome.queued(
        send.row.id,
        send.row.conversationId,
      );
    }
    if (prepared.isEmpty) return outcomes;
    try {
      await dao.enqueueAll([
        for (final send in prepared) send.row,
      ], isCurrent: isCurrent);
    } on Object {
      // The DAO rolls back when the owner check fails mid-transaction.
      if (!isCurrent()) throw const ShareSessionEndedException();
      rethrow;
    }
    for (final send in prepared) {
      if (!isCurrent()) break;
      try {
        // Only awaits local visibility and registration of the recovery lock.
        await _deliverPreparedSend(
          send,
          generation: generation,
          backgroundDelivery: true,
        );
      } on Object catch (error, stackTrace) {
        // The commit already owns this intent. Reporting enqueue failure here
        // would invite a second send with a fresh rumor id.
        Log.error(
          'Could not start a queued share; the outbox will retry',
          category: LogCategory.system,
          error: error,
          stackTrace: stackTrace,
        );
        if (isCurrent()) _notifyRetryableWork();
      }
    }
    return outcomes;
  }

  /// Shares a video into a 1:1 NIP-17 DM as a kind-14 rumor that cites the
  /// video with a NIP-18 `q` tag and a NIP-21 `nostr:` URI, in addition to the
  /// human-readable [baseContent] (which keeps the `https://divine.video` URL
  /// so non-Nostr clients still render a link).
  ///
  /// [videoKind] selects the citation form — addressable (34236/34235) emits a
  /// coordinate + `naddr`; regular (22), or addressable with no [videoDTag],
  /// emits an id + `nevent`. When a valid citation can't be built, falls back
  /// to a plain-text [sendMessage] so the share still goes through (the URL
  /// remains in [baseContent]).
  ///
  /// [skipNip04Fallback] forwards to [sendMessage]: pass `true` to suppress the
  /// legacy plaintext kind-4 copy. Recommended for shares;
  /// [enqueueSharedVideoBatch] always suppresses it.
  ///
  /// [additionalTags] ride on the rumor after the citation, such as the
  /// question a viewer answers with a question sticker's answer.
  ///
  /// Throws the same errors as [sendMessage].
  @useResult
  Future<NIP17SendResult> sendSharedVideo({
    required String recipientPubkey,
    required String baseContent,
    required int videoKind,
    required String videoAuthorPubkey,
    String? videoDTag,
    String? videoEventId,
    String? relayHint,
    String? replyToId,
    List<List<String>> additionalTags = const [],
    bool skipNip04Fallback = false,
    bool backgroundDelivery = false,
  }) async {
    final share = _sharedVideoContent(
      baseContent: baseContent,
      videoKind: videoKind,
      videoAuthorPubkey: videoAuthorPubkey,
      videoDTag: videoDTag,
      videoEventId: videoEventId,
      relayHint: relayHint,
    );
    return sendMessage(
      recipientPubkey: recipientPubkey,
      content: share.content,
      additionalTags: [...share.tags, ...additionalTags],
      replyToId: replyToId,
      backgroundDelivery: backgroundDelivery,
      skipNip04Fallback: skipNip04Fallback,
    );
  }

  ({String content, List<List<String>> tags}) _sharedVideoContent({
    required String baseContent,
    required int videoKind,
    required String videoAuthorPubkey,
    required String? videoDTag,
    required String? videoEventId,
    required String? relayHint,
  }) {
    final citation = DmSharedVideoCitation.build(
      videoKind: videoKind,
      authorPubkey: videoAuthorPubkey,
      relayHint: relayHint ?? DmShareConstants.defaultRelayHint,
      dTag: videoDTag,
      eventId: videoEventId,
    );

    if (citation == null) {
      // The structured reference couldn't be built (most commonly a regular
      // kind-22 ref whose source `q` tag omitted the author). Degrading to a
      // plain message is acceptable, but log it so the lost cross-device /
      // other-client durability isn't silent.
      Log.warning(
        'Shared-video citation could not be built (kind=$videoKind, '
        'hasAuthor=${videoAuthorPubkey.isNotEmpty}, '
        'hasDTag=${videoDTag?.isNotEmpty ?? false}, '
        'hasEventId=${videoEventId?.isNotEmpty ?? false}); sending plain '
        'message without the durable video reference.',
        category: LogCategory.system,
      );
      return (content: baseContent, tags: const []);
    }
    return (
      content: '$baseContent\n${citation.nostrUri}',
      tags: [citation.qTag],
    );
  }

  /// Group counterpart of [sendSharedVideo]: cites a video with a NIP-18 `q`
  /// tag + NIP-21 `nostr:` URI on a kind-14 rumor sent to every member of a
  /// group conversation.
  ///
  /// Used for a reel reply in a group so the reply self-carries the video
  /// reference end-to-end (cross-device + other Nostr clients can resolve it
  /// without the parent message). When a valid citation can't be built, falls
  /// back to a plain-text [sendGroupMessage].
  ///
  /// Throws the same errors as [sendGroupMessage].
  @useResult
  Future<List<NIP17SendResult>> sendSharedVideoGroup({
    required List<String> recipientPubkeys,
    required String baseContent,
    required int videoKind,
    required String videoAuthorPubkey,
    String? videoDTag,
    String? videoEventId,
    String? relayHint,
    String? replyToId,
    bool backgroundDelivery = false,
  }) async {
    final citation = DmSharedVideoCitation.build(
      videoKind: videoKind,
      authorPubkey: videoAuthorPubkey,
      relayHint: relayHint ?? DmShareConstants.defaultRelayHint,
      dTag: videoDTag,
      eventId: videoEventId,
    );

    if (citation == null) {
      // See [sendSharedVideo]: log the degradation so a reel reply silently
      // losing its durable video reference is observable.
      Log.warning(
        'Shared-video group citation could not be built (kind=$videoKind, '
        'hasAuthor=${videoAuthorPubkey.isNotEmpty}, '
        'hasDTag=${videoDTag?.isNotEmpty ?? false}, '
        'hasEventId=${videoEventId?.isNotEmpty ?? false}); sending plain '
        'group message without the durable video reference.',
        category: LogCategory.system,
      );
      return sendGroupMessage(
        recipientPubkeys: recipientPubkeys,
        content: baseContent,
        replyToId: replyToId,
        backgroundDelivery: backgroundDelivery,
      );
    }

    return sendGroupMessage(
      recipientPubkeys: recipientPubkeys,
      content: '$baseContent\n${citation.nostrUri}',
      additionalTags: [citation.qTag],
      replyToId: replyToId,
      backgroundDelivery: backgroundDelivery,
    );
  }

  /// Re-publish only the sender self-addressed gift wrap for an
  /// already-sent rumor whose recipient publish landed but whose
  /// self-wrap did not.
  ///
  /// Looks up the queue row for [rumorId] (must have been enqueued by
  /// [sendMessage] / [sendGroupMessage]), rebuilds the rumor from the
  /// stored JSON, calls [NIP17MessageService.publishSelfWrap], and
  /// transitions the queue row by outcome:
  ///
  /// - Success: delete the queue row — both wraps have now landed.
  /// - Failure: mark the self-wrap status [OutgoingWrapStatus.failed]
  ///   so the row stays retryable, and charge the attempt to the row's
  ///   retry budget — unless it reached no relay, which is free and waits
  ///   for a relay to connect (#8516). Callers never charge the returned
  ///   outcome (#8628).
  ///
  /// Returns the underlying [NIP17SendResult] so callers can chain a
  /// per-rumor recovery and aggregate the result.
  ///
  /// Idempotent: if the row's `selfWrapStatus` is already
  /// [OutgoingWrapStatus.sent] (e.g. a concurrent recovery already
  /// landed), returns success without republishing.
  ///
  /// Throws [StateError] if the repository or its queue DAO are not
  /// wired in. Throws [ArgumentError] if no row exists for [rumorId]
  /// or the row belongs to a different account.
  ///
  /// [resetRetryBudget] zeroes the row's retry counter before dispatch, as in
  /// [recoverFullSend]. Pass `true` from a user's Retry tap: the tap is then
  /// charged like any attempt, but it hands a row whose budget the sweep
  /// already spent back to the sweep instead of leaving it abandoned.
  @useResult
  Future<NIP17SendResult> recoverSelfWrap({
    required String rumorId,
    bool resetRetryBudget = false,
  }) async {
    _assertInitialized();
    final dao = _outgoingDmsDao;
    if (dao == null) {
      throw StateError(
        'recoverSelfWrap requires the outgoing_dms queue DAO; '
        'wire OutgoingDmsDao into DmRepository before calling.',
      );
    }
    final owner = _userPubkey;
    final generation = _resetGeneration;
    bool isCurrent() => !_ingestSessionEnded(owner, generation);
    if (resetRetryBudget) {
      await _resetRetryBudget(
        dao: dao,
        rumorId: rumorId,
        isCurrent: isCurrent,
      );
      if (!isCurrent()) return _queuedForDelivery(rumorId);
    }
    return _joinOrStartRecovery(
      'self:$rumorId',
      () => _recoverSelfWrapLocked(
        dao: dao,
        rumorId: rumorId,
        isCurrent: isCurrent,
      ),
    );
  }

  Future<NIP17SendResult> _recoverSelfWrapLocked({
    required OutgoingDmsDao dao,
    required String rumorId,
    required bool Function() isCurrent,
  }) async {
    final service = _messageService;
    final row = await dao.getById(rumorId);
    if (!isCurrent()) return _queuedForDelivery(rumorId);
    if (row == null) {
      throw ArgumentError.value(
        rumorId,
        'rumorId',
        'no queued outgoing DM with this id',
      );
    }
    if (row.ownerPubkey != _userPubkey) {
      throw ArgumentError.value(
        rumorId,
        'rumorId',
        'queue row belongs to a different account',
      );
    }

    if (!_matchesDeliveryEnvironment(row)) return _queuedForDelivery(rumorId);
    _refuseStoppedDelivery(row, rumorId);
    if (row.selfWrapStatus == OutgoingWrapStatus.blocked) {
      return const NIP17SendResult.blocked('Self-wrap blocked');
    }

    // Idempotent re-tap. Reached when a prior recovery attempt's publish
    // already landed: either a concurrent recovery for this rumor, or
    // the previous sweep's deleteById threw and the fallback below
    // marked self_wrap_status=sent. Return success so the caller's
    // aggregation treats this rumor as done without re-publishing.
    if (row.selfWrapStatus == OutgoingWrapStatus.sent) {
      return NIP17SendResult.success(
        rumorEventId: rumorId,
        messageEventId: row.selfWrapEventId ?? rumorId,
        recipientPubkey: _userPubkey,
      );
    }

    final Event rumor;
    try {
      final json = jsonDecode(row.rumorEventJson) as Map<String, dynamic>;
      rumor = Event.fromJson(json);
    } on Object catch (e, stackTrace) {
      // A handoff's rumor and a 1:1 message's carry a DM push ticket, which
      // a parse error can quote with its label cut off: only the error's
      // type is kept.
      final described = '${e.runtimeType}';
      Log.error(
        'Failed to parse rumor JSON for $rumorId: $described',
        category: LogCategory.system,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        StateError('queued rumor JSON parse failed: $described'),
        stackTrace,
        site: DmRepositoryReportableSites.recoverSelfWrapRumorJsonParse,
      );
      // Mark the self-wrap status failed so the row surfaces in the
      // next retry sweep with a record of the parse failure.
      try {
        await dao.markSelfWrapStatus(
          id: rumorId,
          status: OutgoingWrapStatus.failed,
          lastError: 'rumor JSON parse failed: $described',
        );
      } on Object catch (markError, markStack) {
        Log.error(
          'Failed to mark self-wrap failed after JSON parse error for '
          '$rumorId: $markError',
          category: LogCategory.system,
          error: markError,
          stackTrace: markStack,
        );
        _errorReporter?.call(
          markError,
          markStack,
          site: DmRepositoryReportableSites
              .recoverSelfWrapMarkFailedAfterJsonParse,
        );
        // Swallow — caller still gets the failure result below.
      }
      if (!isCurrent()) return _queuedForDelivery(rumorId);
      await _chargeFailedReplay(dao: dao, rumorId: rumorId);
      // Row stays retryable (self-wrap failed) — nudge the sweep.
      if (isCurrent()) _notifyRetryableWork();
      return NIP17SendResult.failure('rumor JSON parse failed: $described');
    }

    final ticketRefusal = await _selfWrapTicketRefusal(row, rumor);
    NIP17SendResult? refusal() =>
        isCurrent() ? ticketRefusal?.call() : _queuedForDelivery(rumorId);
    Future<NIP17SendResult> leaveUnpublished(NIP17SendResult reason) async {
      if (isCurrent() && reason.blocked) {
        // The recipient already has the message. Stop only this copy.
        await dao.markSelfWrapStatus(
          id: rumorId,
          status: OutgoingWrapStatus.blocked,
          lastError: reason.error,
        );
      }
      return reason;
    }

    if (refusal() case final stopped?) return leaveUnpublished(stopped);
    final selfWrapRelays = await _selfWrapTargetRelays();
    if (refusal() case final stopped?) return leaveUnpublished(stopped);

    // A group member's row replays the batch's one copy, not a copy of its
    // own. Once it lands, the batch's delivered rows go and its waiting rows
    // record it (#10016).
    final batchId = _groupBatchOf(row, rumor);
    // A relay may already hold the copy an earlier attempt kept because no
    // relay accepted it: send that same event again rather than a new one
    // (#11524). A batch prefers what its rows keep, read again under its key.
    final keptOwnCopy = _storedUnconfirmedOwnCopy(row);
    final result = batchId == null
        ? await service!.publishSelfWrap(
            sessionRefusal: refusal,
            rumorEvent: rumor,
            targetRelays: selfWrapRelays,
            prebuiltSelfWrap: keptOwnCopy,
          )
        : await _ensureBatchOwnCopy(
            sessionRefusal: refusal,
            dao: dao,
            row: row,
            sendBatchId: batchId,
            rumor: rumor,
            selfWrapRelays: selfWrapRelays,
            prebuiltSelfWrap: keptOwnCopy,
          );
    if (!isCurrent()) return _queuedForDelivery(rumorId);
    if (!result.success) {
      if (result.blocked) return leaveUnpublished(result);
      if (refusal() case final stopped?) return leaveUnpublished(stopped);
      if (result.queuedRumorId != null ||
          (batchId != null && result.retryablePending)) {
        return _queuedForDelivery(rumorId);
      }
    }

    if (result.success &&
        row.recipientWrapStatus == OutgoingWrapStatus.withheld) {
      await _recordWithheldOwnCopy(
        dao: dao,
        row: row,
        rumor: rumor,
        reportedEventId: result.messageEventId!,
      );
    } else if (result.success) {
      // Both wraps have landed. Mirror sendMessage's full-delivery
      // path: drop the queue row so the retry sweep stops returning it.
      try {
        await dao.deleteById(rumorId);
      } on Object catch (e, stackTrace) {
        Log.error(
          'Failed to delete outgoing_dms row $rumorId after self-wrap '
          'recovery: $e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        _errorReporter?.call(
          e,
          stackTrace,
          site: DmRepositoryReportableSites.recoverSelfWrapDeleteAfterPublish,
        );
        // Publish landed but the row is still here. Mark
        // self_wrap_status=sent with the published event id so the next
        // recovery sweep short-circuits via the idempotent guard above
        // instead of republishing the self-wrap.
        if (!isCurrent()) return _queuedForDelivery(rumorId);
        try {
          await dao.markSelfWrapStatus(
            id: rumorId,
            status: OutgoingWrapStatus.sent,
            eventId: result.messageEventId,
          );
        } on Object catch (markError, markStack) {
          Log.error(
            'Fallback markSelfWrapStatus(sent) also failed for $rumorId: '
            '$markError',
            category: LogCategory.system,
            error: markError,
            stackTrace: markStack,
          );
          _errorReporter?.call(
            markError,
            markStack,
            site: DmRepositoryReportableSites
                .recoverSelfWrapBookkeepingDoubleFailure,
          );
          // Both bookkeeping writes failed. The row stays
          // `recipient: sent / self: failed` and the next sweep
          // republishes the self-wrap. Self-wraps to the sender are
          // idempotent on receive (NIP-17 dedup keys on the rumor id),
          // so the doubly-degraded path is safe — surfaced via logs.
        }
      }
    } else {
      await _rememberOwnCopy(dao: dao, rowId: rumorId, result: result);
      try {
        await dao.markSelfWrapStatus(
          id: rumorId,
          status: OutgoingWrapStatus.failed,
          lastError: result.error ?? 'self-wrap recovery failed',
        );
      } on Object catch (e, stackTrace) {
        Log.error(
          'Failed to mark outgoing_dms self-wrap failed for $rumorId: '
          '$e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        _errorReporter?.call(
          e,
          stackTrace,
          site: DmRepositoryReportableSites
              .recoverSelfWrapMarkFailedAfterPublishFailure,
        );
        // Don't rethrow — caller already gets the failure result.
      }
      // A replay that reached no relay is free and waits for a relay to
      // connect rather than the sweep heartbeat, as a full send does (#8516).
      if (!isCurrent()) return _queuedForDelivery(rumorId);
      if (!result.reachedNoRelay) {
        await _chargeFailedReplay(dao: dao, rumorId: rumorId);
        // The self-wrap is still missing — nudge the sweep. Manual
        // recoveries (sentPartial Retry) reach here without a sweep pass
        // to reschedule them.
        if (isCurrent()) _notifyRetryableWork();
      }
    }

    return isCurrent() ? result : _queuedForDelivery(rumorId);
  }

  /// Pins the grant in the original rumor across recovery's signer and relay
  /// awaits. Hidden handoffs also need an enabled feature and eligible contact.
  Future<NIP17SendResult? Function()?> _selfWrapTicketRefusal(
    OutgoingDm row,
    Event rumor,
  ) async {
    final peer = row.recipientPubkey;
    if (!DmPushTickets.isHandoffQueueRow(row)) return null;
    const stopped = NIP17SendResult.blocked('Ticket handoff no longer due');
    final owner = row.ownerPubkey;
    final ticket = DmPushTickets.ticketIn(rumor);
    final tickets = _pushTickets;
    if (tickets == null || ticket == null) return () => stopped;
    final valid = tickets.captureHandoffValidity(owner, peer);
    final consent = tickets.captureAttachmentValidity(owner, peer);
    final enabled = _ticketHandoffsEnabled();
    bool? due;
    try {
      due = enabled == true
          ? await tickets.handoffStillDue(owner, peer, ticket)
          : enabled;
    } on Object {
      // An unreadable grant stays queued for its owner.
    }
    final stillDue = due;
    return () {
      final live = _ticketHandoffsEnabled();
      if (live == false ||
          tickets.permitsCommittedGrant(owner, peer) == false) {
        return stopped;
      }
      if (live == null || enabled != true || stillDue == null) {
        return _queuedForDelivery(row.id);
      }
      if (!stillDue) return stopped;
      return valid() && consent() ? null : _queuedForDelivery(row.id);
    };
  }

  /// Re-publish both gift wraps for a stored rumor whose recipient
  /// publish previously failed.
  ///
  /// Used by `OutgoingDmRetryService`'s strategy-table dispatch for
  /// rows in `recipient_wrap_status == failed`. Re-publishing the
  /// rumor against a relay that already accepted the original wire
  /// copy is safe: NIP-17 receiver-side dedup keys on the rumor id
  /// (preserved verbatim via `rumor_event_json`), so the receiver sees
  /// one logical message even when the wire copy was sent twice.
  ///
  /// Looks up the queue row for [rumorId] (must have been enqueued by
  /// [sendMessage] / [sendGroupMessage]), rebuilds the rumor from the
  /// stored JSON, calls [NIP17MessageService.sendRumor], and
  /// transitions the queue row by outcome:
  ///
  /// - Full success: delete the row in the same transaction that
  ///   inserts `direct_messages`. Same atomicity contract as
  ///   [sendMessage]'s happy path.
  /// - Partial success (recipient sent, self failed): mark recipient
  ///   `sent` and self `failed` so the next sweep replays only the
  ///   missing self-wrap via [recoverSelfWrap].
  /// - Recipient failure: re-mark both wraps `failed` so the row
  ///   stays retryable.
  ///
  /// A row an earlier attempt held on a fallback-pool `OK`, because the
  /// recipient's inbox was unreadable, carries that wrap's id, and its retry
  /// publishes a new recipient wrap only once the inbox is found (#10012).
  /// While the inbox stays unreadable the attempt publishes nothing and is
  /// charged as a soft one, or, with no relay connected, marked failed but
  /// left uncharged as an outage (#8516). Once it reads absent, the pool is
  /// where the recipient reads: the held wrap counts as delivered, and only
  /// the sender's withheld copy is published. Every such attempt first makes
  /// [NIP17MessageService.preSendRefusal]'s checks, as sendRumor does, so a
  /// recipient the send policy now refuses, or an offline device, ends it as
  /// it would end a publish.
  ///
  /// Every failed attempt this runs is charged to the row's retry budget
  /// here, once — a soft-unconfirmed one too — except one that reached no
  /// relay (#8516). Callers never charge the returned outcome, so the budget
  /// counts the same attempts whoever asked for them (#8628).
  ///
  /// After a full success on a one-to-one thread still latched to NIP-04, the
  /// legacy kind-4 copy goes out too, as it would have from [sendMessage]
  /// (#8506), unless the row opted out or the rumor carries structured tags.
  /// The tag check covers rows queued before the opt-out was recorded, which
  /// read as not opted out, and structured sends that never opted out.
  ///
  /// A row queued in another relay environment, or an account change during
  /// the attempt, returns a pending result without finalizing the row.
  ///
  /// Idempotent: if the row's `recipientWrapStatus` is already
  /// [OutgoingWrapStatus.sent] (a concurrent recovery raced ahead or
  /// the row was already mid-recovery), defers to [recoverSelfWrap]
  /// so the recipient wrap is never republished.
  ///
  /// Returns the underlying [NIP17SendResult] so callers can chain a
  /// per-rumor recovery and aggregate the result.
  ///
  /// Throws [StateError] if the repository or its queue DAO are not
  /// wired in. Throws [ArgumentError] if no row exists for [rumorId]
  /// or the row belongs to a different account.
  ///
  /// When a recovery for the same rumor is already in flight (a manual
  /// Resend racing the reconnect sweep), or the original [sendMessage] or
  /// [sendGroupMessage] has not finished with it, the call JOINS that attempt
  /// and returns its outcome instead of publishing a duplicate.
  ///
  /// [resetRetryBudget] zeroes the row's retry counter before dispatch. Pass
  /// `true` from the manual Resend path: each failed attempt burns the shared
  /// sweep budget, and once `retry_count` reaches the sweep's
  /// `maxRetries` the sweep abandons the row permanently — an explicit user
  /// resend is the signal to hand it back with a fresh budget.
  @useResult
  Future<NIP17SendResult> recoverFullSend({
    required String rumorId,
    bool resetRetryBudget = false,
  }) async {
    _assertInitialized();
    final dao = _outgoingDmsDao;
    if (dao == null) {
      throw StateError(
        'recoverFullSend requires the outgoing_dms queue DAO; '
        'wire OutgoingDmsDao into DmRepository before calling.',
      );
    }
    if (resetRetryBudget) {
      await _resetRetryBudget(dao: dao, rumorId: rumorId);
    }
    return _joinOrStartRecovery(
      'full:$rumorId',
      () => _recoverFullSendLocked(dao: dao, rumorId: rumorId),
    );
  }

  /// Zero [rumorId]'s retry counter for an explicit user retry.
  ///
  /// Runs before the in-flight join, so a retry that lands mid-sweep still
  /// refreshes the budget for the sweep's follow-up passes. Owner-checked
  /// first (same pattern as cancelOutgoingSend): resetRetryCount is not
  /// owner-scoped, so without the check a foreign account's row would get its
  /// budget re-armed before the locked body's ArgumentError fires. Non-fatal:
  /// a missed reset only means the sweep may give up earlier.
  Future<void> _resetRetryBudget({
    required OutgoingDmsDao dao,
    required String rumorId,
    bool Function()? isCurrent,
  }) async {
    try {
      final row = await dao.getById(rumorId);
      if (row != null &&
          row.ownerPubkey == _userPubkey &&
          _matchesDeliveryEnvironment(row) &&
          (isCurrent?.call() ?? true)) {
        await dao.resetRetryCount(rumorId);
      }
    } on Object catch (e) {
      Log.warning(
        'Failed to reset retry budget for $rumorId: $e',
        category: LogCategory.system,
      );
    }
  }

  Future<NIP17SendResult> _recoverFullSendLocked({
    required OutgoingDmsDao dao,
    required String rumorId,
  }) async {
    final owner = _userPubkey;
    final generation = _resetGeneration;
    bool isCurrent() => !_ingestSessionEnded(owner, generation);
    final row = await dao.getById(rumorId);
    if (!isCurrent()) return _queuedForDelivery(rumorId);
    if (row == null) {
      throw ArgumentError.value(
        rumorId,
        'rumorId',
        'no queued outgoing DM with this id',
      );
    }
    if (row.ownerPubkey != owner) {
      throw ArgumentError.value(
        rumorId,
        'rumorId',
        'queue row belongs to a different account',
      );
    }

    // Another environment's relays own this row (#10148); leave it queued for
    // the retry service running there.
    if (!_matchesDeliveryEnvironment(row)) {
      return _queuedForDelivery(rumorId);
    }

    _refuseStoppedDelivery(row, rumorId);

    // A hidden ticket handoff, never a message: it has its own delivery,
    // which writes no message and no conversation.
    if (DmPushTickets.isHandoffQueueRow(row)) {
      return _deliverHandoffRow(dao: dao, row: row);
    }

    // Nothing more reaches a 1:1 recipient the sender hid from DMs; their own
    // copy still goes out (#8353). A withheld row stays withheld after an
    // unblock, like a delivery the sender stopped. While the account's DM hide
    // state is not ready yet, defer without sending, withholding, or charging.
    if (row.recipientWrapStatus == OutgoingWrapStatus.withheld) {
      return recoverSelfWrap(rumorId: rumorId);
    }
    if (row.recipientWrapStatus != OutgoingWrapStatus.sent) {
      final hiddenState = _directRecipientHiddenState(row);
      if (hiddenState == true) {
        await dao.markRecipientWithheld(rumorId);
        return recoverSelfWrap(rumorId: rumorId);
      }
      if (hiddenState == null) {
        return _hiddenStatePendingDeferral;
      }
    }

    // Idempotent guard: if a concurrent recovery (or the original
    // send's partial-success path) already promoted the recipient
    // wrap to sent, defer to recoverSelfWrap so the recipient wrap
    // is never republished. The two recovery primitives share the
    // same per-row state machine; this branch keeps them composable.
    if (row.recipientWrapStatus == OutgoingWrapStatus.sent) {
      return recoverSelfWrap(rumorId: rumorId);
    }

    final Event rumor;
    try {
      final json = jsonDecode(row.rumorEventJson) as Map<String, dynamic>;
      rumor = Event.fromJson(json);
    } on Object catch (e, stackTrace) {
      // A 1:1 message's rumor carries a DM push ticket, which a parse error
      // can quote with its label cut off: only the error's type is kept.
      final described = '${e.runtimeType}';
      Log.error(
        'Failed to parse rumor JSON for $rumorId: $described',
        category: LogCategory.system,
        stackTrace: stackTrace,
      );
      // Mark both wraps failed with the parse error so the row stays
      // visible to the retry sweep with a record of why this attempt
      // produced no publish.
      await _finalizeAfterRecipientFailure(
        outgoingDao: dao,
        rumorId: rumorId,
        errorMessage: 'rumor JSON parse failed: $described',
      );
      await _chargeFailedReplay(dao: dao, rumorId: rumorId);
      return NIP17SendResult.failure('rumor JSON parse failed: $described');
    }

    // Re-resolve the recipient's kind-10050 DM inbox at retry time (10050 is
    // replaceable, so it may have changed since the original send) and route
    // the wrap there; null falls back to the default pool. Without this the
    // OK-confirm below would be satisfied by the default pool rather than the
    // recipient's own inbox — a false "confirmed" for a recipient who only
    // reads their advertised inbox. Resolution never throws (it degrades to
    // null), so it cannot abort a sweep pass.
    final (inbox, selfWrapRelays) = await (
      resolveDmInboxRelaysDetailed(row.recipientPubkey),
      _selfWrapTargetRelays(),
    ).wait;

    if (!isCurrent()) return _queuedForDelivery(rumorId);

    // Re-checked after the inbox lookup so a block (or block-then-unblock
    // that already marked the row withheld) landing while it was in flight
    // still stops this retry before anything is published (#8353).
    final rowAfterInbox = await dao.getById(rumorId);
    if (!isCurrent()) return _queuedForDelivery(rumorId);
    if (rowAfterInbox?.recipientWrapStatus == OutgoingWrapStatus.withheld) {
      return recoverSelfWrap(rumorId: rumorId);
    }
    final hiddenAfterInbox = _directRecipientHiddenState(row);
    if (hiddenAfterInbox == true) {
      await dao.markRecipientWithheld(rumorId);
      return recoverSelfWrap(rumorId: rumorId);
    }
    if (hiddenAfterInbox == null) {
      return _hiddenStatePendingDeferral;
    }

    // The sweep resolves the same inbox the send path does, so it holds the
    // same evidence and must reach the same conclusion. A thread whose only
    // traffic is a queued message the sweep drives would otherwise stay
    // latched no matter how many times we re-read the peer's kind-10050, and
    // the next foreground send would publish the twin this pass already knew
    // was unnecessary (#8519).
    //
    // Keying on the row's conversationId is safe even though recovery also
    // drives GROUP rows: only the 1:1 kind-4 receive path ever writes
    // 'nip04', so a group row can never be latched and the DAO's
    // `WHERE dm_protocol = 'nip04'` matches nothing.
    await _clearLatchOnAdvertisedInbox(row.conversationId, inbox.state);

    // Recovered group rows share the group's conversationId rather than the
    // pair id, even when no conversation row survives. A row queued after
    // Leave may have escaped its queue deletion: cancel it before sending,
    // not only before local persistence on a successful send.
    final pairParticipants = [owner, row.recipientPubkey]..sort();
    final isGroupRow =
        row.conversationId != computeConversationId(pairParticipants);
    final batchId = _groupBatchOf(row, rumor);
    if (isGroupRow && await _isLeftConversation(row.conversationId)) {
      await dao.deleteById(rumorId);
      return const NIP17SendResult.failure('group send cancelled by Leave');
    }

    // A wrap the pool accepted on an earlier held attempt is already where an
    // inbox-less recipient reads, and another one is not more likely to reach
    // an inbox we still cannot read. Only a found inbox is sent to again
    // (#10012).
    // Rows queued before the flag existed are recognized by the share sheet's
    // exact shape. A reel reply or question answer also cites a video but is a
    // DM, so it must not inherit the share sheet's feed-based eligibility.
    final isVideoShare =
        row.isVideoShare ||
        (!isGroupRow &&
            _isLegacyShareSheetRumor(
              rumor,
              recipientPubkey: row.recipientPubkey,
            ) &&
            parseCollaboratorInviteRumor(rumor) == null);
    final poolWrapId = _heldPoolWrapId(row);
    // A retry that keeps or settles on that wrap skips sendRumor, so it makes
    // sendRumor's pre-send checks here: the send policy (#176) and the offline
    // fail-fast.
    final keepsOrSettles =
        poolWrapId != null &&
        (inbox.state == DmInboxResolution.unreadable ||
            inbox.state == DmInboxResolution.absent);
    final refusal =
        _shareRefusal(isVideoShare, row.recipientPubkey) ??
        (keepsOrSettles ? await _heldRetryRefusal(rumor, row) : null);
    if (!isCurrent()) return _queuedForDelivery(rumorId);
    final isTypingMessage =
        !isGroupRow && _typingMessageKinds.contains(row.messageKind);
    final NIP17SendResult result;
    if (refusal != null) {
      result = refusal;
    } else if (poolWrapId != null &&
        inbox.state == DmInboxResolution.unreadable) {
      result = _keepHeldPoolWrap(
        rumor: rumor,
        row: row,
        poolWrapId: poolWrapId,
      );
    } else if (poolWrapId != null && inbox.state == DmInboxResolution.absent) {
      result = await _settleHeldPoolWrap(
        dao: dao,
        rumor: rumor,
        row: row,
        poolWrapId: poolWrapId,
        selfWrapRelays: selfWrapRelays,
      );
    } else {
      Event? prebuiltOwnCopy;
      // As in sendMessage: before the recipient publish, and released when
      // their relay accepts it (#11819).
      if (isTypingMessage) _typingSender.messageStarting(row.recipientPubkey);
      final publishResult = await _sendRumorWithTimeout(
        generation: generation,
        rumor: rumor,
        recipientPubkey: row.recipientPubkey,
        onRecipientAccepted: isTypingMessage
            ? () {
                if (!isCurrent()) return;
                _typingSender.messageSent(row.recipientPubkey, row.createdAt);
              }
            : null,
        targetRelays: inbox.relays,
        selfWrapTargetRelays: selfWrapRelays,
        awaitRecipientOk: true,
        // Held by the downgrade below, so no self-copy yet (#10012).
        withholdSelfWrap: inbox.state == DmInboxResolution.unreadable,
        // A group member's copy is its batch's, published once (#10016).
        onSelfWrapDue: batchId == null
            ? null
            : (wrap) => prebuiltOwnCopy ??= wrap,
        recipientWrap: _storedUnconfirmedWrap(row),
        recipientWrapNotifyRequest: await _storedNotifyRequest(owner, row),
        notifyOutgoingId: rumorId,
        publishRefusal: _beforeDirectPublish(
          isVideoShare: isVideoShare,
          isGroupRow: isGroupRow,
          recipient: row.recipientPubkey,
          owner: owner,
          generation: generation,
          rumorId: rumorId,
        ),
      );

      if (!isCurrent()) return _queuedForDelivery(rumorId);
      if (!isVideoShare &&
          !isGroupRow &&
          identical(publishResult, _hiddenRecipientRefusal)) {
        await dao.markRecipientWithheld(rumorId);
        return recoverSelfWrap(rumorId: rumorId);
      }
      if (!isVideoShare &&
          !isGroupRow &&
          identical(publishResult, _hiddenStatePendingDeferral)) {
        return _hiddenStatePendingDeferral;
      }
      // Same rule as the initial send: a default-pool `OK` is not delivery
      // when the recipient's inbox stayed unreadable. Without this the sweep
      // undoes the send path's fix — it re-resolves to null, republishes to
      // the pool, scores the OK as success and deletes the row, converging on
      // the old false-`delivered` outcome one sweep later (#7317).
      //
      // `dao` is non-null here (guarded above), so unlike `sendMessage` there
      // is always a row to preserve.
      final delivered = await _holdFallbackPoolDelivery(
        owner: owner,
        outgoingDao: dao,
        rowId: rumorId,
        rowStatus: row.recipientWrapStatus,
        published: publishResult,
        inboxState: inbox.state,
      );
      result = batchId != null && delivered is NIP17SendSuccess
          ? _withOwnCopyOutcome(
              delivered,
              published: (await _ensureBatchOwnCopy(
                dao: dao,
                row: row,
                sendBatchId: batchId,
                rumor: rumor,
                selfWrapRelays: selfWrapRelays,
                prebuiltSelfWrap: prebuiltOwnCopy,
                deliveredHere: true,
              )).success,
            )
          : delivered;
    }

    if (!isCurrent()) return _queuedForDelivery(rumorId);
    var finalized = result;
    if (result.success) {
      // Mirror sendMessage's happy-path transaction: persist
      // direct_messages + conversation upsert + queue finalize
      // atomically so a watcher never sees a window where the message
      // is in neither table, and so a partial delivery preserves the
      // retry row.
      try {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        var persistedLocally = false;
        var rowGone = false;
        String? protocol;
        await _conversationsDao.runInTransaction(() async {
          // Cancel interlock: the queue row may be gone by the time this
          // publish lands — the user deleted the send (cancelOutgoingSend),
          // or a concurrent recovery of the same rumor already finalized
          // (and persisted) it. The wire copy is out — receiver dedup keeps
          // it single — but do NOT resurrect the message or the conversation
          // from a row that no longer exists: for a cancel the user said
          // "give up", and for a concurrent recovery the winner has already
          // persisted the message.
          final liveRow = await dao.getById(rumorId);
          if (!isCurrent()) return;
          if (liveRow == null) {
            Log.info(
              'Recovered publish for $rumorId landed after the queue row '
              'was already removed (cancelled, or finalized by a concurrent '
              'recovery); skipping local persist.',
              category: LogCategory.system,
            );
            rowGone = true;
            return;
          }
          if (!_isLiveDelivery(liveRow)) {
            // The sender stopped this delivery while the publish was on the
            // wire, and it landed anyway. This member has the message now, so
            // the record saying otherwise goes; the message it described is
            // already stored, which is why the row was kept at all.
            await dao.deleteById(rumorId);
            Log.info(
              'Recovered publish for $rumorId landed after the sender '
              'stopped that delivery; dropped its stopped-delivery record.',
              category: LogCategory.system,
            );
            return;
          }
          // A group row queued just after the user left escaped the leave,
          // which takes queued sends with it. It goes now, and the group stays
          // out rather than coming back unable to hear its members (#10150).
          if (isGroupRow && await _isLeftConversation(row.conversationId)) {
            await dao.deleteById(rumorId);
            Log.info(
              'Recovered publish for $rumorId landed in group '
              '${row.conversationId}, which the user left; dropped its row '
              'and skipped the local persist.',
              category: LogCategory.system,
            );
            return;
          }

          // Sibling dedup: a group send persists ONE local message for the
          // whole batch (keyed to the first confirmed sibling). When a later
          // sibling row of the same batch is recovered, the message is
          // already there — only finalize the queue row. Match on the queue
          // row's durable batch id (stamped at enqueue). Rows enqueued by a
          // build before send_batch_id existed carry null; those fall back to
          // the legacy `(content, createdAt ±5s)` window so an in-flight
          // legacy batch still dedups (its persisted winner is likewise
          // null-batch, so the two reconcile on the same tuple).
          final batchId = row.sendBatchId;
          final alreadyPersisted =
              isGroupRow &&
              (batchId != null
                  ? await _directMessagesDao.hasMessageWithSendBatchId(
                      batchId: batchId,
                      ownerPubkey: owner,
                    )
                  : await _directMessagesDao.hasMatchingMessage(
                      conversationId: row.conversationId,
                      senderPubkey: owner,
                      content: row.content,
                      createdAt: row.createdAt,
                      ownerPubkey: owner,
                      // Matches our OWN persisted send, not a cross-protocol
                      // twin, so the arrival-shape filter does not apply.
                      counterpart: DmDedupCounterpart.unconstrained,
                    ));

          if (!alreadyPersisted) {
            await _directMessagesDao.insertMessage(
              id: result.rumorEventId!,
              conversationId: row.conversationId,
              senderPubkey: owner,
              content: row.content,
              // The rumor's canonical timestamp (row.createdAt mirrors it),
              // NOT recovery-time `now` — keeps the bubble from jumping.
              createdAt: row.createdAt,
              giftWrapId: result.messageEventId!,
              messageKind: row.messageKind,
              replyToId: row.replyToId,
              // Carry the row's send label onto the persisted message so a
              // later group sibling's recovery dedups against it (null only
              // for legacy rows).
              sendBatchId: batchId,
              // Reconstruct tagsJson from the rebuilt rumor so a recovered
              // row hydrates the same read-time-derived fields (e.g.
              // sharedVideoRef from a NIP-18 q tag) as the happy-path send.
              // Without this the queue-recovery row drops its tags and the
              // sender loses the shared-video reference locally. This
              // intentionally also persists the rumor's leading recipient
              // `p` tag, matching the receive path, not the happy-path 1:1
              // send which stores only its own rumorTags. The `p` tags are
              // read back as the message's room ([_deletionWrapRecipients]).
              tagsJson: rumor.tags.isEmpty ? null : jsonEncode(rumor.tags),
              subject: dmSubjectOfTags(rumor.tags),
              ownerPubkey: owner,
            );
          }

          final existing = await _conversationsDao.getConversation(
            row.conversationId,
            ownerPubkey: owner,
          );
          final rumorSubject = dmSubjectOfTags(rumor.tags);
          final roomSubject = rumorSubject == null
              ? null
              : await _roomSubjectAfterStoring(
                  conversationId: row.conversationId,
                  ownerPubkey: owner,
                  messageSubject: rumorSubject,
                );
          // Preserve the existing conversation's topology — a group row
          // recovered through this path must NOT rewrite the group as a
          // 1:1 (participants reduced to [self, recipient], isGroup false),
          // which corrupted the thread for every future render and send.
          // With no surviving conversation row, reconstruct the membership
          // from the rumor's p-tags (the other members) for group rows, or
          // fall back to the plain pair for 1:1 rows.
          final String participantsJson;
          final bool isGroup;
          if (existing != null) {
            participantsJson = existing.participantPubkeys;
            isGroup = existing.isGroup;
          } else if (isGroupRow) {
            final members = <String>{
              owner,
              row.recipientPubkey,
              for (final tag in rumor.tags)
                if (tag.length >= 2 && tag[0] == 'p') tag[1],
            }.toList()..sort();
            participantsJson = jsonEncode(members);
            isGroup = true;
          } else {
            participantsJson = jsonEncode(pairParticipants);
            isGroup = false;
          }
          // Mirror sendMessage: a conversation with no protocol yet becomes
          // NIP-17 once we publish a NIP-17 message ourselves (#3663). A
          // thread latched to nip04 keeps it, so the kind-4 copy below can
          // still go out.
          final nextProtocol = existing?.dmProtocol ?? 'nip17';
          protocol = nextProtocol;
          if (!alreadyPersisted || existing == null) {
            await _upsertSentConversationAndMarkRead(
              id: row.conversationId,
              participantPubkeys: participantsJson,
              isGroup: isGroup,
              createdAt: existing?.createdAt ?? now,
              lastMessageId: alreadyPersisted ? null : result.rumorEventId,
              lastMessageContent: row.content,
              lastMessageTimestamp: row.createdAt,
              lastMessageSenderPubkey: owner,
              ownerPubkey: owner,
              dmProtocol: nextProtocol,
              subject: roomSubject,
            );
          }

          if (!isGroupRow) {
            await _directMessagesDao.markRecipientAccepted(
              ownerPubkey: row.ownerPubkey,
              rumorId: rumorId,
              environment: _environment ?? '',
            );
          }
          finalized = _withRecordedOwnCopy(result, liveRow);
          await _finalizeAfterRecipientSuccess(
            outgoingDao: dao,
            rumorId: rumorId,
            result: finalized,
            owner: owner,
          );
          // Throwing rolls the finalize back so the old account's row stays
          // queued for its own session.
          if (!isCurrent()) throw StateError('Account changed during recovery');
          persistedLocally = true;
        });
        // A delete took the batch while this publish was on the wire.
        if (rowGone &&
            batchId != null &&
            result.selfWrapPublished != true &&
            isCurrent()) {
          await _restoreOwnCopyRow(
            dao: dao,
            conversationId: row.conversationId,
            ownerPubkey: row.ownerPubkey,
            sendBatchId: batchId,
            rumor: rumor,
            recipientPubkey: row.recipientPubkey,
          );
        }

        // Guarded: the interlock's early return above skips the persist, and
        // logging success for it made the race read as a delivered-and-saved
        // message in field logs.
        if (persistedLocally) {
          Log.debug(
            'Recovered full send and persisted locally in conversation '
            '${row.conversationId}',
            category: LogCategory.system,
          );
          _settleNotifyDetached(owner, finalized.messageEventId);
        }

        // The original send fires the kind-4 copy only after its own persist,
        // which never ran for a send the sweep recovers, so without this the
        // copy was never sent at all (#8506). Honor the durable opt-out and
        // keep the plain-text tag check for legacy rows and structured sends.
        if (persistedLocally &&
            !row.skipNip04Fallback &&
            !isGroupRow &&
            protocol != 'nip17') {
          if (_isPlainTextRumor(
            rumor,
            recipientPubkey: row.recipientPubkey,
            replyToId: row.replyToId,
          )) {
            _fireNip04Copy(
              recipientPubkey: row.recipientPubkey,
              content: row.content,
              messageId: result.rumorEventId!,
              conversationId: row.conversationId,
              replyToId: row.replyToId,
            );
          } else {
            Log.info(
              'NIP-04 fallback: no legacy kind-4 copy for recovered message '
              '$rumorId to ${pubkeyForLogs(row.recipientPubkey)} — it is not '
              'a plain-text message',
              category: LogCategory.system,
            );
          }
        }
      } on Object catch (e, stackTrace) {
        if (isCurrent()) {
          Log.error(
            'Failed to persist recovered send locally for $rumorId: $e',
            category: LogCategory.system,
            error: e,
            stackTrace: stackTrace,
          );
        } else {
          Log.info(
            'Recovered send for $rumorId was rolled back: the account changed '
            'before it was recorded; the row stays queued for that account',
            category: LogCategory.system,
          );
        }
        // The publish landed but the local persist failed. The transaction
        // rolled the queue transition back with the message, so the row
        // keeps its status and the retry sweep re-drives it; receivers drop
        // the replay by its rumor id. Unless the account changed, the attempt
        // spends retry budget, so a persist failure that keeps recurring
        // stops being republished once the budget runs out. The row then shows
        // as failed with Resend,
        // although the recipient has the message. The charge is a write of
        // its own, so if the database cannot record it either, the sweep
        // keeps re-driving the row. Don't rethrow: the caller still gets the
        // success result.
        if (isCurrent()) await _chargeFailedReplay(dao: dao, rumorId: rumorId);
      }
    } else if (result.blocked) {
      // A confirmed policy block is terminal, not a transient error.
      // _finalizeAfterRecipientBlocked discards or retains the row per the
      // block's disposition, so the retry sweep stops re-attempting a send the
      // gate refuses every time. This attempt delivered nothing.
      await _finalizeAfterRecipientBlocked(
        outgoingDao: dao,
        rumorId: rumorId,
        result: result,
      );
    } else if (result.retryablePending) {
      // Soft retry: frame written with no OK yet, an attempt held on an
      // unreadable inbox (published or not), or a pre-publish wrap build
      // timeout while a human-gated signer approval may still be pending. Keep
      // the row's status (a pending row stays a plain optimistic bubble, not a
      // red failure) and let the next sweep re-drive it; only bump the retry
      // count so it eventually exhausts.
      await _finalizeAfterRecipientUnconfirmed(
        outgoingDao: dao,
        rumorId: rumorId,
        unconfirmedWrap: _unconfirmedWrapOf(result),
      );
    } else {
      await _finalizeAfterRecipientFailure(
        outgoingDao: dao,
        rumorId: rumorId,
        errorMessage: result.error ?? 'Unknown publish failure',
        reachedNoRelay: result.reachedNoRelay,
        wrapRefused: result.recipientWrapRefused,
        unconfirmedWrap: _unconfirmedWrapOf(result),
      );
      // An attempt that reached no relay is an outage on our side, not a
      // failed attempt, so it stays free (#8516).
      if (!result.reachedNoRelay) {
        if (isCurrent()) await _chargeFailedReplay(dao: dao, rumorId: rumorId);
      }
    }

    return finalized;
  }

  /// Watches the durable outgoing DM queue for collaborator invites whose
  /// recipient delivery still needs recovery.
  ///
  /// An invite whose original [sendMessage] attempt is still running is left
  /// out until that attempt ends: its row is `pending` either way, and only
  /// a send that ended without delivering needs the user (#10005).
  ///
  /// Returns an empty stream when the queue DAO is not wired or the
  /// repository has not been scoped to an authenticated owner yet.
  Stream<List<PendingCollaboratorInviteGroup>>
  watchPendingCollaboratorInviteGroups() {
    final dao = _outgoingDmsDao;
    final ownerPubkey = _ownerPubkey;
    if (dao == null || ownerPubkey == null) {
      return Stream.value(const <PendingCollaboratorInviteGroup>[]);
    }

    return Stream<List<PendingCollaboratorInviteGroup>>.multi((controller) {
      void emit(List<OutgoingDm> rows) =>
          controller.add(_groupPendingCollaboratorInvites(rows, ownerPubkey));

      final rowsSubscription = dao
          .watchAllForOwner(ownerPubkey)
          .listen(emit, onError: controller.addError, onDone: controller.close);
      // A send starting or settling changes the answer without necessarily
      // touching the queue. Re-read instead of regrouping the last watched
      // snapshot: a send that just delivered has already deleted its row, but
      // the watch has not re-run yet, so that snapshot would flash the invite
      // as pending.
      final inFlightSubscription = _originalSendsInFlightChanged.stream.listen((
        _,
      ) async {
        try {
          final rows = await dao.getAllForOwner(ownerPubkey);
          if (!controller.isClosed) emit(rows);
        } on Object catch (error, stackTrace) {
          if (!controller.isClosed) controller.addError(error, stackTrace);
        }
      });
      controller.onCancel = () => Future.wait([
        rowsSubscription.cancel(),
        inFlightSubscription.cancel(),
      ]);
    });
  }

  List<PendingCollaboratorInviteGroup> _groupPendingCollaboratorInvites(
    List<OutgoingDm> rows,
    String ownerPubkey,
  ) {
    final pending = rows
        .map((row) => _tryParsePendingCollaboratorInvite(row, ownerPubkey))
        .whereType<PendingCollaboratorInvite>()
        .where((invite) => invite.requiresRecipientRecovery)
        .where((invite) => !_originalSendsInFlight.contains(invite.rumorId))
        .toList(growable: false);

    final grouped = <String, List<PendingCollaboratorInvite>>{};
    for (final invite in pending) {
      grouped.putIfAbsent(invite.videoAddress, () => []).add(invite);
    }

    final groups =
        grouped.entries
            .map((entry) {
              final invites = entry.value.toList(growable: false)
                ..sort((a, b) => a.queuedAt.compareTo(b.queuedAt));
              final first = invites.first;
              return PendingCollaboratorInviteGroup(
                creatorPubkey: first.creatorPubkey,
                videoAddress: first.videoAddress,
                title: first.title,
                thumbnailUrl: first.thumbnailUrl,
                relayHint: first.relayHint,
                invites: invites,
              );
            })
            .toList(growable: false)
          ..sort(
            (a, b) =>
                b.invites.first.queuedAt.compareTo(a.invites.first.queuedAt),
          );

    return groups;
  }

  /// Retries the given queued collaborator invites by replaying their original
  /// rumors through [recoverFullSend].
  Future<CollaboratorInviteRetrySummary> retryPendingCollaboratorInvites(
    Iterable<PendingCollaboratorInvite> invites,
  ) async {
    final matchingInvites = invites
        .where((invite) => invite.requiresRecipientRecovery)
        .toList(growable: false);
    if (matchingInvites.isEmpty) {
      return const CollaboratorInviteRetrySummary(
        attemptedCount: 0,
        successCount: 0,
        failureCount: 0,
      );
    }

    var attempted = 0;
    var success = 0;
    var blocked = 0;
    var failure = 0;
    for (final invite in matchingInvites) {
      attempted++;
      try {
        // A banner tap is an explicit retry: like Resend, it hands the row
        // back to the sweep with a fresh budget (#8628).
        final result = await recoverFullSend(
          rumorId: invite.rumorId,
          resetRetryBudget: true,
        );
        if (result.success) {
          success++;
        } else if (result.blocked) {
          // A blocked result is terminal: recoverFullSend has already settled
          // the row, for a #176 policy block or for an invite addressed to its
          // own creator (#8363), so the invite is neither delivered nor
          // retryable. Count it apart from transient failures so the banner
          // does not report it as "still needs to send".
          blocked++;
          Log.warning(
            'Collaborator invite refused for rumor ${invite.rumorId} '
            '(recipient=${pubkeyForLogs(invite.collaboratorPubkey)}, '
            'video=${invite.videoAddress}): ${result.error}',
            category: LogCategory.system,
          );
        } else {
          failure++;
          Log.warning(
            'Collaborator invite retry failed for rumor ${invite.rumorId} '
            '(recipient=${pubkeyForLogs(invite.collaboratorPubkey)}, '
            'video=${invite.videoAddress}): ${result.error}',
            category: LogCategory.system,
          );
        }
      } on Object catch (error, stackTrace) {
        if (error is ArgumentError) {
          // recoverFullSend throws ArgumentError when the queue row is missing
          // or owned by another account. A concurrent drain sweep
          // recovering/deleting the row between the banner's read and this
          // retry is an expected race, not a defect — terminal for this
          // invite, so skip it without a Crashlytics report (mirrors
          // OutgoingDmRetryService's dispatch-error policy).
          Log.warning(
            'Skipping collaborator invite ${invite.rumorId}: $error',
            category: LogCategory.system,
          );
          continue;
        }
        failure++;
        Log.error(
          'Collaborator invite retry threw for rumor ${invite.rumorId} '
          '(recipient=${pubkeyForLogs(invite.collaboratorPubkey)}, '
          'video=${invite.videoAddress}): $error',
          category: LogCategory.system,
          error: error,
          stackTrace: stackTrace,
        );
        _errorReporter?.call(
          error,
          stackTrace,
          site: DmRepositoryReportableSites
              .retryPendingCollaboratorInviteUnexpectedThrow,
        );
      }
    }

    return CollaboratorInviteRetrySummary(
      attemptedCount: attempted,
      successCount: success,
      failureCount: failure,
      blockedCount: blocked,
    );
  }

  /// Finds queued collaborator invites for a specific video and retries the
  /// unresolved rows whose collaborator pubkeys match [collaboratorPubkeys].
  Future<CollaboratorInviteRetrySummary>
  retryPendingCollaboratorInvitesForVideo({
    required String videoAddress,
    Iterable<String> collaboratorPubkeys = const [],
  }) async {
    final groups = await watchPendingCollaboratorInviteGroups().first;
    final targetPubkeys = collaboratorPubkeys.toSet();
    final targetAddress = canonicalCollaboratorInviteVideoAddress(videoAddress);
    final matchingInvites = groups
        .where((group) => group.videoAddress == targetAddress)
        .expand((group) => group.invites)
        .where((invite) {
          if (targetPubkeys.isEmpty) return true;
          return targetPubkeys.contains(invite.collaboratorPubkey);
        })
        .toList(growable: false);

    return retryPendingCollaboratorInvites(matchingInvites);
  }

  /// Cancel a queued outgoing DM: drop its `outgoing_dms` row so the failed
  /// bubble disappears and the retry sweep never re-drives it. The user's
  /// explicit "give up" on a send that keeps failing.
  ///
  /// One kind of row is kept rather than dropped: an unreached member of a
  /// group message that is already stored. That bubble stays for the members
  /// who have the message, and the row is then the only record that this
  /// member does not. It is marked [OutgoingWrapStatus.cancelled], which the
  /// sweep and both recovery paths refuse (#8180).
  ///
  /// Idempotent: a missing row (already delivered, already dropped, or swept
  /// away) and a row already on record as stopped are both a no-op returning
  /// `false`; returns `true` when this call dropped the row or put it on
  /// record. A replay already in flight for the row settles in its own
  /// transaction ([recoverFullSend]): if it lands, a dropped row does not
  /// resurrect the message locally and a stopped record is removed, because
  /// that member now has the message; if it fails, the record stays as it is.
  /// Throws [StateError] if the queue DAO is not wired in, and
  /// [ArgumentError] if the row belongs to a different account (never
  /// delete another identity's queued send).
  Future<bool> cancelOutgoingSend({required String rumorId}) async {
    _assertInitialized();
    final dao = _outgoingDmsDao;
    if (dao == null) {
      throw StateError(
        'cancelOutgoingSend requires the outgoing_dms queue DAO; '
        'wire OutgoingDmsDao into DmRepository before calling.',
      );
    }
    var stopped = false;
    // One transaction, so the row cannot change between the read that decides
    // what happens to it and the write.
    await _conversationsDao.runInTransaction<void>(() async {
      final row = await dao.getById(rumorId);
      if (row == null) return;
      if (row.ownerPubkey != _userPubkey) {
        throw ArgumentError.value(
          rumorId,
          'rumorId',
          'queue row belongs to a different account',
        );
      }
      // Already on record as stopped: a second stop must not remove it.
      if (!_isLiveDelivery(row)) return;
      if (await _stoppedRowKeepsItsRecord(row)) {
        await dao.markRecipientCancelled(rumorId);
      } else {
        await dao.deleteById(rumorId);
      }
      stopped = true;
    });
    return stopped;
  }

  /// Stop delivering a group message to a member held on an unreadable
  /// inbox once its retries ran out (#10012), leaving the record
  /// [cancelOutgoingSend] leaves, so the bubble reads "Not sent to everyone"
  /// instead of "Failed to send".
  ///
  /// Only a held member ([_heldPoolWrapId]) whose inbox is still unreadable
  /// is stopped, for a group message stored for the members who have it.
  /// Its retries must be spent (`retryCount` of at least [maxRetries]), with
  /// no recovery running. The call then returns `true`.
  /// Anything else is left as it is and returns `false`:
  /// a missing row, a delivery already stopped, a member that is not held or
  /// still has retries (as after a Resend) or a recovery running, a 1:1
  /// message, and a group message no member has, which all keep "Failed to
  /// send".
  ///
  /// Throws [StateError] if the queue DAO is not wired in, and
  /// [ArgumentError] if the row belongs to a different account.
  Future<bool> stopHeldMemberDelivery({
    required String rumorId,
    required int maxRetries,
  }) async {
    _assertInitialized();
    final dao = _outgoingDmsDao;
    if (dao == null) {
      throw StateError(
        'stopHeldMemberDelivery requires the outgoing_dms queue DAO; '
        'wire OutgoingDmsDao into DmRepository before calling.',
      );
    }
    Future<bool> eligible(OutgoingDm? row) async {
      if (row == null) return false;
      if (row.ownerPubkey != _userPubkey) {
        throw ArgumentError.value(
          rumorId,
          'rumorId',
          'queue row belongs to a different account',
        );
      }
      if (!_isLiveDelivery(row) || _heldPoolWrapId(row) == null) return false;
      // Retries left, or one running now: the delivery is still in progress.
      if (row.retryCount < maxRetries ||
          _recoveriesInFlight.containsKey('full:${row.id}')) {
        return false;
      }
      return _stoppedRowKeepsItsRecord(row);
    }

    final candidate = await dao.getById(rumorId);
    if (!await eligible(candidate)) return false;
    // The pool wrap survives a later failed publish to a found inbox. It
    // proves a past held attempt, not that unreadability still explains this
    // failure. Keep Resend when the inbox can now be read. Resolve outside
    // the transaction so network waits never hold a database write lock.
    final inbox = await resolveDmInboxRelaysDetailed(
      candidate!.recipientPubkey,
    );
    if (inbox.state != DmInboxResolution.unreadable) return false;

    var stopped = false;
    await _conversationsDao.runInTransaction<void>(() async {
      final row = await dao.getById(rumorId);
      // A Resend or cancellation may have changed the row during the lookup.
      if (!await eligible(row)) return;
      stopped = await dao.markRecipientCancelled(rumorId);
    });
    return stopped;
  }

  /// Cancel every queued row of the send batch containing [rumorId] — the
  /// group-send counterpart of [cancelOutgoingSend], for deleting a message.
  ///
  /// A group send enqueues one row per recipient, all stamped with the same
  /// durable `sendBatchId` (the identity [sendGroupMessage] assigns and the
  /// recovery path dedups on). Deleting a partially delivered group bubble
  /// must drop ALL of them: the persisted bubble carries the first confirmed
  /// sibling's rumor id, whose own row is already gone, so cancelling just
  /// that id leaves pending and failed siblings for the retry sweep to
  /// re-publish — and a surviving delivered-awaiting-self-wrap row would
  /// re-persist the deleted message on the sender's own devices via the
  /// self-wrap recovery.
  ///
  /// A sibling whose recipient has not received the message is kept as an
  /// [OutgoingWrapStatus.cancelled] record instead, when the batch's message
  /// is stored — see [cancelOutgoingSend]. A sibling that only awaits the
  /// sender's own copy is dropped as before.
  ///
  /// [rumorId] may be a live queue row's id or the persisted batch winner's
  /// message id; the batch identity is resolved from whichever exists.
  /// Returns the number of rows stopped, dropped or kept as a record (`0`
  /// when nothing matched — already delivered everywhere, already cancelled,
  /// or not ours). A 1:1 row has no siblings and cancels exactly itself.
  ///
  /// Throws [StateError] if the queue DAO is not wired in, and
  /// [ArgumentError] if the queue row belongs to a different account (a
  /// foreign persisted message resolves to `0` instead, matching
  /// [deleteMessageForEveryone]'s sender-only contract enforced upstream).
  Future<int> cancelOutgoingBatch({required String rumorId}) async {
    _assertInitialized();
    final owner = _ownerPubkey!;
    final dao = _outgoingDmsDao;
    if (dao == null) {
      throw StateError(
        'cancelOutgoingBatch requires the outgoing_dms queue DAO; '
        'wire OutgoingDmsDao into DmRepository before calling.',
      );
    }

    final String conversationId;
    final int createdAt;
    final String content;
    // The durable batch id when available; null for a legacy (pre-column)
    // in-flight batch, which falls back to the `(createdAt, content)` tuple.
    final String? batchId;
    var row = await dao.getById(rumorId);
    if (row != null) {
      if (row.ownerPubkey != _userPubkey) {
        throw ArgumentError.value(
          rumorId,
          'rumorId',
          'queue row belongs to a different account',
        );
      }
      final pairParticipants = [_userPubkey, row.recipientPubkey]..sort();
      if (row.conversationId == computeConversationId(pairParticipants)) {
        // A settled withheld row is the record behind a persisted "Not sent"
        // bubble; keep it intact for deleteMessageForEveryone so deletion
        // routes only to the sender's own devices and
        // _dropStoppedDeliveryRecords removes it once confirmed (#8353).
        if (row.recipientWrapStatus == OutgoingWrapStatus.withheld &&
            (row.selfWrapStatus == OutgoingWrapStatus.sent ||
                await _directMessagesDao.getMessageById(
                      rumorId,
                      ownerPubkey: owner,
                    ) !=
                    null)) {
          return 0;
        }
        // 1:1 rows have no siblings.
        await dao.deleteById(rumorId);
        return 1;
      }
      conversationId = row.conversationId;
      createdAt = row.createdAt;
      content = row.content;
      batchId = row.sendBatchId;
    } else {
      // No queue row — the bubble may be the persisted group winner whose
      // own row was deleted on confirm. Resolve the batch identity from the
      // persisted message instead.
      final message = await _directMessagesDao.getMessageById(
        rumorId,
        ownerPubkey: owner,
      );
      if (message != null) {
        if (message.senderPubkey != _userPubkey) return 0;
        conversationId = message.conversationId;
        createdAt = message.createdAt;
        content = message.content;
        batchId = message.sendBatchId;
      } else {
        // A queue-only group bubble exposes the shared wire rumor id, while
        // each durable row is keyed by its per-recipient queue handle. Resolve
        // one sibling from the stored rumor before expanding the whole batch.
        row = await dao.getByRumorId(
          rumorId: rumorId,
          ownerPubkey: _userPubkey,
        );
        if (row == null) return 0;
        conversationId = row.conversationId;
        createdAt = row.createdAt;
        content = row.content;
        batchId = row.sendBatchId;
      }
    }

    var cancelled = 0;
    // One transaction for the whole batch, for the same reason as
    // [cancelOutgoingSend].
    await _conversationsDao.runInTransaction<void>(() async {
      final rows = await dao.getForConversation(
        conversationId: conversationId,
        ownerPubkey: _userPubkey,
      );
      for (final sibling in rows) {
        final isSibling = batchId != null
            ? sibling.sendBatchId == batchId
            : sibling.createdAt == createdAt && sibling.content == content;
        if (!isSibling) continue;
        // Already on record as stopped by an earlier cancel.
        if (!_isLiveDelivery(sibling)) continue;
        if (await _stoppedRowKeepsItsRecord(sibling)) {
          await dao.markRecipientCancelled(sibling.id);
        } else {
          await dao.deleteById(sibling.id);
        }
        cancelled++;
      }
    });
    return cancelled;
  }

  /// Whether stopping [row] must leave a record behind instead of dropping it.
  ///
  /// True for an unreached member of a group message whose bubble is stored
  /// and still shown. Without the row nothing says that member never got the
  /// message, and the bubble reads as delivered to everyone (#8180).
  ///
  /// False for a 1:1 row, whose bubble is the row itself while its recipient
  /// is unreached; for a group batch nobody has received, for the same
  /// reason; for a member who has the message and only lacks the sender's own
  /// copy; and for a policy-blocked row, which keeps its existing handling.
  ///
  /// The message is found by the row's rumor id, which every sibling of a
  /// batch has shared since the fix for #8188. A batch queued before that,
  /// where each sibling carries its own rumor and the stored message the
  /// first confirmed one's, is not matched and is dropped as before.
  Future<bool> _stoppedRowKeepsItsRecord(OutgoingDm row) async {
    if (row.recipientWrapStatus != OutgoingWrapStatus.pending &&
        row.recipientWrapStatus != OutgoingWrapStatus.failed) {
      return false;
    }
    final pair = [_userPubkey, row.recipientPubkey]..sort();
    if (row.conversationId == computeConversationId(pair)) return false;
    final message = await _directMessagesDao.getMessageById(
      row.rumorId,
      ownerPubkey: _ownerPubkey,
    );
    if (message == null || message.senderPubkey != _userPubkey) return false;
    // Mirrors the thread query: a retraction that is not yet confirmed for
    // every recipient keeps the bubble on screen, a confirmed one removes it.
    return !message.isDeleted ||
        DirectMessagesDao.retractionsShownToSender.contains(
          message.deletionPublishStatus,
        );
  }

  /// Whether [row] is a 1:1 message to someone the sender hid from DMs
  /// ([isDmRecipientHidden]), or `null` when that account's DM hide state is
  /// not ready yet. Group rows, video shares and ticket handoffs answer false:
  /// each has its own rule.
  bool? _directRecipientHiddenState(OutgoingDm row) {
    if (row.isVideoShare ||
        DmPushTickets.isHandoffQueueRow(row) ||
        row.conversationId !=
            computeConversationId(
              [row.ownerPubkey, row.recipientPubkey]..sort(),
            )) {
      return false;
    }
    return _dmHiddenState(row.recipientPubkey, owner: row.ownerPubkey);
  }

  bool? _dmHiddenState(String recipient, {String? owner}) {
    if (_isSelf(recipient)) return false;
    final check = isDmRecipientHidden;
    if (check == null) return false;
    final account = owner ?? _ownerPubkey;
    if (account == null || account.isEmpty) return null;
    return check(account, recipient);
  }

  /// What a send to a recipient hidden from DMs returns when no queue row can
  /// keep the sender's own copy owed (#8353).
  static const _hiddenRecipientRefusal = NIP17SendResult.blocked(
    'Recipient is hidden from DMs',
    disposition: NIP17BlockedSendDisposition.retain,
  );

  /// Returned when the active account's DM hide state is not ready yet (e.g.
  /// mid-switch or while a DM-hide write commits), so a send or sweep defers
  /// without publishing, withholding, or charging retry budget.
  static const _hiddenStatePendingDeferral = NIP17SendResult.failure(
    'DM hide state not ready for account',
    reachedNoRelay: true,
  );

  /// Settles a withheld 1:1 row once its own copy landed (#8353): the message
  /// joins the sender's history, and the row stays as the record behind its
  /// "Not sent" bubble.
  ///
  /// [reportedEventId] is the self-wrap gift-wrap event id `publishSelfWrap`
  /// published (distinct from `rumor.id` so `DirectMessagesDao` does not
  /// classify the NIP-17 row as NIP-04).
  Future<void> _recordWithheldOwnCopy({
    required OutgoingDmsDao dao,
    required OutgoingDm row,
    required Event rumor,
    required String reportedEventId,
  }) async {
    final owner = row.ownerPubkey;
    await _conversationsDao.runInTransaction<void>(() async {
      await _directMessagesDao.insertMessage(
        id: rumor.id,
        conversationId: row.conversationId,
        senderPubkey: owner,
        content: row.content,
        createdAt: row.createdAt,
        giftWrapId: reportedEventId,
        messageKind: row.messageKind,
        replyToId: row.replyToId,
        sendBatchId: row.sendBatchId,
        tagsJson: rumor.tags.isEmpty ? null : jsonEncode(rumor.tags),
        ownerPubkey: owner,
      );
      final existing = await _conversationsDao.getConversation(
        row.conversationId,
        ownerPubkey: owner,
      );
      if (existing == null) {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        await _upsertSentConversationAndMarkRead(
          id: row.conversationId,
          participantPubkeys: jsonEncode(
            [owner, row.recipientPubkey]..sort(),
          ),
          isGroup: false,
          createdAt: now,
          lastMessageId: rumor.id,
          lastMessageContent: row.content,
          lastMessageTimestamp: row.createdAt,
          lastMessageSenderPubkey: owner,
          ownerPubkey: owner,
          dmProtocol: 'nip17',
        );
      }
      await dao.markSelfWrapStatus(
        id: row.id,
        status: OutgoingWrapStatus.sent,
        eventId: reportedEventId,
      );
    });
  }

  /// Whether [row] is still a delivery in progress: present, and not one the
  /// sender stopped.
  ///
  /// A stopped row is kept only as a record (see [cancelOutgoingSend]), so a
  /// re-read that asks "is this delivery still mine to finish?" gets the same
  /// answer for it as for a row that is gone.
  static bool _isLiveDelivery(OutgoingDm? row) =>
      row != null && row.recipientWrapStatus != OutgoingWrapStatus.cancelled;

  /// Refuses to recover a delivery the sender stopped.
  ///
  /// Refused the way a missing row is, which is how every caller already
  /// reads a cancelled send.
  static void _refuseStoppedDelivery(OutgoingDm row, String rumorId) {
    if (_isLiveDelivery(row)) return;
    throw ArgumentError.value(
      rumorId,
      'rumorId',
      'the sender stopped this delivery',
    );
  }

  /// Drops the records of stopped deliveries for the message [rumorId], once
  /// its bubble has left the thread and they have nothing left to describe.
  ///
  /// Non-rethrowing: the retraction it follows is already settled, and a
  /// leftover row is inert (no query re-drives it, no bubble is built from
  /// it) and goes with the conversation or the account at the latest.
  Future<void> _dropStoppedDeliveryRecords({
    required String rumorId,
    required String conversationId,
  }) async {
    final dao = _outgoingDmsDao;
    if (dao == null) return;
    try {
      final rows = await dao.getForConversation(
        conversationId: conversationId,
        ownerPubkey: _userPubkey,
      );
      for (final row in rows) {
        if (row.rumorId == rumorId &&
            (row.recipientWrapStatus == OutgoingWrapStatus.cancelled ||
                row.recipientWrapStatus == OutgoingWrapStatus.withheld)) {
          await dao.deleteById(row.id);
        }
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to drop the stopped-delivery records of $rumorId after its '
        'retraction was confirmed: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Observe this 1:1 delivery under the same account and relay environment.
  ///
  /// Emits [DmDeliveryState.cancelled] when [ownerPubkey] is not the signed-in
  /// account or the repository is disposed.
  Stream<DmDeliveryState> watchDeliveryState({
    required String ownerPubkey,
    required String rumorId,
  }) {
    if (ownerPubkey != _userPubkey || _disposed) {
      return Stream.value(DmDeliveryState.cancelled);
    }
    return _directMessagesDao.watchDeliveryState(
      ownerPubkey: ownerPubkey,
      rumorId: rumorId,
      environment: _environment,
    );
  }

  /// Apply the queue-row transition for a successful per-recipient
  /// rumor publish. Shared between [sendMessage] and [sendGroupMessage]
  /// so both call sites agree on the partial-vs-full delivery
  /// bookkeeping. The caller is responsible for invoking this inside
  /// the same transaction that persists the local message row.
  ///
  /// Marks the alert request of the delivered wrap delivered first, so a
  /// rollback of that transaction takes it back too.
  Future<void> _finalizeAfterRecipientSuccess({
    required OutgoingDmsDao outgoingDao,
    required String rumorId,
    required NIP17SendResult result,
    required String owner,
  }) async {
    await _markNotifyDelivered(owner, result.messageEventId);
    if (result.selfWrapPublished == true) {
      await outgoingDao.deleteById(rumorId);
    } else {
      await outgoingDao.markRecipientWrapStatus(
        id: rumorId,
        status: OutgoingWrapStatus.sent,
        eventId: result.messageEventId,
      );
      await outgoingDao.markSelfWrapStatus(
        id: rumorId,
        status: OutgoingWrapStatus.failed,
        lastError: 'Recipient delivered, but self-wrap publish failed',
      );
      // Record only. A group member's result carries the batch's copy only
      // when it settled a held wrap ([_settleHeldPoolWrap]), and the batch has
      // already kept that copy on every member's row, so a result without one
      // must not forget it.
      if (result.unconfirmedSelfWrap != null) {
        await _rememberOwnCopy(
          dao: outgoingDao,
          rowId: rumorId,
          result: result,
        );
      }
      // The row survives with a retryable self-wrap — nudge the sweep.
      _notifyRetryableWork();
    }
  }

  /// The batch whose members share [rumor] with [row]. Legacy group rows
  /// used each member's rumor ID directly and still need their own copies.
  String? _groupBatchOf(OutgoingDm row, Event rumor) =>
      row.id == _groupQueueId(rumor.id, row.recipientPubkey)
      ? row.sendBatchId
      : null;

  /// Make sure group send [row]'s batch has its one own copy before [row]
  /// counts as delivered, publishing it now unless [row] or another member's
  /// row already records it (#10016). A row that records it returns success
  /// without publishing; see [_publishBatchOwnCopy] for the rest.
  Future<NIP17SendResult> _ensureBatchOwnCopy({
    required OutgoingDmsDao dao,
    required OutgoingDm row,
    required String sendBatchId,
    required Event rumor,
    required List<String>? selfWrapRelays,
    Event? prebuiltSelfWrap,
    NIP17SendResult? Function()? sessionRefusal,
    bool deliveredHere = false,
  }) {
    if (row.selfWrapStatus == OutgoingWrapStatus.sent) {
      return Future.value(_batchOwnCopyRecorded(rumor));
    }
    return _publishBatchOwnCopy(
      dao: dao,
      conversationId: row.conversationId,
      ownerPubkey: row.ownerPubkey,
      sendBatchId: sendBatchId,
      rumor: rumor,
      selfWrapRelays: selfWrapRelays,
      generation: _resetGeneration,
      sessionRefusal: sessionRefusal,
      prebuiltSelfWrap: prebuiltSelfWrap,
      callerRowId: row.id,
      deliveredHere: deliveredHere,
    );
  }

  /// Publish the one own copy of group send [sendBatchId] (#10016), unless a
  /// row already records it or no live row is left: a retry finished the
  /// batch, or the sender cancelled it. A caller that saw a member delivered
  /// passes [deliveredHere] and still gets the copy after a cancel, unless
  /// this session already published it.
  ///
  /// The group send and a replay of a member's row both publish through here,
  /// joined under one key per batch. Once the copy lands, the batch records
  /// it before releasing the key: delivered rows are removed and pending
  /// rows are marked. A session that ended meanwhile publishes nothing:
  /// the message service may already be the next account's.
  ///
  /// The copy sent is the one a row of the batch kept because no relay
  /// accepted it, since a relay may hold it, and otherwise [prebuiltSelfWrap]
  /// (#11524). A failed attempt passes its outcome to every row of the batch
  /// through [_rememberOwnCopy].
  Future<NIP17SendResult> _publishBatchOwnCopy({
    required OutgoingDmsDao dao,
    required String conversationId,
    required String ownerPubkey,
    required String sendBatchId,
    required Event rumor,
    required List<String>? selfWrapRelays,
    required int generation,
    Event? prebuiltSelfWrap,
    NIP17SendResult? Function()? sessionRefusal,
    String? callerRowId,
    bool deliveredHere = false,
  }) {
    final service = _messageService;
    bool ended() => _ingestSessionEnded(ownerPubkey, generation);
    NIP17SendResult? refusal() => ended()
        ? _queuedForDelivery(callerRowId ?? rumor.id)
        : sessionRefusal?.call();
    return _joinOrStartRecovery('self-batch:$sendBatchId', () async {
      Future<List<OutgoingDm>?> readRows() => _batchRows(
        dao: dao,
        conversationId: conversationId,
        ownerPubkey: ownerPubkey,
        sendBatchId: sendBatchId,
        rumorId: rumor.id,
      );
      final rows = await readRows();
      if (refusal() case final stopped?) return stopped;
      if (rows != null) {
        // The original send, or a sibling's retry while this one was on the
        // wire, may already have recorded the copy on the caller's row and
        // removed the other rows.
        if (rows.any((row) => row.selfWrapStatus == OutgoingWrapStatus.sent)) {
          return _batchOwnCopyRecorded(rumor);
        }
        // Only finish a deferred publish for work still in the queue. A
        // sibling may have completed it, or the sender may have cancelled it.
        if (!rows.any(
          (row) =>
              _isLiveDelivery(row) &&
              row.recipientWrapStatus != OutgoingWrapStatus.blocked &&
              (callerRowId == null || row.id == callerRowId),
        )) {
          if (!deliveredHere) {
            return _queuedForDelivery(callerRowId ?? rumor.id);
          }
          // A retry may have published it before a cancel took its rows.
          if (_publishedBatchOwnCopies.contains(sendBatchId)) {
            return _batchOwnCopyRecorded(rumor);
          }
        }
      }
      final published = await service!.publishSelfWrap(
        sessionRefusal: refusal,
        rumorEvent: rumor,
        targetRelays: selfWrapRelays,
        prebuiltSelfWrap:
            rows?.map(_storedUnconfirmedOwnCopy).nonNulls.firstOrNull ??
            prebuiltSelfWrap,
      );
      if (ended()) return _queuedForDelivery(callerRowId ?? rumor.id);
      if (!published.success) {
        for (final row in await readRows() ?? const <OutgoingDm>[]) {
          await _rememberOwnCopy(dao: dao, rowId: row.id, result: published);
        }
        return published;
      }
      _publishedBatchOwnCopies.add(sendBatchId);
      try {
        await _conversationsDao.runInTransaction(() async {
          // A recipient may have finished while the copy was on the wire.
          // Any delivered row can go directly, without ever being sent/sent.
          final liveRows = await readRows();
          for (final row in liveRows ?? const <OutgoingDm>[]) {
            if (ended()) return;
            if (row.recipientWrapStatus == OutgoingWrapStatus.sent) {
              await dao.deleteById(row.id);
            } else {
              await dao.markSelfWrapStatus(
                id: row.id,
                status: OutgoingWrapStatus.sent,
                eventId: published.messageEventId,
              );
            }
          }
        });
      } on Object catch (e) {
        // A row left unmarked replays the copy once more; the delivery stands
        // either way.
        Log.warning(
          'Could not record the own copy of rumor ${rumor.id} on the rows of '
          'batch $sendBatchId: $e',
          category: LogCategory.system,
        );
      }
      return ended() ? _queuedForDelivery(callerRowId ?? rumor.id) : published;
    });
  }

  /// Puts back the row of [recipientPubkey], a member who got group send
  /// [sendBatchId] after a delete took its rows, as delivered with the
  /// sender's copy failed, so the sweep replays the copy (#10016). This device
  /// stored no message then, so the copy is how the sender sees, and can
  /// retract, what the members got. A message stored here is left to the
  /// delete, which retracts it. Non-rethrowing: without the row the copy
  /// stays unpublished, as before.
  Future<void> _restoreOwnCopyRow({
    required OutgoingDmsDao dao,
    required String conversationId,
    required String ownerPubkey,
    required String sendBatchId,
    required Event rumor,
    required String recipientPubkey,
  }) async {
    try {
      final stored = await _directMessagesDao.getMessageById(
        rumor.id,
        ownerPubkey: ownerPubkey,
      );
      if (stored != null) return;
      await dao.enqueue(
        OutgoingDm(
          id: _groupQueueId(rumor.id, recipientPubkey),
          conversationId: conversationId,
          recipientPubkey: recipientPubkey,
          content: rumor.content,
          createdAt: rumor.createdAt,
          rumorEventJson: jsonEncode(rumor.toJson()),
          messageKind: rumor.kind,
          recipientWrapStatus: OutgoingWrapStatus.sent,
          selfWrapStatus: OutgoingWrapStatus.failed,
          selfWrapLastError:
              'Recipient delivered, but self-wrap publish failed',
          queuedAt: DateTime.now(),
          ownerPubkey: ownerPubkey,
          sendBatchId: sendBatchId,
          environment: _environment,
        ),
      );
    } on Object catch (e) {
      Log.warning(
        'Could not queue the own copy of rumor ${rumor.id} for the sweep: $e',
        category: LogCategory.system,
      );
    }
  }

  /// The queue rows of group send [sendBatchId]. Returns null if the read
  /// failed, so the caller can still publish the copy after delivery.
  Future<List<OutgoingDm>?> _batchRows({
    required OutgoingDmsDao dao,
    required String conversationId,
    required String ownerPubkey,
    required String sendBatchId,
    required String rumorId,
  }) async {
    try {
      return [
        for (final row in await dao.getForConversation(
          conversationId: conversationId,
          ownerPubkey: ownerPubkey,
        ))
          if (row.sendBatchId == sendBatchId &&
              row.id == _groupQueueId(rumorId, row.recipientPubkey))
            row,
      ];
    } on Object catch (e) {
      Log.warning(
        'Could not read the rows of batch $sendBatchId: $e',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// The success [_ensureBatchOwnCopy] reports for a copy a row records.
  NIP17SendResult _batchOwnCopyRecorded(Event rumor) => NIP17SendResult.success(
    rumorEventId: rumor.id,
    messageEventId: rumor.id,
    recipientPubkey: _userPubkey,
  );

  /// [result] with its own-copy outcome replaced by [published]: a group
  /// member's send hands the copy to the batch, so its own result cannot say.
  NIP17SendSuccess _withOwnCopyOutcome(
    NIP17SendSuccess result, {
    required bool published,
  }) => NIP17SendSuccess(
    rumorEventId: result.rumorEventId,
    messageEventId: result.messageEventId,
    recipientPubkey: result.recipientPubkey,
    selfWrapPublished: published,
    queuedRumorId: result.queuedRumorId,
    timestamp: result.timestamp,
  );

  /// The recipient's finalization can run after another batch attempt has
  /// recorded its copy. Use the row read inside the finalization transaction.
  NIP17SendResult _withRecordedOwnCopy(NIP17SendResult result, OutgoingDm row) {
    if (result is NIP17SendSuccess &&
        !result.selfWrapPublished &&
        row.selfWrapStatus == OutgoingWrapStatus.sent) {
      return _withOwnCopyOutcome(result, published: true);
    }
    return result;
  }

  /// Apply the queue-row transition for a failed per-recipient rumor
  /// publish. Shared between [sendMessage] and [sendGroupMessage] so
  /// both call sites keep recipient/self wrap failure bookkeeping in
  /// lockstep.
  ///
  /// A delivery the sender stopped while this attempt was on the wire is left
  /// as it is: the queue's status writes do not reopen a stopped row.
  Future<void> _finalizeAfterRecipientFailure({
    required OutgoingDmsDao outgoingDao,
    required String rumorId,
    required String errorMessage,
    bool reachedNoRelay = false,
    bool wrapRefused = false,
    Event? unconfirmedWrap,
  }) async {
    // A relay that stayed silent beside a refusal a retry can get past may
    // hold this attempt's wrap (#8441).
    await _keepUnconfirmedWrap(
      outgoingDao: outgoingDao,
      rumorId: rumorId,
      wrap: unconfirmedWrap,
    );
    try {
      await outgoingDao.markRecipientWrapStatus(
        id: rumorId,
        status: OutgoingWrapStatus.failed,
        // watchDeliveryState reads this exact sentinel as still queued.
        lastError: reachedNoRelay ? outgoingDmOfflineError : errorMessage,
      );
      await outgoingDao.markSelfWrapStatus(
        id: rumorId,
        status: OutgoingWrapStatus.failed,
        lastError: errorMessage,
      );
      // A relay that refused the kept wrap for good would refuse it again, so
      // the next attempt builds a new one; any other failure keeps it.
      if (wrapRefused) {
        await _clearUnconfirmedWrap(outgoingDao: outgoingDao, rumorId: rumorId);
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to mark outgoing_dms row failed for $rumorId: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        e,
        stackTrace,
        site: DmRepositoryReportableSites.finalizeAfterRecipientFailure,
      );
      // Don't rethrow — caller already gets the failure result. The
      // queue row stays retryable and the next sweep can pick it up.
    } finally {
      // Whether the marks landed or threw, the row is still retryable —
      // nudge the sweep so it converges without a foreground flip. A send
      // that reached no relay waits for one to connect instead: a nudge would
      // retry it every 30 seconds while the relays stay out of reach (#8516).
      if (!reachedNoRelay) _notifyRetryableWork();
    }
  }

  /// Apply the terminal queue-row transition for a blocked send to a
  /// policy-blocked recipient.
  ///
  /// Protected-minor refusals discard the row because the intent must not
  /// remain visible. A retired moderation recipient retains it in the
  /// non-retryable `blocked` state because the row is the sender's only copy.
  /// Non-rethrowing to match the failure path: the caller still receives the
  /// blocked result when the durable transition fails.
  ///
  /// A delivery the sender had already stopped keeps its record on `retain`
  /// (the status write leaves a stopped row alone) and loses it on `discard`,
  /// because the refused intent must not stay visible in any form.
  Future<void> _finalizeAfterRecipientBlocked({
    required OutgoingDmsDao outgoingDao,
    required String rumorId,
    required NIP17SendResult result,
  }) async {
    // A blocked send is never delivered, so its alert request goes.
    await _discardKeptNotify(rumorId);
    try {
      if (result.blockedDisposition == NIP17BlockedSendDisposition.retain) {
        await outgoingDao.markRecipientBlocked(
          id: rumorId,
          lastError: result.error ?? 'Blocked by send policy',
        );
      } else {
        await outgoingDao.deleteById(rumorId);
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to terminalize blocked outgoing_dms row $rumorId: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        e,
        stackTrace,
        site: DmRepositoryReportableSites.finalizeAfterRecipientBlocked,
      );
    }
  }

  /// Apply the queue-row transition for a soft, retryable-pending failure: an
  /// inconclusive recipient publish (frame written, no NIP-20 `OK`, no explicit
  /// rejection), a fallback-pool `OK` held on an unreadable inbox, a retry of
  /// that held wrap that published nothing (#10012), or a bounded pre-publish
  /// wrap build timeout where a human-gated signer approval may still be
  /// pending. The row keeps its status (a `pending` one renders as a plain
  /// optimistic bubble, never a red failure) and the retry sweep re-drives it.
  ///
  /// Only `incrementRetry` runs: it records the attempt timestamp so the
  /// next sweep applies backoff, and counts this attempt toward the retry
  /// budget so a permanently-unconfirmable send eventually exhausts to a
  /// terminal `failed` state instead of retrying forever. Deliberately does
  /// NOT mark either wrap `failed` (that is the hard-failure path) and does
  /// NOT delete the row (that is the terminal-blocked path). Non-rethrowing:
  /// the caller already has the retryable-pending result.
  Future<void> _finalizeAfterRecipientUnconfirmed({
    required OutgoingDmsDao outgoingDao,
    required String rumorId,
    Event? unconfirmedWrap,
  }) async {
    await _keepUnconfirmedWrap(
      outgoingDao: outgoingDao,
      rumorId: rumorId,
      wrap: unconfirmedWrap,
    );
    try {
      await outgoingDao.incrementRetry(rumorId);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to record unconfirmed attempt for outgoing_dms row '
        '$rumorId: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        e,
        stackTrace,
        site: DmRepositoryReportableSites.finalizeAfterRecipientUnconfirmed,
      );
      // Don't rethrow — the row stays pending and the next sweep re-drives
      // it; a missed retry-count bump only means one extra retry.
    } finally {
      // The row stays pending either way — nudge the sweep so a
      // soft-unconfirmed send converges without a foreground flip.
      _notifyRetryableWork();
    }
  }

  /// Keeps [wrap], the recipient wrap an attempt on queue row [rumorId] wrote
  /// without hearing its `OK`, so the next attempt sends that same event
  /// again and a relay that stored it confirms it rather than storing a
  /// second one (#8441). Non-rethrowing: losing the wrap only means the next
  /// attempt builds a new one.
  ///
  /// The wrap's alert request, when it has one, was stored by
  /// [_sendRumorWithTimeout] beside it.
  Future<void> _keepUnconfirmedWrap({
    required OutgoingDmsDao outgoingDao,
    required String rumorId,
    required Event? wrap,
  }) async {
    if (wrap == null) return;
    try {
      await outgoingDao.recordUnconfirmedRecipientWrap(
        id: rumorId,
        wrapJson: jsonEncode(wrap.toJson()),
      );
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to keep unconfirmed recipient wrap ${wrap.id} for '
        'outgoing_dms row $rumorId: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        e,
        stackTrace,
        site: DmRepositoryReportableSites.keepUnconfirmedRecipientWrap,
      );
    }
  }

  /// Forgets a permanently refused wrap while the caller owns the row's
  /// recovery key. Non-rethrowing: a failed clear leaves that wrap retryable.
  Future<void> _clearUnconfirmedWrap({
    required OutgoingDmsDao outgoingDao,
    required String rumorId,
  }) async {
    // A wrap refused for good is never delivered, so its alert request goes.
    await _discardKeptNotify(rumorId);
    try {
      await outgoingDao.clearUnconfirmedRecipientWrap(rumorId);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to clear unconfirmed recipient wrap for outgoing_dms row '
        '$rumorId: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        e,
        stackTrace,
        site: DmRepositoryReportableSites.clearUnconfirmedRecipientWrap,
      );
    }
  }

  /// Applies [downgradeFallbackPoolDelivery] to an attempt that queue row
  /// [rowId] tracks.
  ///
  /// A held attempt records on the row, under its current [rowStatus], the
  /// wrap the pool accepted, so a retry while the inbox stays unreadable does
  /// not publish another (#10012). Recorded while the attempt still holds the
  /// row's recovery key, so a sweep that recovers the row next sees it.
  /// Non-rethrowing: without the record the next retry republishes, as before.
  Future<NIP17SendResult> _holdFallbackPoolDelivery({
    required String owner,
    required OutgoingDmsDao outgoingDao,
    required String rowId,
    required OutgoingWrapStatus rowStatus,
    required NIP17SendResult published,
    required DmInboxResolution inboxState,
  }) async {
    final result = downgradeFallbackPoolDelivery(published, inboxState);
    final poolWrapId = published.success && !result.success
        ? published.messageEventId
        : null;
    if (poolWrapId == null) return result;
    // A held wrap is not delivery, and settling it later is not a fresh `OK`
    // from the Divine relay, so it never asks for an alert.
    await _discardNotify(owner, poolWrapId);
    try {
      await outgoingDao.markRecipientWrapStatus(
        id: rowId,
        status: rowStatus,
        eventId: poolWrapId,
      );
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to record held pool wrap $poolWrapId on outgoing_dms row '
        '$rowId: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        e,
        stackTrace,
        site: DmRepositoryReportableSites.recordHeldPoolWrap,
      );
    }
    return result;
  }

  /// The own copy an earlier attempt on [row] kept because no relay accepted
  /// it (#11524), or `null` when there is none or it no longer parses.
  static Event? _storedUnconfirmedOwnCopy(OutgoingDm row) {
    final json = row.unconfirmedSelfWrapJson;
    if (json == null) return null;
    try {
      return Event.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } on Object catch (e) {
      // A parse error quotes the stored text where it stopped, which can cut
      // an id short: only the error's type is kept.
      Log.warning(
        'Ignoring the unreadable own copy kept for queued DM ${row.id}: '
        '${e.runtimeType}',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Keeps on row [rowId] the own copy [result] carries, one no relay
  /// accepted, so the next attempt sends that same event again (#11524).
  /// A result that carries none forgets the kept copy: a relay refused it for
  /// good, and would refuse it again, or no copy could be built. An attempt
  /// that reached no relay and carries none, such as one made offline, leaves
  /// the kept copy. Non-rethrowing: losing the record only means the next
  /// attempt builds a new copy.
  Future<void> _rememberOwnCopy({
    required OutgoingDmsDao dao,
    required String rowId,
    required NIP17SendResult result,
  }) async {
    final copy = result.unconfirmedSelfWrap;
    if (copy == null && result.reachedNoRelay) return;
    try {
      if (copy != null) {
        await dao.recordUnconfirmedSelfWrap(
          id: rowId,
          wrapJson: jsonEncode(copy.toJson()),
        );
      } else {
        await dao.clearUnconfirmedSelfWrap(rowId);
      }
    } on Object catch (e, stackTrace) {
      // A database error quotes the values it was bound, the gift wrap among
      // them: only the error's type is kept.
      final described = '${e.runtimeType}';
      Log.error(
        'Failed to keep the own copy for outgoing_dms row $rowId: $described',
        category: LogCategory.system,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        StateError('keep own copy failed: $described'),
        stackTrace,
        site: DmRepositoryReportableSites.keepUnconfirmedOwnCopy,
      );
    }
  }

  /// The recipient wrap an earlier attempt on [row] wrote without hearing its
  /// `OK` (#8441), or `null` when there is none or it no longer parses.
  static Event? _storedUnconfirmedWrap(OutgoingDm row) {
    final json = row.unconfirmedRecipientWrapJson;
    if (json == null) return null;
    try {
      return Event.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } on Object catch (e) {
      Log.warning(
        'Ignoring the unreadable recipient wrap kept for queued DM '
        '${row.id}: $e',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// The recipient wrap [result]'s attempt wrote without hearing an `OK`.
  static Event? _unconfirmedWrapOf(NIP17SendResult result) => switch (result) {
    NIP17SendFailure(:final unconfirmedRecipientWrap) =>
      unconfirmedRecipientWrap,
    NIP17SendSuccess() => null,
  };

  /// The recipient wrap the fallback pool accepted on a held attempt of
  /// [row] (#10012), or `null` when no attempt was held that way.
  static String? _heldPoolWrapId(OutgoingDm row) =>
      switch (row.recipientWrapStatus) {
        OutgoingWrapStatus.pending ||
        OutgoingWrapStatus.failed => row.recipientWrapEventId,
        _ => null,
      };

  /// [NIP17MessageService.preSendRefusal] for a retry of held row [row] that
  /// does not go through [NIP17MessageService.sendRumor] (#10012). A send
  /// policy that throws fails the attempt, as it does inside sendRumor.
  Future<NIP17SendResult?> _heldRetryRefusal(
    Event rumor,
    OutgoingDm row,
  ) async {
    try {
      return await _messageService!.preSendRefusal(row.recipientPubkey);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Send policy check failed for held rumor ${rumor.id} to '
        '${pubkeyForLogs(row.recipientPubkey)}: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return NIP17SendResult.failure('Failed to send message: $e');
    }
  }

  /// A retry of held row [row] while the recipient's inbox stays unreadable:
  /// nothing is published, since the fallback pool holds [poolWrapId]
  /// (#10012). With no relay connected the inbox could not be read at all, an
  /// outage on our side, so the attempt ends as a publish that reached no
  /// relay does (#8516): the row is marked failed but not charged, and waits
  /// for a relay to connect. Otherwise it is charged as a soft one.
  NIP17SendResult _keepHeldPoolWrap({
    required Event rumor,
    required OutgoingDm row,
    required String poolWrapId,
  }) {
    if (_nostrClient.connectedRelayCount == 0) {
      Log.info(
        'Not republishing rumor ${rumor.id} to '
        '${pubkeyForLogs(row.recipientPubkey)}: no relay is connected to '
        're-check their inbox, so the attempt waits for one; the fallback '
        'pool holds wrap $poolWrapId (#10012)',
        category: LogCategory.system,
      );
      return const NIP17SendResult.failure(
        'No relay connected to re-check the recipient DM inbox',
        reachedNoRelay: true,
      );
    }
    Log.info(
      'Not republishing rumor ${rumor.id} to '
      '${pubkeyForLogs(row.recipientPubkey)}: the fallback pool already '
      'accepted wrap $poolWrapId and their inbox is still unreadable, so '
      'the row stays held (#10012)',
      category: LogCategory.system,
    );
    return const NIP17SendResult.failure(
      'Recipient DM inbox still unreadable; the fallback pool holds the wrap',
      retryablePending: true,
    );
  }

  /// Settles a held row whose recipient now advertises no inbox: the pool is
  /// where they read, so [poolWrapId] is the delivery and no other recipient
  /// wrap is published (#10012). Publishes only the sender's withheld copy
  /// and reports the held wrap, for the caller's usual success handling.
  Future<NIP17SendResult> _settleHeldPoolWrap({
    required OutgoingDmsDao dao,
    required Event rumor,
    required OutgoingDm row,
    required String poolWrapId,
    required List<String>? selfWrapRelays,
  }) async {
    Log.info(
      'Not republishing rumor ${rumor.id} to '
      '${pubkeyForLogs(row.recipientPubkey)}: they advertise no DM inbox, so '
      'wrap $poolWrapId the fallback pool accepted is delivery; publishing '
      'only the withheld self-copy (#10012)',
      category: LogCategory.system,
    );
    // A group member's withheld copy is its batch's one copy (#10016).
    final batchId = _groupBatchOf(row, rumor);
    final selfCopy = batchId == null
        ? await _messageService!.publishSelfWrap(
            rumorEvent: rumor,
            targetRelays: selfWrapRelays,
          )
        : await _ensureBatchOwnCopy(
            dao: dao,
            row: row,
            sendBatchId: batchId,
            rumor: rumor,
            selfWrapRelays: selfWrapRelays,
          );
    return NIP17SendResult.success(
      rumorEventId: rumor.id,
      messageEventId: poolWrapId,
      recipientPubkey: row.recipientPubkey,
      selfWrapPublished: selfCopy.success,
      unconfirmedSelfWrap: selfCopy.unconfirmedSelfWrap,
    );
  }

  /// Charge one failed [recoverFullSend] / [recoverSelfWrap] attempt to the
  /// row's retry budget.
  ///
  /// The locked recovery body is the only place a failed replay is charged,
  /// so every caller — the sweep, a Resend, a banner Retry — spends the same
  /// budget for the same attempt, and a joiner never charges it again
  /// (#8628). Non-rethrowing: the caller already has the failure result.
  Future<void> _chargeFailedReplay({
    required OutgoingDmsDao dao,
    required String rumorId,
  }) async {
    try {
      await dao.incrementRetry(rumorId);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to charge the failed replay of outgoing_dms row $rumorId: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        e,
        stackTrace,
        site: DmRepositoryReportableSites.chargeFailedReplay,
      );
    }
  }

  /// Wrap [NIP17MessageService.sendRumor] with a hard [_messagePublishTimeout]
  /// backstop so a truly hung await (stalled socket, wedged signer) surfaces
  /// as a soft, retryable-pending failure instead of pending forever. Shared
  /// by [sendMessage], [recoverFullSend], and [sendGroupMessage] so all three
  /// publish paths share one timeout and classification discipline. Note
  /// `Future.timeout` does NOT cancel the underlying publish — it may still
  /// land after the cap, which is why the timeout result is classified
  /// retryable-pending (receiver-side rumor-id dedup absorbs the overlap).
  ///
  /// [withholdSelfWrap] is for an attempt [downgradeFallbackPoolDelivery]
  /// will hold. Its confirmed pool `OK` is not delivery, so the sender's copy
  /// waits for the attempt that is (#10012): a copy published here shows the
  /// message as sent on every other device while this row may still exhaust
  /// to failed, and each sweep pass would publish another.
  ///
  /// [onSelfWrapDue] takes the sender's copy over instead, for a group send
  /// whose members share one copy (#10016). [withholdSelfWrap] wins when both
  /// are set.
  ///
  /// [onRecipientAccepted] runs once when the recipient's relay accepts the
  /// wrap, before the sender's copy (see [NIP17MessageService.sendRumor]). It
  /// can still run after the timeout here has settled the result, and for a
  /// pool `OK` that [_holdFallbackPoolDelivery] later downgrades.
  Future<NIP17SendResult> _sendRumorWithTimeout({
    required int generation,
    required Event rumor,
    required String recipientPubkey,
    List<String>? targetRelays,
    List<String>? selfWrapTargetRelays,
    bool awaitRecipientOk = false,
    bool withholdSelfWrap = false,
    void Function(Event? prebuiltSelfWrap)? onSelfWrapDue,
    void Function()? onRecipientAccepted,
    Event? recipientWrap,
    DmNotifyRequest? recipientWrapNotifyRequest,
    String? notifyOutgoingId,
    NIP17SendResult? Function()? handoffRefusal,
    FutureOr<NIP17SendResult?> Function()? publishRefusal,
  }) async {
    final owner = rumor.pubkey;
    NIP17SendResult? sessionRefusal() {
      if (!_sendSessionEnded(owner, generation)) return handoffRefusal?.call();
      return notifyOutgoingId == null
          ? const NIP17SendResult.failure('Account changed during send')
          : _queuedForDelivery(notifyOutgoingId);
    }

    final beforeLookup = sessionRefusal();
    if (beforeLookup != null) return beforeLookup;
    final service = _messageService!;
    // No ticket read unless an alert can follow, so a send with alerts off
    // runs exactly as it did before they existed.
    final grant = await _issuedTicketGuard(rumor, recipientPubkey);
    if (sessionRefusal() case final ended?) return ended;
    if (grant?.refusal() case final refused?) return refused;
    bool canNotify() =>
        (grant?.canNotify() ?? true) &&
        _alertsApply(rumor.kind, owner, recipientPubkey);
    final alerts = canNotify();
    final spec = alerts
        ? await _recipientNotifySpec(owner, recipientPubkey)
        : null;
    final afterLookup = sessionRefusal();
    if (afterLookup != null) return afterLookup;
    DmNotifyRequest? armed;
    int? ackWatchUntil;
    NIP17SendResult? finished;
    try {
      final result = await _sendRumorBounded(
        service: service,
        sessionRefusal: sessionRefusal,
        grantRefusal: grant?.refusal,
        rumor: rumor,
        recipientPubkey: recipientPubkey,
        targetRelays: targetRelays,
        selfWrapTargetRelays: selfWrapTargetRelays,
        awaitRecipientOk: awaitRecipientOk,
        withholdSelfWrap: withholdSelfWrap,
        onSelfWrapDue: onSelfWrapDue,
        onRecipientAccepted: onRecipientAccepted,
        recipientWrap: recipientWrap,
        publishRefusal: publishRefusal,
        canNotify: alerts ? canNotify : null,
        recipientNotify: spec,
        recipientWrapNotifyRequest: alerts ? recipientWrapNotifyRequest : null,
        notifyRelayUrl: alerts ? _notify?.relayUrl : null,
        onRecipientNotify: alerts
            ? (request, divineAck) {
                armed = request;
                ackWatchUntil = _armNotify(owner, request.wrapId, divineAck);
              }
            : null,
      );
      finished = sessionRefusal() ?? result;
    } finally {
      final request = armed;
      if (request != null) {
        await _keepNotifyRequest(
          owner,
          notifyOutgoingId,
          request,
          finished,
          ackWatchUntil: ackWatchUntil,
          // A send with no queue row is never retried, so only a delivered
          // wrap's request is worth keeping.
          keepUnconfirmed: notifyOutgoingId != null,
        );
      }
    }
    return sessionRefusal() ?? finished;
  }

  Future<NIP17SendResult> _sendRumorBounded({
    required NIP17MessageService service,
    required NIP17SendResult? Function() sessionRefusal,
    required NIP17SendResult? Function()? grantRefusal,
    required Event rumor,
    required String recipientPubkey,
    required List<String>? targetRelays,
    required List<String>? selfWrapTargetRelays,
    required bool awaitRecipientOk,
    required bool withholdSelfWrap,
    required void Function(Event? prebuiltSelfWrap)? onSelfWrapDue,
    required void Function()? onRecipientAccepted,
    required Event? recipientWrap,
    required FutureOr<NIP17SendResult?> Function()? publishRefusal,
    required bool Function()? canNotify,
    required DmNotifySpec? recipientNotify,
    required DmNotifyRequest? recipientWrapNotifyRequest,
    required String? notifyRelayUrl,
    required void Function(DmNotifyRequest request, Future<bool> divineAck)?
    onRecipientNotify,
  }) {
    return service
        .sendRumor(
          sessionRefusal: sessionRefusal,
          grantRefusal: grantRefusal,
          rumorEvent: rumor,
          recipientPubkey: recipientPubkey,
          targetRelays: targetRelays,
          selfWrapTargetRelays: selfWrapTargetRelays,
          awaitRecipientOk: awaitRecipientOk,
          recipientWrap: recipientWrap,
          publishRefusal: publishRefusal,
          canNotify: canNotify,
          recipientNotify: recipientNotify,
          recipientWrapNotifyRequest: recipientWrapNotifyRequest,
          notifyRelayUrl: notifyRelayUrl,
          onRecipientNotify: onRecipientNotify,
          // A soft-unconfirmed message send must NOT publish the self-wrap:
          // the durable queue replays the full send until the recipient wrap
          // confirms (publishing both wraps then), while a soft self-wrap
          // that lands echoes back through the receive pipeline and persists
          // a sent-looking row for a message the recipient may never have
          // received (#6046). Reactions keep the service default.
          selfWrapOnSoftUnconfirmed: false,
          onRecipientAccepted: onRecipientAccepted,
          onSelfWrapDue: withholdSelfWrap
              ? (_) => Log.info(
                  'Withholding the self-wrap for rumor ${rumor.id}: the '
                  'inbox of ${pubkeyForLogs(recipientPubkey)} is unreadable, '
                  'so this attempt is held, not delivered (#10012)',
                  category: LogCategory.system,
                )
              : onSelfWrapDue,
        )
        .timeout(
          _messagePublishTimeout,
          onTimeout: () => NIP17SendResult.failure(
            'Message publish timed out after '
            '${_messagePublishTimeout.inSeconds}s',
            retryablePending: true,
          ),
        );
  }

  PendingCollaboratorInvite? _tryParsePendingCollaboratorInvite(
    OutgoingDm row,
    String ownerPubkey,
  ) {
    try {
      final json = jsonDecode(row.rumorEventJson);
      if (json is! Map<String, dynamic>) return null;
      final rumorEvent = Event.fromJson(json);
      final metadata = parseCollaboratorInviteRumor(rumorEvent);
      if (metadata == null ||
          !pubkeysEqual(metadata.creatorPubkey, ownerPubkey)) {
        return null;
      }

      return PendingCollaboratorInvite(
        rumorId: row.id,
        collaboratorPubkey: row.recipientPubkey,
        creatorPubkey: metadata.creatorPubkey.toLowerCase(),
        videoAddress: canonicalCollaboratorInviteVideoAddress(
          metadata.videoAddress,
        )!,
        title: metadata.title,
        thumbnailUrl: metadata.thumbnailUrl,
        relayHint: metadata.relayHint,
        recipientWrapStatus: row.recipientWrapStatus,
        selfWrapStatus: row.selfWrapStatus,
        retryCount: row.retryCount,
        queuedAt: row.queuedAt,
        lastError: row.recipientWrapLastError ?? row.selfWrapLastError,
      );
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Skipping outgoing_dms row ${row.id}; failed to parse '
        'collaborator invite rumor JSON: $error\n$stackTrace',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Names the group of [recipientPubkeys] [subject].
  ///
  /// NIP-17 names a room with a `subject` tag, and the newest one sent to the
  /// room wins, so a rename is a message with no text that carries the new
  /// name. It goes through [sendGroupMessage], with the same queue, retry and
  /// results: [recipientPubkeys] are the other members.
  ///
  /// Throws [StateError] if the repository has not been initialized.
  /// Throws [ArgumentError] if [recipientPubkeys] holds fewer than two
  /// members, repeats a member or includes the sender, if [subject] is blank
  /// once trimmed or longer than
  /// [maxDmGroupSubjectLength], and for every input [sendGroupMessage] refuses.
  @useResult
  Future<List<NIP17SendResult>> renameGroup({
    required List<String> recipientPubkeys,
    required String subject,
    bool backgroundDelivery = false,
  }) {
    final recipients = {
      for (final pubkey in recipientPubkeys) pubkey.toLowerCase(),
    };
    if (recipients.length < 2 ||
        recipients.length != recipientPubkeys.length ||
        recipients.any(_isSelf)) {
      throw ArgumentError(
        'must hold at least two distinct members other than the sender',
        'recipientPubkeys',
      );
    }
    final name = subject.trim();
    if (name.isEmpty) {
      throw ArgumentError.value(subject, 'subject', 'must not be blank');
    }
    if (dmGroupSubjectLength(name) > maxDmGroupSubjectLength) {
      throw ArgumentError.value(
        subject,
        'subject',
        'must not be longer than $maxDmGroupSubjectLength characters',
      );
    }
    return sendGroupMessage(
      recipientPubkeys: recipients.toList(),
      content: '',
      additionalTags: [
        ['subject', name],
      ],
      backgroundDelivery: backgroundDelivery,
    );
  }

  /// Send a text message to a group conversation.
  ///
  /// Throws [StateError] if the repository has not been initialized.
  /// Throws [ArgumentError] if any pubkey in [recipientPubkeys] is not
  /// a 64-character hex string, if [content] is empty while
  /// [additionalTags] name no group ([renameGroup] sends the name alone), or
  /// if [recipientPubkeys] is empty.
  ///
  /// Returns failure results, publishing nothing, when every recipient is the
  /// sender. One result is returned for each supplied recipient.
  ///
  /// [createdAt] dates the message, in Unix seconds; it is now when null, as
  /// in [sendMessage]: a text sent after attachments keeps its place below
  /// them on every device.
  ///
  /// When an [OutgoingDmsDao] is injected, each per-recipient send
  /// goes through the durable queue with the same atomicity contract
  /// as [sendMessage]: enqueue a `pending`/`pending` row keyed by a
  /// per-recipient queue handle, publish, then transition the row by wrap
  /// outcome (full delivery → row deleted in the same transaction
  /// that inserts `direct_messages`; partial delivery → recipient
  /// `sent` + self `failed` so the recovery path can replay only the
  /// missing self-wrap without re-delivering to recipients).
  ///
  /// The sender's own copy is published once for the batch, after every
  /// member's send and once any member has the message, not once per member
  /// (#10016). Its outcome is every delivered member's `selfWrapPublished`,
  /// and a member still waiting keeps a row that records it.
  ///
  /// Each failure that leaves a row behind carries that row's
  /// [NIP17SendResult.queuedRumorId], so a caller retries by re-driving the
  /// surviving siblings ([recoverFullSend]) rather than fanning out again.
  ///
  /// If a sibling enqueue fails before any publish starts, the whole batch is
  /// failed and the siblings already parked are best-effort deleted. Any row
  /// that cannot be deleted is returned with its `queuedRumorId` so retry can
  /// re-drive the surviving parked rumor instead of minting a fresh fan-out.
  ///
  /// A [recoverFullSend] for one of these rows issued before this send has
  /// finalized the batch joins it rather than publishing again (#8627).
  @useResult
  Future<List<NIP17SendResult>> sendGroupMessage({
    required List<String> recipientPubkeys,
    required String content,
    String? replyToId,
    List<List<String>> additionalTags = const [],
    bool backgroundDelivery = false,
    int? createdAt,
  }) async {
    final generation = _resetGeneration;
    _assertInitialized();
    final owner = _userPubkey;
    final messageService = _messageService!;
    bool isCurrent() =>
        !_disposed && _resetGeneration == generation && _userPubkey == owner;
    const abandoned = NIP17SendResult.failure(
      'account changed before group send was queued',
    );
    if (recipientPubkeys.isEmpty) {
      throw ArgumentError.value(
        recipientPubkeys,
        'recipientPubkeys',
        'must not be empty',
      );
    }
    recipientPubkeys.forEach(validatePubkey);
    if (content.trim().isEmpty && dmSubjectOfTags(additionalTags) == null) {
      throw ArgumentError.value(content, 'content', 'must not be empty');
    }

    // A note to yourself goes through [sendMessage]. This path fans out one
    // wrap per recipient plus a self copy for each, so with the sender as its
    // only recipient it would publish two copies of a conversation the
    // one-to-one path already owns.
    //
    // Returned rather than thrown, and one result per recipient, matching the
    // send gate below: callers branch on `success` per recipient.
    //
    // Only the self-ONLY case is refused. Whether a group send keeps its sender
    // in the recipient list is an open product decision (#8359), so a group
    // that also carries real recipients is left exactly as it was. Note
    // `recipientPubkeys` is non-empty by the guard above, so `every` cannot be
    // vacuously true here.
    if (recipientPubkeys.every(_isSelf)) {
      return [
        for (final _ in recipientPubkeys)
          const NIP17SendResult.failure(
            'refused: send a note to yourself through sendMessage',
          ),
      ];
    }

    // Send gate (#176) — group all-or-nothing: a restricted sender (protected
    // minor) may only message a group where EVERY recipient is approved.
    // Per-recipient gating in sendRumor alone would still deliver to the
    // approved participants, so an attacker could p-tag the minor with a pinned
    // decoy to slip content to the rest. Refuse the whole send if any recipient
    // is blocked — before building or enqueuing anything.
    for (final pubkey in recipientPubkeys) {
      final permitted = await messageService.canSendTo(pubkey);
      if (!isCurrent()) {
        return [for (final _ in recipientPubkeys) abandoned];
      }
      if (!permitted) {
        return [
          for (final _ in recipientPubkeys)
            const NIP17SendResult.blocked(
              'blocked: group contains a non-approved recipient',
            ),
        ];
      }
    }

    final participants = [owner, ...recipientPubkeys]..sort();
    final conversationId = computeConversationId(participants);
    final outgoingDao = _outgoingDmsDao;

    // Per-recipient durable handle for the queue row. The wire rumor is shared
    // across the batch, so the rumor id alone can no longer key a row: the
    // queue tracks per-recipient delivery, and `enqueue` is `insertOrIgnore`,
    // which would silently discard the siblings WITHOUT throwing. Composed
    // rather than migrated because nothing reads this column's format — see
    // [_groupQueueId].
    final queueIds = <String>[];

    // Durable, collision-proof identity for this whole fan-out, minted BEFORE
    // any rumor is built. A rumor's event id is
    // sha256([0, pubkey, created_at(seconds), kind, tags, content]) with no
    // nonce, so two group sends of identical text in the SAME Unix second
    // would otherwise build byte-identical rumors: identical event ids ⇒
    // identical queue-row PKs (`OutgoingDm.id`, enqueued with insertOrIgnore
    // so the second is silently dropped) ⇒ identical `full:<queueId>` recovery
    // locks (the second publish joins the first) ⇒ identical batch id (the
    // persist dedup drops the second local message). The user's second send
    // would vanish from the queue, local history, AND recipients. Deriving the
    // batch id from the rumor's own id would inherit that same-second
    // collision — and since #8188 the whole batch shares ONE rumor id, so the
    // rumor can no longer distinguish two invocations at all.
    //
    // Instead this token is independent secure random, and it is injected into
    // the batch's one rumor (a client-internal `batch` tag, below) so each
    // invocation's wire events — and therefore their ids, queue-row handles,
    // and recovery locks — are unique even at same-second identical text. The
    // same value is stamped verbatim on every sibling queue row AND the batch's
    // one persisted local message, so persistence dedup, optimistic grouping,
    // sibling lookup, and cancellation all match a batch by one exact stored
    // value. The token rides inside the encrypted gift-wrapped rumor (only the
    // recipient and the sender's own self-wrap ever decrypt it) and is random,
    // so it discloses nothing.
    final sendBatchId = _newSendBatchId();

    // ONE rumor for the whole fan-out, wrapped once per recipient (#8188).
    // NIP-59 59.md:108 permits exactly this — "a single `rumor` may be wrapped
    // and addressed for each recipient individually" — and it is what every
    // shipping group-DM client does. It is also already the shape of this
    // repository's OWN kind-5 deletions (`_fanOutDeletion`) and kind-7
    // reactions (`DmReactionsRepository._fanOutRumor`); kind-14/15 messages
    // were the outlier.
    //
    // Building one rumor per recipient forked the id: `buildRumor` prepends
    // `['p', recipientPubkey]`, so each sibling carried the same p-tag SET in a
    // rotated ORDER, and a NIP-01 id hashes the tags array. A retraction can
    // name only one id, so delete-for-everyone reached exactly one participant;
    // a reaction naming one sibling was never persisted by the others at all.
    //
    // The batch token still separates two whole invocations of identical text
    // in the same second (#6046) — it is one shared tag, so it does not
    // re-fork the id within a batch.
    final batchCreatedAt =
        createdAt ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final groupRumor = messageService.buildGroupRumor(
      recipientPubkeys: recipientPubkeys,
      content: content,
      additionalTags: <List<String>>[
        ...additionalTags,
        if (replyToId != null) ['e', replyToId],
        ..._typingMarkerTags(owner, recipientPubkeys),
        [_sendBatchTagKey, sendBatchId],
      ],
      createdAt: batchCreatedAt,
    );
    // Same pre-enqueue refusal as [sendMessage] (#7331), and the reason the
    // bound is on the rumor rather than the body: a group rumor carries one
    // `p` tag per recipient, so its usable body shrinks as the group grows
    // while this ceiling stays put.
    final oversized = _refuseIfOversized(groupRumor);
    if (oversized != null) {
      return [for (final _ in recipientPubkeys) oversized];
    }

    for (final recipient in recipientPubkeys) {
      queueIds.add(_groupQueueId(groupRumor.id, recipient));
    }

    // Writing in a group the user left, or starting a new chat with the same
    // people, brings it back from this message's own time (#10150). Recorded
    // before anything is queued or published: the confirms below run one
    // recipient at a time, and a member's reply that lands meanwhile must not
    // be kept out. A send that later fails still counts; the user wrote.
    // One recipient makes a one-to-one, which reopens without a rejoin.
    if (participants.length > 2) {
      await _removedConversationsDao?.markRejoined(
        conversationId: conversationId,
        ownerPubkey: owner,
        at: batchCreatedAt,
        // Establish the local rejoin before relay discovery can suspend us.
        // A Leave completed during discovery must remain left, not be
        // mistaken for the removal this send intended to rejoin.
        isLocalSend: true,
      );
    }

    // Enqueue every sibling before publish so an app crash mid-send leaves a
    // recoverable trace per recipient, and all N optimistic bubbles' rows
    // exist before the first (potentially slow) publish. Same contract as
    // sendMessage: no-op when the queue dao isn't wired in (older test
    // fixtures, NIP-04-only callers).
    // `enqueue` swallows PK conflicts but still throws on a real write error
    // (SQLite BUSY/LOCKED — OutgoingDmRetryService writes this table
    // concurrently). Because every sibling is queued before any publish, an
    // enqueue failure can still be made atomic from the user's perspective:
    // unwind rows already parked, skip publish entirely, and return failures
    // for the whole batch. If a parked row cannot be deleted, stamp that row's
    // id onto its failure so retry re-drives the surviving rumor instead of
    // minting a duplicating fresh fan-out (#7316).
    Future<List<NIP17SendResult>?> enqueueSiblings(OutgoingDmsDao dao) async {
      for (var i = 0; i < recipientPubkeys.length; i++) {
        if (!isCurrent()) {
          return [
            for (var j = 0; j < recipientPubkeys.length; j++)
              if (j < i) _stampQueuedRow(abandoned, queueIds[j]) else abandoned,
          ];
        }
        final queueId = queueIds[i];
        try {
          await dao.enqueue(
            OutgoingDm(
              id: queueId,
              conversationId: conversationId,
              recipientPubkey: recipientPubkeys[i],
              content: content,
              createdAt: groupRumor.createdAt,
              rumorEventJson: jsonEncode(groupRumor.toJson()),
              messageKind: groupRumor.kind,
              replyToId: replyToId,
              recipientWrapStatus: OutgoingWrapStatus.pending,
              selfWrapStatus: OutgoingWrapStatus.pending,
              queuedAt: DateTime.now(),
              ownerPubkey: owner,
              sendBatchId: sendBatchId,
              environment: _environment,
            ),
          );
        } on Object catch (e, stackTrace) {
          // A database error can embed the bound values, including the rumor.
          // Keep the error type and stack for diagnostics without those values.
          final message =
              'could not queue send for recipient: ${e.runtimeType}';
          _errorReporter?.call(
            StateError(message),
            stackTrace,
            site: DmRepositoryReportableSites.sendGroupMessageEnqueueSibling,
          );

          final failure = NIP17SendResult.failure(message);
          final unwindResults = List<NIP17SendResult>.filled(
            recipientPubkeys.length,
            failure,
          );
          for (var j = 0; j < i; j++) {
            final parkedRumorId = queueIds[j];
            try {
              await dao.deleteById(parkedRumorId);
            } on Object catch (deleteError, deleteStackTrace) {
              _errorReporter?.call(
                deleteError,
                deleteStackTrace,
                site: DmRepositoryReportableSites
                    .sendGroupMessageUnwindQueuedSibling,
              );
              unwindResults[j] = _stampQueuedRow(failure, parkedRumorId);
            }
          }
          // A row that survived the unwind still holds the user's message, so
          // a brand-new group thread must be visible for them to reach that
          // bubble and retry or delete it — the same reason the publish-failure
          // path below surfaces one. A fully unwound batch leaves no row and
          // must not resurrect a thread.
          if (unwindResults.any((r) => r.queuedRumorId != null)) {
            await _ensureConversationVisibleAfterSendFailure(
              conversationId: conversationId,
              participants: participants,
              isGroup: true,
              content: content,
              messageId: groupRumor.id,
              messageCreatedAt: groupRumor.createdAt,
            );
          }
          return unwindResults;
        }
      }
      return null;
    }

    // Reserve each recovery key before its queue row can become visible.
    // Hold it through finalization, including time spent behind earlier
    // background deliveries (#8627).
    final heldKeys = {
      if (outgoingDao != null)
        for (final id in queueIds.toSet()) id: _holdRecoveryKey('full:$id'),
    };
    // On an unexpected background failure, _continueDelivery records the
    // failed queue rows. Joiners must wait for those writes too.
    void releaseKeys(List<NIP17SendResult>? results, Object? error) {
      for (var i = 0; i < queueIds.length; i++) {
        final release = heldKeys.remove(queueIds[i]);
        release?.call(
          results?[i] ?? NIP17SendResult.failure('group send failed: $error'),
        );
      }
    }

    try {
      if (outgoingDao != null) {
        final queueFailure = await enqueueSiblings(outgoingDao);
        if (queueFailure != null) {
          releaseKeys(queueFailure, null);
          return queueFailure;
        }
      }

      if (backgroundDelivery && outgoingDao != null) {
        await _ensureConversationVisibleAfterSendFailure(
          conversationId: conversationId,
          participants: participants,
          isGroup: true,
          content: content,
          messageId: groupRumor.id,
          messageCreatedAt: groupRumor.createdAt,
          ownerPubkey: groupRumor.pubkey,
          expectedGeneration: generation,
        );
      }
      final delivery = _publishPreparedGroup(
        recipientPubkeys: recipientPubkeys,
        content: content,
        replyToId: replyToId,
        additionalTags: additionalTags,
        participants: participants,
        conversationId: conversationId,
        queueIds: queueIds,
        sendBatchId: sendBatchId,
        groupRumor: groupRumor,
        batchCreatedAt: batchCreatedAt,
        generation: generation,
        startAfter: backgroundDelivery && outgoingDao != null
            ? _backgroundDeliveryTail
            : null,
      );
      if (backgroundDelivery && outgoingDao != null) {
        _continueDelivery(
          delivery,
          queueIds,
          generation,
          onSettled: releaseKeys,
        );
        return [for (final id in queueIds) _queuedForDelivery(id)];
      }

      final results = await delivery;
      releaseKeys(results, null);
      return results;
    } on Object catch (error) {
      releaseKeys(null, error);
      rethrow;
    }
  }

  Future<List<NIP17SendResult>> _publishPreparedGroup({
    required List<String> recipientPubkeys,
    required String content,
    required String? replyToId,
    required List<List<String>> additionalTags,
    required List<String> participants,
    required String conversationId,
    required List<String> queueIds,
    required String sendBatchId,
    required Event groupRumor,
    required int batchCreatedAt,
    required int generation,
    required Future<void>? startAfter,
  }) async {
    if (startAfter != null) await startAfter;
    if (_disposed || _resetGeneration != generation) {
      return [for (final id in queueIds) _queuedForDelivery(id)];
    }
    final outgoingDao = _outgoingDmsDao;
    final owner = groupRumor.pubkey;
    final results = <NIP17SendResult>[];
    // Resolve relays only after the local rejoin and queue writes. Leave can
    // then cancel this send while discovery is pending; the pre-publish
    // checks below observe its tombstone and deleted queue rows.
    // Resolve every recipient concurrently so discovery does not stack one
    // timeout per member. Resolve the self-copy's destination in the same
    // stage so the post-enqueue interval stays within one inbox budget, as
    // the interrupted-send retry guard assumes. The detailed reader
    // distinguishes an absent inbox from an unreadable one (#8434).
    final inboxByRecipient = <String, DmInboxLookup>{};
    final (_, selfWrapRelays) = await (
      Future.wait([
        for (final pubkey in recipientPubkeys)
          resolveDmInboxRelaysDetailed(
            pubkey,
          ).then((inbox) => inboxByRecipient[pubkey] = inbox),
      ]),
      _selfWrapTargetRelays(),
    ).wait;

    if (_disposed || _resetGeneration != generation) {
      return [for (final id in queueIds) _queuedForDelivery(id)];
    }

    // Delivery below is per-recipient and NOT atomic: a mid-loop publish
    // failure can leave the group partially delivered. That is a reliability/UX
    // concern only, not a safety leak for the #176 restriction — the
    // all-or-nothing gate above already guarantees EVERY recipient is approved,
    // so a partial send can only ever reach approved recipients, never a
    // blocked one.
    // Siblings whose queue row was deleted or put on record as stopped
    // (cancelOutgoingBatch, reachable via long-press delete on the pending
    // bubble) before this loop reached them. Recorded so the finalize below
    // skips them too — a cancelled index must never resurrect a queue
    // transition or a thread.
    final cancelledBeforePublish = <int>{};
    // The copy the signer built beside a member's wrap, for the batch's one
    // own copy published after every member (#10016).
    Event? prebuiltOwnCopy;
    for (var i = 0; i < recipientPubkeys.length; i++) {
      if (_disposed || _resetGeneration != generation) {
        return [for (final id in queueIds) _queuedForDelivery(id)];
      }
      final pubkey = recipientPubkeys[i];
      // Leave can delete only the siblings already queued when it runs.
      // Copies queued afterwards must also be cancelled before publication.
      if (participants.length > 2 &&
          await _isLeftConversation(conversationId)) {
        await outgoingDao?.deleteById(queueIds[i]);
        cancelledBeforePublish.add(i);
        results.add(
          const NIP17SendResult.failure('group send cancelled by Leave'),
        );
        continue;
      }
      // Cancel interlock, mirroring _recoverFullSendLocked's pre-publish row
      // re-read: each publish can take up to the OK-confirm timeout, a long
      // window in which the user may delete the whole batch. Re-read the
      // sibling row immediately before publishing; if it is gone or stopped,
      // record a non-success and skip the publish entirely. Otherwise this
      // rumor would reach the recipient after the sender cancelled — invisible
      // to the sender and unretractable, since no local row survives to build
      // a kind-5 from. The currently-publishing sibling's inherent TOCTOU is
      // accepted, the same trade-off as recoverFullSend.
      if (outgoingDao != null &&
          !_isLiveDelivery(await outgoingDao.getById(queueIds[i]))) {
        cancelledBeforePublish.add(i);
        results.add(
          const NIP17SendResult.failure('send cancelled before publish'),
        );
        continue;
      }
      // This send holds the row's recovery key until the row is finalized,
      // so a retry that lands meanwhile joins this attempt (#8627). The
      // message service returns its own failures as results, so a throw here
      // is a defect: it is logged and reported, then becomes a plain failure
      // so one sibling cannot abort the rest of the batch.
      final inbox = inboxByRecipient[pubkey];
      Future<NIP17SendResult> attempt() async {
        if (_disposed || _resetGeneration != generation) {
          return _queuedForDelivery(queueIds[i]);
        }
        // Held by the downgrade below, so no self-copy yet (#10012).
        final held =
            outgoingDao != null && inbox?.state == DmInboxResolution.unreadable;
        final published = await _sendRumorWithTimeout(
          generation: generation,
          rumor: groupRumor,
          recipientPubkey: pubkey,
          targetRelays: inbox?.relays,
          selfWrapTargetRelays: selfWrapRelays,
          awaitRecipientOk: true,
          withholdSelfWrap: held,
          // Each member's send used to publish its own, N - 1 copies of one
          // rumor; the batch publishes one below (#10016).
          onSelfWrapDue: (wrap) => prebuiltOwnCopy ??= wrap,
          notifyOutgoingId: outgoingDao == null ? null : queueIds[i],
        );
        // Kept on the row so a recovery after the app is killed sends this
        // same wrap again instead of building a second one (#8441).
        if (outgoingDao != null) {
          await _keepUnconfirmedWrap(
            outgoingDao: outgoingDao,
            rumorId: queueIds[i],
            wrap: _unconfirmedWrapOf(published),
          );
        }
        // An `OK` from the DEFAULT POOL is not delivery for a recipient
        // whose inbox we never read: their wrap may sit on relays they never
        // query, and finalizing this sibling deletes the one handle that
        // could re-resolve and republish it (#8434). Per recipient, because
        // the batch holds one queue row per member — a sibling we DID reach
        // on its advertised inbox is still genuinely delivered.
        //
        // Only when the queue is wired, mirroring `sendMessage`: with no row
        // to preserve there is nothing to gain, and downgrading every
        // sibling would leave `results.any(success)` false, skipping the
        // local persist that puts the message in the sender's own thread.
        //
        // The held sibling's row records the pool's wrap here, beside the
        // attempt that made it, rather than in the finalize pass below
        // (#10012).
        if (outgoingDao == null || inbox == null) return published;
        return _holdFallbackPoolDelivery(
          owner: owner,
          outgoingDao: outgoingDao,
          rowId: queueIds[i],
          rowStatus: OutgoingWrapStatus.pending,
          published: published,
          inboxState: inbox.state,
        );
      }

      NIP17SendResult result;
      try {
        result = await attempt();
      } on Object catch (e, stackTrace) {
        Log.error(
          'Group send to ${pubkeyForLogs(pubkey)} threw outside its result; '
          'recorded as a failure for that member',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        _errorReporter?.call(
          e,
          stackTrace,
          site: DmRepositoryReportableSites.groupMemberAttemptUnexpectedThrow,
        );
        result = NIP17SendResult.failure('group publish failed: $e');
      }
      results.add(result);
    }

    if (_disposed || _resetGeneration != generation) {
      return [for (final id in queueIds) _queuedForDelivery(id)];
    }
    // One own copy for the whole batch once any member has the message, the
    // moment it is stored locally below. A replay of a member's row before
    // this send releases its key joins it, so the two share one copy (#10016).
    var batchHasOwnCopy = false;
    if (results.any((r) => r.success)) {
      final ownCopy = outgoingDao == null
          ? await _messageService!.publishSelfWrap(
              rumorEvent: groupRumor,
              targetRelays: selfWrapRelays,
              prebuiltSelfWrap: prebuiltOwnCopy,
            )
          : await _publishBatchOwnCopy(
              dao: outgoingDao,
              conversationId: conversationId,
              ownerPubkey: owner,
              sendBatchId: sendBatchId,
              rumor: groupRumor,
              selfWrapRelays: selfWrapRelays,
              generation: generation,
              prebuiltSelfWrap: prebuiltOwnCopy,
              // A member has it, so the copy is due even after a cancel took
              // the rows. The session set stops a second.
              deliveredHere: true,
            );
      batchHasOwnCopy = ownCopy.success;
    }
    // Every delivered member carries the batch's outcome: it is one copy for
    // all of them.
    for (var i = 0; i < results.length; i++) {
      final result = results[i];
      if (result is NIP17SendSuccess) {
        results[i] = _withOwnCopyOutcome(result, published: batchHasOwnCopy);
      }
    }

    // If at least one send succeeded, persist locally (atomically). The
    // per-recipient queue updates for successful tuples ride inside the
    // same transaction so a watcher never observes a window where the
    // message is in neither table — and partial deliveries preserve
    // the retry row for the recovery path.
    if (_disposed || _resetGeneration != generation) {
      return [for (final id in queueIds) _queuedForDelivery(id)];
    }
    if (results.any((r) => r.success)) {
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final localTags = <List<String>>[
        ...additionalTags,
        for (final pk in recipientPubkeys) ['p', pk],
        if (replyToId != null) ['e', replyToId],
      ];

      var deliveredAfterDelete = false;
      // Members whose delivery this transaction recorded, alerted after it
      // commits.
      final alertIndexes = <int>[];
      await _conversationsDao.runInTransaction(() async {
        if (_disposed || _resetGeneration != generation) return;
        // A Leave that landed after the rejoin above found nothing to rejoin,
        // but before every sibling was queued, took only the rows queued
        // before it. The leave wins: the rest go too, and the group stays out
        // rather than coming back unable to hear its members (#10150).
        if (participants.length > 2 &&
            await _isLeftConversation(conversationId)) {
          if (outgoingDao != null) {
            for (final queueId in queueIds) {
              await outgoingDao.deleteById(queueId);
            }
          }
          Log.info(
            'Group publish landed after the user left conversation '
            '$conversationId; dropped the batch and skipped the local persist.',
            category: LogCategory.system,
          );
          return;
        }

        // Cancel interlock (mirrors _recoverFullSendLocked, per successful
        // sibling): the user may have deleted the whole batch
        // (cancelOutgoingBatch) while the sequential per-recipient publishes
        // were still running. Successful tuples whose queue row is gone must
        // not be persisted or finalized; if none survive, persist nothing —
        // the wire copies are out, receiver dedup keeps them single, but the
        // local message must not resurrect.
        //
        // A successful tuple whose row was stopped mid-flight (kept as a
        // record, because the message is already stored) is not finalized
        // either, and its record goes: that member has the message now.
        final liveSuccessIndexes = <int>[];
        for (var i = 0; i < results.length; i++) {
          if (!results[i].success) continue;
          if (outgoingDao != null) {
            final liveRow = await outgoingDao.getById(queueIds[i]);
            if (liveRow == null) continue;
            if (!_isLiveDelivery(liveRow)) {
              await outgoingDao.deleteById(queueIds[i]);
              continue;
            }
            results[i] = _withRecordedOwnCopy(results[i], liveRow);
          }
          liveSuccessIndexes.add(i);
        }
        if (liveSuccessIndexes.isEmpty) {
          Log.info(
            'Group publish landed after every successful sibling row was '
            'already removed or stopped (cancelled mid-flight); skipping '
            'local persist for conversation $conversationId.',
            category: LogCategory.system,
          );
          deliveredAfterDelete = true;
          return;
        }

        // Sibling dedup (same guard as _recoverFullSendLocked): a batch keeps
        // ONE local message. No recovery of these rows can store it while
        // this send holds their keys, but the own copy published above can
        // echo back through the receive path and be stored first. Match on
        // the durable batch id, not a content/timestamp window — two
        // distinct sends of the same text carry different batch ids even in
        // the same second.
        final alreadyPersisted =
            outgoingDao != null &&
            await _directMessagesDao.hasMessageWithSendBatchId(
              batchId: sendBatchId,
              ownerPubkey: owner,
            );

        // Key the insert off the first LIVE success so a cancelled sibling's
        // giftWrapId does not land in storage. If cancellation removed every
        // success, there is no local message to persist.
        if (_disposed || _resetGeneration != generation) return;
        final firstLiveSuccess = results[liveSuccessIndexes.first];
        if (!alreadyPersisted) {
          await _directMessagesDao.insertMessage(
            id: firstLiveSuccess.rumorEventId!,
            conversationId: conversationId,
            senderPubkey: owner,
            content: content,
            // The rumor's canonical batch timestamp, NOT confirm-time `now`:
            // the optimistic bubble sorts by rumor.createdAt, so stamping the
            // persisted row with a later time made the bubble jump on
            // confirm.
            createdAt: batchCreatedAt,
            giftWrapId: firstLiveSuccess.messageEventId!,
            replyToId: replyToId,
            tagsJson: localTags.isEmpty ? null : jsonEncode(localTags),
            subject: dmSubjectOfTags(additionalTags),
            ownerPubkey: owner,
            // Stamp the persisted row with the batch id so a later sibling's
            // recovery dedups against it by exact match.
            sendBatchId: sendBatchId,
          );
        }

        final existingGroup = await _conversationsDao.getConversation(
          conversationId,
          ownerPubkey: owner,
        );
        final sentSubject = dmSubjectOfTags(additionalTags);
        final roomSubject = sentSubject == null
            ? null
            : await _roomSubjectAfterStoring(
                conversationId: conversationId,
                ownerPubkey: owner,
                messageSubject: sentSubject,
              );
        if (_disposed || _resetGeneration != generation) return;
        if (!alreadyPersisted || existingGroup == null) {
          await _upsertSentConversationAndMarkRead(
            id: conversationId,
            participantPubkeys: jsonEncode(participants),
            isGroup: true,
            createdAt: existingGroup?.createdAt ?? now,
            lastMessageId: alreadyPersisted
                ? null
                : firstLiveSuccess.rumorEventId,
            lastMessageContent: content,
            lastMessageTimestamp: batchCreatedAt,
            lastMessageSenderPubkey: owner,
            ownerPubkey: owner,
            dmProtocol: existingGroup?.dmProtocol,
            subject: roomSubject,
          );
        }

        if (outgoingDao != null) {
          for (final i in liveSuccessIndexes) {
            await _finalizeAfterRecipientSuccess(
              outgoingDao: outgoingDao,
              rumorId: queueIds[i],
              result: results[i],
              owner: owner,
            );
            results[i] = _stampQueuedRow(results[i], queueIds[i]);
          }
        } else {
          for (final i in liveSuccessIndexes) {
            await _markNotifyDelivered(owner, results[i].messageEventId);
          }
        }
        alertIndexes.addAll(liveSuccessIndexes);
      });
      for (final i in alertIndexes) {
        _settleNotifyDetached(owner, results[i].messageEventId);
      }
      // A delete took the batch while a member's publish was on the wire.
      if (deliveredAfterDelete && !batchHasOwnCopy && outgoingDao != null) {
        await _restoreOwnCopyRow(
          dao: outgoingDao,
          conversationId: conversationId,
          ownerPubkey: owner,
          sendBatchId: sendBatchId,
          rumor: groupRumor,
          recipientPubkey:
              recipientPubkeys[results.indexWhere((r) => r.success)],
        );
      }
    }

    // Per-recipient non-success finalize. Lives outside the success
    // transaction, mirroring sendMessage's split: a non-success tuple has
    // nothing to atomically tie a queue update to (no message row insert).
    // Classify each the same way the 1:1 path does — soft-unconfirmed stays
    // pending (plain optimistic bubble), a policy block is terminal (row
    // discarded or retained per disposition), and a hard failure marks both
    // wraps failed.
    //
    // The two surviving-row branches also stamp their sibling's queued rumor
    // id onto the returned result, exactly as [sendMessage] does. Without it
    // a group caller has no handle on the rows this send parked and its only
    // way to "retry" is a fresh fan-out, which mints a whole second set of
    // rumors the receiver cannot collapse (#7316). Cancelled and blocked
    // siblings are deliberately unstamped: a cancelled sibling leaves no row
    // to retry (at most a record that it was stopped), and a blocked sibling
    // is terminal (retained or discarded) and must never be handed back for
    // retry.
    if (outgoingDao != null) {
      for (var i = 0; i < queueIds.length; i++) {
        // A sibling skipped for cancellation has nothing to transition: its
        // row is gone, or kept as a stopped record that the queue's status
        // writes leave alone. The skip also keeps such an index from
        // resurrecting a thread.
        if (cancelledBeforePublish.contains(i)) {
          continue;
        }
        final result = results[i];
        if (result.success) continue;
        if (result.blocked) {
          await _finalizeAfterRecipientBlocked(
            outgoingDao: outgoingDao,
            rumorId: queueIds[i],
            result: result,
          );
        } else if (result.retryablePending) {
          // The attempt already kept its wrap on the row (#8441), so there is
          // nothing to keep again here.
          await _finalizeAfterRecipientUnconfirmed(
            outgoingDao: outgoingDao,
            rumorId: queueIds[i],
          );
          results[i] = _stampQueuedRow(result, queueIds[i]);
        } else {
          await _finalizeAfterRecipientFailure(
            outgoingDao: outgoingDao,
            rumorId: queueIds[i],
            errorMessage: result.error ?? 'Unknown publish failure',
            reachedNoRelay: result.reachedNoRelay,
          );
          results[i] = _stampQueuedRow(result, queueIds[i]);
        }
      }
    }

    // No recipient succeeded but retryable rows exist: make sure a
    // brand-new group thread is visible in the inbox so the user can find
    // the failed bubbles to retry or delete. All-blocked sends leave no
    // rows behind (terminal), so they create no thread cruft. A fully
    // cancelled batch must NOT resurrect the thread the user just deleted,
    // so cancelled indexes don't count as retryable failures here.
    final hasRetryableFailure = results.asMap().entries.any(
      (entry) =>
          !cancelledBeforePublish.contains(entry.key) && !entry.value.blocked,
    );
    if (!results.any((r) => r.success) && hasRetryableFailure) {
      await _ensureConversationVisibleAfterSendFailure(
        conversationId: conversationId,
        participants: participants,
        isGroup: true,
        content: content,
        messageId: groupRumor.id,
        messageCreatedAt: groupRumor.createdAt,
        ownerPubkey: owner,
        expectedGeneration: generation,
      );
    }

    return results;
  }

  // -------------------------------------------------------------------------
  // Delete (NIP-09 Kind 5)
  // -------------------------------------------------------------------------

  /// Delete a sent message for everyone via NIP-09 kind 5.
  ///
  /// The kind-5 travels as a **NIP-17 rumor inside a kind-1059 gift wrap**
  /// (`17.md:87`), which Divine sends to each participant, not as a bare
  /// event on the public pool. The bare form named the counterparty in a
  /// plaintext `p` tag alongside a real timestamp and the rumor kind, which
  /// defeats NIP-17's first stated benefit (`17.md:97`) — and NIP-09 tells
  /// relays to keep deletion requests indefinitely (`09.md:33`), so each one
  /// was a permanent public record that these two pubkeys had a conversation
  /// (#7341).
  ///
  /// Returns once the deletion is **durable**, not once it is delivered. The
  /// row is soft-deleted and the rumor stored in one write; delivery is
  /// re-driven by the retry sweep until a relay confirms it, so a publish that
  /// reaches nobody can no longer be reported as a completed retraction
  /// (#8165).
  ///
  /// Only the sender of [rumorId] may delete it (NIP-09 requirement).
  ///
  /// Throws [StateError] if not initialized.
  /// Throws [ArgumentError] if the message doesn't exist, the current user is
  /// not the sender, or the conversation names no other participant to
  /// deliver to.
  Future<void> deleteMessageForEveryone(String rumorId) async {
    _assertInitialized();
    final owner = _ownerPubkey!;

    final row = await _directMessagesDao.getMessageById(
      rumorId,
      ownerPubkey: owner,
    );
    if (row == null) {
      throw ArgumentError.value(rumorId, 'rumorId', 'message not found');
    }
    if (row.senderPubkey != _userPubkey) {
      throw ArgumentError.value(
        rumorId,
        'rumorId',
        'only the sender can delete a message',
      );
    }

    // Already retracted — stop before the signer round trip. `getMessageById`
    // has no `isDeleted` predicate (the row is kept as dedup evidence), so
    // without this a repeat delete of the same rumor sails through both
    // checks above and signs + publishes a SECOND kind 5. That is reachable
    // from the UI: the bubble only disappears once this method finishes, so
    // a user who taps Delete and still sees the bubble taps it again.
    if (row.isDeleted) {
      Log.info(
        'Message $rumorId already deleted — skipping duplicate kind 5',
        category: LogCategory.system,
      );
      return;
    }

    final recipients = await _deletionWrapRecipients(row);
    if (recipients.isEmpty) {
      throw ArgumentError.value(
        rumorId,
        'rumorId',
        'no recipient to deliver the deletion to',
      );
    }

    // `k` names the kind of the event being deleted (NIP-09 09.md:9), so it
    // reads the row rather than assuming 14 — a kind-15 file message was
    // previously mislabelled on the wire.
    final deletion = _messageService!.buildDeletionRumor(
      targetEventId: rumorId,
      targetKind: row.messageKind,
    );

    // Durability boundary. One write hides the bubble AND stores the rumor,
    // so a crash in between cannot leave a message the user believes retracted
    // with nothing left to deliver. Everything after this point is recoverable
    // by the retry sweep.
    await _directMessagesDao.markMessageDeletionPending(
      rumorId,
      deletionRumorJson: jsonEncode(deletion.toJson()),
      ownerPubkey: owner,
    );
    _notifyRetryableWork();

    await _refreshConversationPreview(row.conversationId);

    // First attempt is unawaited: the caller returns as soon as the deletion
    // is durable, and a slow or offline wire never blocks the UI. A failure
    // here leaves the row `deletion_pending` for the sweep.
    unawaited(
      _driveMessageDeletion(
        rumorId: rumorId,
        conversationId: row.conversationId,
        deletion: deletion,
        recipients: recipients,
      ),
    );
  }

  /// Refreshes the preview of [conversationId] once the retraction of
  /// [rumorId] is settled as sent or blocked, or moves between pending and
  /// unconfirmed, unless the preview shows a newer message.
  ///
  /// After an account switch the newer preview message may not be downloaded
  /// again yet (#9772, #10276). Keep that preview while refreshing the name
  /// if the retraction removed a message that carried a subject.
  Future<void> _refreshPreviewAfterRetractionSettles({
    required String rumorId,
    required String conversationId,
  }) async {
    final owner = _ownerPubkey;
    final conversation = await _conversationsDao.getConversation(
      conversationId,
      ownerPubkey: owner,
    );
    final retracted = await _directMessagesDao.getMessageById(
      rumorId,
      ownerPubkey: owner,
    );
    final previewTimestamp = conversation?.lastMessageTimestamp;
    if (conversation != null &&
        retracted != null &&
        previewTimestamp != null &&
        previewTimestamp > retracted.createdAt) {
      final removedSubject = normalizedDmSubject(retracted.subject);
      if (!conversation.isGroup ||
          !retracted.isDeleted ||
          removedSubject == null) {
        return;
      }
      final conversationOwner = conversation.ownerPubkey;
      await _conversationsDao.runInTransaction(() async {
        final current = await _conversationsDao.getConversation(
          conversationId,
          ownerPubkey: conversationOwner,
        );
        if (normalizedDmSubject(current?.subject) != removedSubject) return;
        // A newer rename with identical text may still be absent after
        // switching accounts. Keep the saved title until the preview's own
        // message has been restored.
        final previewId = current?.lastMessageId;
        if (previewId != null &&
            await _directMessagesDao.getMessageById(
                  previewId,
                  ownerPubkey: conversationOwner,
                ) ==
                null) {
          return;
        }
        final subject = await _directMessagesDao.newestSubject(
          conversationId: conversationId,
          ownerPubkey: conversationOwner,
        );
        if (subject == null) return;
        await _conversationsDao.updateSubject(
          id: conversationId,
          ownerPubkey: conversationOwner,
          subject: subject,
        );
      });
      return;
    }
    await _refreshConversationPreview(conversationId);
  }

  /// Everyone else [message] was sent to: the gift-wrap recipients for its
  /// deletion. In a note to yourself, or for a withheld 1:1 message
  /// whose recipient wrap was never published (#8353), that is the sender so
  /// the deletion reaches only the sender's other devices and never leaks a
  /// kind 5 to a peer who never received the message.
  ///
  /// That is the conversation's participants, plus the rest of the room the
  /// message's `p` tags name when that room contains them all: a one-to-one
  /// an old startup pass folded a group into has lost the other members
  /// (#8427). Tags that leave a participant out are not the room, and a
  /// one-to-one send must never `p`-tag a third person, who would be sent the
  /// deletion of a message they never received.
  Future<List<String>> _deletionWrapRecipients(DirectMessageRow message) async {
    final outgoing = await _outgoingDmsDao?.getById(message.id);
    if (outgoing != null &&
        outgoing.ownerPubkey == _ownerPubkey &&
        outgoing.recipientWrapStatus == OutgoingWrapStatus.withheld) {
      return [_userPubkey];
    }
    final conversation = await _conversationsDao.getConversation(
      message.conversationId,
      ownerPubkey: _ownerPubkey,
    );
    if (conversation == null) return const [];
    try {
      final decoded = jsonDecode(conversation.participantPubkeys);
      if (decoded is! List) return const [];
      final participants = decoded.whereType<String>().toList();
      final others = participants
          .where((p) => !_isSelf(p))
          .toList(growable: false);
      if (others.isEmpty) {
        return participants.isEmpty ? const [] : [_userPubkey];
      }
      final known = {for (final p in others) p.toLowerCase()};
      final room = {
        for (final p in reconstructParticipants(
          message.tagsJson,
          message.senderPubkey,
        ))
          p.toLowerCase(),
      };
      if (!known.every(room.contains)) return others;
      return [
        ...others,
        for (final p in room.difference(known))
          if (!_isSelf(p) && NostrHexUtils.isValidPubkey(p)) p,
      ];
    } on Object {
      return const [];
    }
  }

  /// Deliver [deletion] to every recipient as a NIP-17 gift wrap and settle
  /// the row when the outcome is terminal.
  ///
  /// `awaitRecipientOk: true` requires a relay's NIP-20 `OK true` rather than
  /// a bare frame-accept, which is what makes the stored status honest: a
  /// wrap the relay never took leaves the row pending for the sweep instead
  /// of reporting the message retracted (#8165).
  Future<DmMessageDeletionOutcome> _driveMessageDeletion({
    required String rumorId,
    required String conversationId,
    required Event deletion,
    required List<String> recipients,
    Map<String, HeldWrap> heldWraps = const {},
  }) async {
    try {
      final (:result, :anyRecipientAccepted) = await _fanOutDeletion(
        rumorId: rumorId,
        deletion: deletion,
        recipients: recipients,
        heldWraps: heldWraps,
      );
      switch (result) {
        case NIP17SendSuccess():
          await _directMessagesDao.markMessageDeletionSent(
            rumorId,
            ownerPubkey: _ownerPubkey,
          );
          await _dropStoppedDeliveryRecords(
            rumorId: rumorId,
            conversationId: conversationId,
          );
          // The preview can still show this message: one whose retries ran
          // out previews it again, and so can a preview written before an
          // account switch. Only now has it left the thread for good.
          try {
            await _refreshPreviewAfterRetractionSettles(
              rumorId: rumorId,
              conversationId: conversationId,
            );
          } on Object catch (e, stackTrace) {
            // The durable outcome is already sent and the sweep has dropped
            // the row. A denormalized preview failure must not relabel it
            // unconfirmed.
            Log.error(
              'Failed to refresh conversation preview after confirmed '
              'deletion of $rumorId: $e',
              category: LogCategory.system,
              error: e,
              stackTrace: stackTrace,
            );
          }
          Log.info(
            'Deleted message $rumorId via wrapped kind 5',
            category: LogCategory.system,
          );
          return DmMessageDeletionOutcome.sent;
        case NIP17SendFailure(:final error, :final blocked):
          if (blocked) {
            // Until every recipient confirms, keep the sender's recognizable
            // bubble in the thread with failed-retraction styling. This is
            // also honest for a mixed fan-out: the UI says only that deletion
            // for everyone was not confirmed, not who still has it (#8201).
            await _directMessagesDao.markMessageDeletionBlocked(
              rumorId,
              restoreToThread: true,
              ownerPubkey: _ownerPubkey,
            );
            try {
              await _refreshPreviewAfterRetractionSettles(
                rumorId: rumorId,
                conversationId: conversationId,
              );
            } on Object catch (e, stackTrace) {
              // The durable outcome is already blocked. A denormalized
              // preview failure must not relabel it unconfirmed and invite
              // retries.
              Log.error(
                'Failed to restore conversation preview after blocked '
                'deletion of $rumorId: $e',
                category: LogCategory.system,
                error: e,
                stackTrace: stackTrace,
              );
            }
            Log.info(
              'Deletion of $rumorId refused by send policy; not retrying '
              '(partiallyDelivered=$anyRecipientAccepted)',
              category: LogCategory.system,
            );
            return DmMessageDeletionOutcome.blocked;
          }
          Log.warning(
            'Deletion of $rumorId unconfirmed ($error); left for the sweep',
            category: LogCategory.system,
          );
          return DmMessageDeletionOutcome.unconfirmed;
      }
    } on Object catch (e, stackTrace) {
      // Leave the row pending: an exception here is exactly the case the
      // durable row exists for.
      Log.error(
        'Deletion drive threw for $rumorId: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return DmMessageDeletionOutcome.unconfirmed;
    }
  }

  /// Own message deletions still awaiting confirmed delivery, for the retry
  /// sweep to re-drive via [retryMessageDeletion]. Empty when credentials
  /// have not been wired.
  Future<List<DmMessageDeletionRetryTarget>> retryableMessageDeletions() async {
    if (_messageService == null || _userPubkey.isEmpty) return const [];
    final rows = await _directMessagesDao.getRetryableOwnMessageDeletions(
      ownerPubkey: _userPubkey,
    );
    return rows
        .map(
          (r) => DmMessageDeletionRetryTarget(
            rumorId: r.id,
            conversationId: r.conversationId,
            createdAt: r.createdAt,
            retriesRanOut:
                r.deletionPublishStatus ==
                DirectMessagesDao.deletionUnconfirmed,
          ),
        )
        .toList(growable: false);
  }

  /// Record that the automatic retries of the retraction of [rumorId] ran
  /// out without every recipient confirming it (#10012).
  ///
  /// Its bubble then shows the failed retraction, with Try again, instead of
  /// progress, and it stays on [retryableMessageDeletions] with
  /// [DmMessageDeletionRetryTarget.retriesRanOut] set for a later launch.
  /// Only a pending retraction changes, and not while a retry of it is
  /// running: that retry settles the status itself. An automatic retry
  /// leaves a retraction whose retries ran out unconfirmed throughout, and
  /// the sender's Try again writes the warning back when nothing confirms it.
  ///
  /// Throws whatever the database throws.
  Future<void> markMessageDeletionUnconfirmed({required String rumorId}) async {
    if (_messageDeletionRecoveriesInFlight.containsKey(rumorId)) return;
    await _markDeletionUnconfirmed(rumorId);
  }

  /// Moves the pending retraction of [rumorId] to unconfirmed, and its
  /// message back into the conversation's preview. Throws whatever the
  /// database throws on the move.
  Future<void> _markDeletionUnconfirmed(String rumorId) async {
    final changed = await _directMessagesDao.markMessageDeletionUnconfirmed(
      rumorId,
      ownerPubkey: _ownerPubkey,
    );
    if (changed) await _refreshPreviewForRetraction(rumorId);
  }

  /// Moves the unconfirmed retraction of [rumorId] back to pending for the
  /// sender's Try again, and its message out of the conversation's preview.
  /// Returns whether the row moved.
  Future<bool> _markUnconfirmedDeletionPending(String rumorId) async {
    final moved = await _directMessagesDao
        .markUnconfirmedMessageDeletionPending(
          rumorId,
          ownerPubkey: _ownerPubkey,
        );
    if (moved) await _refreshPreviewForRetraction(rumorId);
    return moved;
  }

  /// Moves [rumorId]'s message into or out of its conversation's preview
  /// after its retraction moved between pending and failed: a pending one
  /// previews nothing, as the thread shows it gone already.
  ///
  /// Never throws. The retraction's status is stored by now, and a preview
  /// that could not follow must not turn into a failed retraction.
  Future<void> _refreshPreviewForRetraction(String rumorId) async {
    try {
      final row = await _directMessagesDao.getMessageById(
        rumorId,
        ownerPubkey: _ownerPubkey,
      );
      if (row == null) return;
      await _refreshPreviewAfterRetractionSettles(
        rumorId: rumorId,
        conversationId: row.conversationId,
      );
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to refresh conversation preview after the retraction of '
        '$rumorId changed: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Re-drive a delete-for-everyone that no relay confirmed.
  ///
  /// Replays the **stored** rumor rather than rebuilding one, so every attempt
  /// carries a byte-identical rumor id and the retraction stays a single
  /// kind-5 no matter how many attempts it takes. Rebuilding would mint a
  /// fresh id per pass, putting N distinct retractions on the wire for one
  /// user action. No receive-side dedup collapses them either way — that is
  /// keyed on gift-wrap id, and NIP-59 gives every wrap a fresh ephemeral key
  /// and `created_at` — so what makes a replay safe is that re-applying a
  /// deletion is a no-op.
  ///
  /// When there is no stored rumor to replay — nulled by the settle helper
  /// before #8232, or unreadable — it mints one, because that row has no
  /// other route back: [deleteMessageForEveryone] returns early on
  /// `is_deleted` and the sweep's worklist requires a non-null rumor (#8284).
  ///
  /// A recipient an earlier attempt delivered the kind 5 to is sent nothing
  /// again. One whose earlier wrap the fallback pool accepted on an
  /// unreadable inbox is sent nothing more while it stays unreadable, is
  /// settled on that wrap once they advertise no inbox, and is wrapped again
  /// only once their inbox is found (#10012).
  ///
  /// [automatic] is for the retry sweep. A retraction whose retries ran out
  /// keeps its warning through an automatic attempt, so a launch does not
  /// fold the message away again and a kill mid-attempt leaves it on its
  /// reduced allowance. The default is the sender's Try again, which moves it
  /// back to pending, folding the message away, and writes the warning back
  /// when nothing confirms it, even when it joins an automatic attempt
  /// already running (#10012).
  Future<DmMessageDeletionOutcome> retryMessageDeletion({
    required String rumorId,
    bool automatic = false,
  }) {
    final existing = _messageDeletionRecoveriesInFlight[rumorId];
    if (existing != null) {
      return automatic
          ? existing
          : _tryAgainWhileRetrying(rumorId: rumorId, running: existing);
    }
    final future = _retryMessageDeletion(
      rumorId: rumorId,
      automatic: automatic,
    );
    _messageDeletionRecoveriesInFlight[rumorId] = future;
    return future.whenComplete(
      () => _messageDeletionRecoveriesInFlight.remove(rumorId),
    );
  }

  /// The sender's Try again of [rumorId] while another attempt of it is
  /// [running]: an automatic one leaves a retraction whose retries ran out
  /// showing the warning, so move it to pending, folding the message away,
  /// before joining, and write the warning back unless it settles (#10012).
  /// The move is a compare-and-set, since the running attempt can settle the
  /// row at any moment, and a settled row must never be reopened.
  Future<DmMessageDeletionOutcome> _tryAgainWhileRetrying({
    required String rumorId,
    required Future<DmMessageDeletionOutcome> running,
  }) async {
    final movedToPending = await _markUnconfirmedDeletionPending(rumorId);
    final outcome = await running;
    if (movedToPending && !_settlesDeletion(outcome)) {
      await _markDeletionUnconfirmed(rumorId);
    }
    return outcome;
  }

  /// Whether [outcome] leaves the retraction settled, as sent or blocked.
  /// Anything else leaves a row moved back to pending for nobody to settle.
  static bool _settlesDeletion(DmMessageDeletionOutcome outcome) =>
      outcome == DmMessageDeletionOutcome.sent ||
      outcome == DmMessageDeletionOutcome.blocked;

  Future<DmMessageDeletionOutcome> _retryMessageDeletion({
    required String rumorId,
    required bool automatic,
  }) async {
    if (_messageService == null || _userPubkey.isEmpty) {
      return DmMessageDeletionOutcome.unavailable;
    }
    final owner = _ownerPubkey!;
    final row = await _directMessagesDao.getMessageById(
      rumorId,
      ownerPubkey: owner,
    );
    if (row == null) return DmMessageDeletionOutcome.unavailable;
    final recipients = await _deletionWrapRecipients(row);
    if (recipients.isEmpty) return DmMessageDeletionOutcome.unavailable;

    final storedRumor = row.deletionRumorJson;
    Event? replayable;
    if (storedRumor != null) {
      try {
        replayable = Event.fromJson(
          jsonDecode(storedRumor) as Map<String, dynamic>,
        );
      } on Object catch (e) {
        Log.warning(
          'Stored deletion rumor for $rumorId is unreadable ($e) - '
          'minting a fresh kind 5',
          category: LogCategory.system,
        );
      }
    }

    // Nothing to replay. A row blocked before #8232 had its rumor nulled by
    // the settle helper, and an unreadable payload dead-ends the same way, so
    // minting a fresh kind 5 is the only route left for them.
    // [deleteMessageForEveryone] cannot serve it: that path returns early on
    // `is_deleted`, which every such row carries, and the sweep's worklist
    // requires a non-null rumor. Without this the restored bubble offers a
    // Try again that can never do anything (#8284).
    final mintedFresh = replayable == null;
    final deletion =
        replayable ??
        _messageService!.buildDeletionRumor(
          targetEventId: rumorId,
          targetKind: row.messageKind,
        );

    // The sender's retry of a blocked row, or of one whose automatic retries
    // ran out (#10012), moves it back through pending so the message folds
    // away again. An automatic retry leaves a ran-out row as
    // it is. A freshly minted rumor must also cross the durability boundary
    // before the wire, so the sweep can re-drive it. Sweep retries of an
    // already-pending row need neither.
    final retriesRanOut =
        row.deletionPublishStatus == DirectMessagesDao.deletionUnconfirmed;
    var backToPending = false;
    if (mintedFresh ||
        row.deletionPublishStatus == DirectMessagesDao.deletionBlocked) {
      await _directMessagesDao.markMessageDeletionPending(
        rumorId,
        deletionRumorJson: mintedFresh
            ? jsonEncode(deletion.toJson())
            : storedRumor!,
        ownerPubkey: _ownerPubkey,
      );
      backToPending = true;
      if (mintedFresh) _notifyRetryableWork();
      await _refreshPreviewForRetraction(rumorId);
    } else if (retriesRanOut && !automatic) {
      // A compare-and-set, as for a Try again that joins a running attempt.
      backToPending = await _markUnconfirmedDeletionPending(rumorId);
    }

    final outcome = await _driveMessageDeletion(
      rumorId: rumorId,
      conversationId: row.conversationId,
      deletion: deletion,
      recipients: recipients,
      // A freshly minted kind 5 replaced the stored one, and the wraps held
      // for that one with it.
      heldWraps: mintedFresh
          ? const {}
          : decodeHeldWraps(row.heldDeletionWraps),
    );
    // It came back to pending with its retries spent and nothing confirmed
    // it: show the message and its warning again now, rather than keep it
    // folded away until the sweep's next pass (#10012). This call holds the
    // in-flight slot, so it
    // writes through [_markDeletionUnconfirmed] rather than
    // [markMessageDeletionUnconfirmed].
    if (retriesRanOut && backToPending && !_settlesDeletion(outcome)) {
      await _markDeletionUnconfirmed(rumorId);
    }
    return outcome;
  }

  /// Publish the sender's own copy of retraction [deletion], once for its
  /// whole fan-out (#10016), and return whether it landed. Never throws: a
  /// copy that fails, throws or outlives [_messagePublishTimeout] is logged
  /// and dropped.
  Future<bool> _publishRetractionOwnCopy({
    required Event deletion,
    required List<String>? targetRelays,
    required Event? prebuiltSelfWrap,
  }) async {
    try {
      final published = await _messageService!
          .publishSelfWrap(
            rumorEvent: deletion,
            targetRelays: targetRelays,
            prebuiltSelfWrap: prebuiltSelfWrap,
          )
          .timeout(_messagePublishTimeout);
      if (!published.success) {
        Log.warning(
          'Own copy of retraction ${deletion.id} not published: '
          '${published.error}',
          category: LogCategory.system,
        );
      }
      return published.success;
    } on Object catch (e) {
      Log.warning(
        'Own copy of retraction ${deletion.id} failed: $e',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Wrap [deletion] to each recipient in turn.
  ///
  /// Terminal success only when EVERY recipient's wrap lands. One row holds
  /// the retraction for every member, so a partial fan-out must not settle
  /// it: settling would clear the stored rumor the missed members still need.
  /// Instead the attempt records on the row the members it delivered to, and
  /// a later attempt passes them back in [heldWraps] and sends them nothing,
  /// counting them as delivered, so the sweep re-drives the rumor only to the
  /// members it missed (#10012). Mirrors `DmReactionsRepository._fanOutRumor`.
  ///
  /// A recipient's wrap "lands" only when the relay that confirmed it is one
  /// the recipient reads. When their kind-10050 could not be READ the wrap
  /// falls back to the default pool, and the pool's `OK` is downgraded to a
  /// soft failure through [downgradeFallbackPoolDelivery] — the same rule the
  /// 1:1 send and its retry apply (#7317) and the reaction fan-out applies
  /// (#8443). A recipient who genuinely advertises NO inbox is also left
  /// alone, on different terms: the pool fallback stays because reachability
  /// is preserved (#570) — a deliberate deviation from NIP-17's "clients
  /// shouldn't try" — and its `OK` is scored as delivery because we keep
  /// that deviation, not because NIP-17 licenses it.
  ///
  /// Scoring the unreadable case as landed is #8515, and it is not merely a
  /// mislabel: [DirectMessagesDao.markMessageDeletionSent] clears the stored
  /// rumor, and `getRetryableOwnMessageDeletions` selects on
  /// `deletion_pending` or `deletion_unconfirmed` AND a non-null rumor — so
  /// the row leaves the sweep's worklist on two counts and the retraction
  /// becomes unrecoverable.
  ///
  /// Unlike `_fanOutRumor`, the aggregate failure does NOT carry
  /// `retryablePending`. Nothing can observe it here: this result is consumed
  /// only by [_driveMessageDeletion], which branches on `blocked` alone and
  /// returns a [DmMessageDeletionOutcome]. The record also reports whether
  /// any post-downgrade recipient result was accepted, so the caller can
  /// distinguish wholly refused from partly delivered fan-outs (#8201).
  ///
  /// The wrap the pool held is recorded on the retracted message [rumorId],
  /// and a later attempt passes it back in [heldWraps], keyed by recipient,
  /// with the rules `_fanOutRumor` applies (#10012): nothing more to that
  /// recipient while their inbox stays unreadable, the held wrap as their
  /// delivery once they advertise no inbox, a new wrap once it is found. An
  /// attempt in which any recipient's inbox is unreadable is held, so it
  /// publishes no copy for the sender then.
  ///
  /// The sender's own copy is published once per fan-out, after every
  /// recipient, when at least one recipient's send reached the point where it
  /// is due or a recipient counts as delivered with no send, as a reaction's
  /// is (#8446). It used to be one per recipient (#10016). A copy handed over
  /// by a send that outlived its cap, after this returned, is published
  /// detached. Its outcome never changes the result. A copy that lands while
  /// the row is left to be retried is recorded in [heldWraps] under the
  /// sender's key, and a retry that finds it publishes no other.
  Future<({NIP17SendResult result, bool anyRecipientAccepted})>
  _fanOutDeletion({
    required String rumorId,
    required Event deletion,
    required List<String> recipients,
    Map<String, HeldWrap> heldWraps = const {},
  }) async {
    final generation = _resetGeneration;
    // Resolve every recipient's kind-10050 inbox concurrently BEFORE the loop,
    // exactly as `sendMessage` and `sendGroupMessage` do. Without it the
    // OK-confirm below is satisfied by the default pool rather than the
    // recipient's own inbox — a false "confirmed" for a recipient who only
    // reads their advertised inbox. Resolution never throws (it degrades to
    // null → default pool), so a failed lookup cannot abort the fan-out.
    //
    // Resolved through the DETAILED reader: routing only needs the relays, but
    // this fan-out also REPORTS delivery, and `absent` and `unreadable` both
    // route to the pool while meaning opposite things (#8515).
    final inboxByRecipient = <String, DmInboxLookup>{};
    final selfWrapRelays = _selfWrapTargetRelays();
    await Future.wait([
      for (final recipient in recipients)
        resolveDmInboxRelaysDetailed(
          recipient,
        ).then((inbox) => inboxByRecipient[recipient] = inbox),
    ]);
    final selfWrapTargets = await selfWrapRelays;
    final held = recipients.any(
      (recipient) =>
          heldWraps[recipient]?.delivered != true &&
          inboxByRecipient[recipient]?.state == DmInboxResolution.unreadable,
    );
    NIP17SendSuccess? lastSuccess;
    final failures = <NIP17SendFailure>[];
    // The members this attempt delivered to, and the wrap each has (#10012).
    final deliveredWraps = <String, String>{};
    // An earlier attempt's own copy, under the sender's key. Recipients include
    // the sender only in a note to yourself, where the sender's wrap and the
    // own copy go to the same inbox, so either record settles both.
    final ownCopyRecorded = heldWraps[deletion.pubkey]?.delivered == true;
    var ownCopyDue = false;
    var withheldOwnCopy = false;
    var returned = false;
    Event? prebuiltOwnCopy;
    Future<void> publishOwnCopy() async {
      // The copy is published after awaits, on the detached path even after
      // this returns: an account switch meanwhile replaces the message
      // service, which would wrap this account's retraction as the next one's.
      if (_ingestSessionEnded(deletion.pubkey, generation)) return;
      final published = await _publishRetractionOwnCopy(
        deletion: deletion,
        targetRelays: selfWrapTargets,
        prebuiltSelfWrap: prebuiltOwnCopy,
      );
      // Only a row left to be retried needs it, so its retries publish none.
      if (published && failures.isNotEmpty) {
        await _recordDeletionWraps(
          rumorId,
          what: 'the own copy',
          write: () => _directMessagesDao.recordDeliveredDeletionWraps(
            rumorId,
            wraps: {deletion.pubkey: prebuiltOwnCopy?.id ?? deletion.id},
            ownerPubkey: deletion.pubkey,
          ),
        );
      }
    }

    void onOwnCopyDue(Event? prebuiltSelfWrap) {
      if (held) {
        if (!withheldOwnCopy) {
          withheldOwnCopy = true;
          Log.info(
            'Withholding the own copy of rumor ${deletion.id}: a recipient '
            'inbox is unreadable, so this attempt is held, not delivered '
            '(#10012)',
            category: LogCategory.system,
          );
        }
        return;
      }
      if (ownCopyRecorded) return;
      prebuiltOwnCopy ??= prebuiltSelfWrap;
      if (ownCopyDue) return;
      ownCopyDue = true;
      if (returned) unawaited(publishOwnCopy());
    }

    for (final recipient in recipients) {
      final inbox = inboxByRecipient[recipient];
      final heldWrap = heldWraps[recipient];
      final NIP17SendResult result;
      final unsent = await resolveHeldWrap(
        messageService: _messageService!,
        rumor: deletion,
        recipientPubkey: recipient,
        heldWrap: heldWrap,
        inboxState: inbox?.state,
      );
      if (unsent != null) {
        result = unsent;
        // Settled on the held wrap, or delivered by an earlier attempt: no
        // send ran to hand the own copy over.
        if (unsent.success) onOwnCopyDue(null);
      } else {
        final published = await _messageService!
            .sendRumor(
              rumorEvent: deletion,
              recipientPubkey: recipient,
              targetRelays: inbox?.relays,
              selfWrapTargetRelays: selfWrapTargets,
              awaitRecipientOk: true,
              onSelfWrapDue: onOwnCopyDue,
            )
            .timeout(
              _messagePublishTimeout,
              // A hung socket is inconclusive, not a rejection: the frame may
              // already be written. Time out into a retryable failure so the
              // drive returns and the sweep re-drives, rather than leaving an
              // unawaited future alive alongside every later attempt.
              onTimeout: () => NIP17SendResult.failure(
                'Deletion publish timed out after '
                '${_messagePublishTimeout.inSeconds}s',
                retryablePending: true,
              ),
            );
        // A pool `OK` for a recipient whose inbox we could not READ is not
        // delivery: the retraction may be sitting where they never look, and
        // `markMessageDeletionSent` would clear the stored rumor, taking the
        // row off the sweep's worklist for good (#8515).
        result = inbox == null
            ? published
            : downgradeFallbackPoolDelivery(published, inbox.state);
        final heldWrapId = heldPoolWrapOf(published, result);
        if (heldWrapId != null) {
          await _recordHeldDeletionWrap(
            rumorId: rumorId,
            recipientPubkey: recipient,
            wrapEventId: heldWrapId,
          );
        }
      }
      switch (result) {
        case NIP17SendSuccess(:final messageEventId):
          lastSuccess = result;
          if (heldWrap?.delivered != true) {
            deliveredWraps[recipient] = messageEventId;
          }
        case NIP17SendFailure():
          failures.add(result);
      }
    }
    // Only an attempt that leaves the row to be retried needs the record.
    if (failures.isNotEmpty && deliveredWraps.isNotEmpty) {
      await _recordDeliveredDeletionWraps(
        rumorId: rumorId,
        wraps: deliveredWraps,
      );
    }
    if (ownCopyDue) await publishOwnCopy();
    returned = true;
    final anyRecipientAccepted = lastSuccess != null;
    if (failures.isEmpty) {
      return (
        result:
            lastSuccess ??
            const NIP17SendResult.failure('No deletion wrap recipients'),
        anyRecipientAccepted: anyRecipientAccepted,
      );
    }
    final summary = failures.map((f) => f.error).join('; ');
    // Terminal-refused only when every failure was a policy block — the
    // non-blocked members have all confirmed by then, and no retry can change
    // a refusal. A mixed outcome is still recorded blocked rather than sent,
    // because `sent` is the claim that would be false. The accepted-recipient
    // bit is retained for diagnostics; the UI deliberately presents both
    // wholly refused and mixed outcomes as uncertain (#8201).
    return (
      result: failures.every((f) => f.blocked)
          ? NIP17SendResult.blocked(summary)
          : NIP17SendResult.failure(summary),
      anyRecipientAccepted: anyRecipientAccepted,
    );
  }

  /// Records on the retraction of [rumorId] that the fallback pool holds
  /// [wrapEventId] for [recipientPubkey] (#10012).
  Future<void> _recordHeldDeletionWrap({
    required String rumorId,
    required String recipientPubkey,
    required String wrapEventId,
  }) => _recordDeletionWraps(
    rumorId,
    what: 'held pool wrap $wrapEventId',
    write: () => _directMessagesDao.recordHeldDeletionWrap(
      rumorId,
      recipientPubkey: recipientPubkey,
      wrapEventId: wrapEventId,
      ownerPubkey: _ownerPubkey,
    ),
  );

  /// Records on the retraction of [rumorId] that each member in [wraps] has
  /// it, through the wrap it names (#10012).
  Future<void> _recordDeliveredDeletionWraps({
    required String rumorId,
    required Map<String, String> wraps,
  }) => _recordDeletionWraps(
    rumorId,
    what: 'that ${wraps.keys.map(pubkeyForLogs).join(', ')} have it',
    write: () => _directMessagesDao.recordDeliveredDeletionWraps(
      rumorId,
      wraps: wraps,
      ownerPubkey: _ownerPubkey,
    ),
  );

  /// Runs [write], which records [what] on the retraction of [rumorId]
  /// (#10012). Non-rethrowing: without the record the next retry wraps the
  /// kind 5 again for those members, as every retry did before.
  Future<void> _recordDeletionWraps(
    String rumorId, {
    required String what,
    required Future<bool> Function() write,
  }) async {
    try {
      await write();
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to record $what on the retraction of $rumorId: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      _errorReporter?.call(
        e,
        stackTrace,
        site: DmRepositoryReportableSites.recordHeldPoolWrap,
      );
    }
  }

  /// Refreshes the denormalized preview columns of [conversationId], and its
  /// name, from its actual messages (called after a deletion and after a
  /// duplicate merge).
  ///
  /// The preview becomes the newest message that may preview the thread
  /// ([DirectMessagesDao.latestPreviewedMessage]). The sender's own pending
  /// retraction does not, so a delete for everyone moves the preview at once,
  /// and a failed one moves it back when this runs after the failure.
  ///
  /// This refresh forwards the conversation's current `isRead` through the
  /// upsert to preserve its read state.
  /// Because `forceUpdateLastMessage` bypasses the timestamp guard, omitting
  /// `isRead` would let the gate's default (`true`) overwrite an unread
  /// conversation whenever the refreshed preview is strictly newer than the
  /// stored timestamp — e.g. a stale-preview canonical row right after a
  /// duplicate merge. Passing the current value makes preservation explicit
  /// and immune to timestamp ordering.
  Future<void> _refreshConversationPreview(String conversationId) {
    final owner = _ownerPubkey;
    // Keep reads and the title write together so a newly received rename
    // cannot be overwritten by a refresh computed from an older snapshot.
    return _conversationsDao.runInTransaction(() async {
      final latest = await _directMessagesDao.latestPreviewedMessage(
        conversationId,
        ownerPubkey: owner,
      );

      final conversation = await _conversationsDao.getConversation(
        conversationId,
        ownerPubkey: owner,
      );
      if (conversation == null) return;
      // The deleted message may have been the rename that named the room. With
      // no name left this is null, and the upsert keeps the stored one.
      final subject = conversation.isGroup
          ? await _directMessagesDao.newestSubject(
              conversationId: conversationId,
              ownerPubkey: conversation.ownerPubkey,
            )
          : null;

      final previewContent = latest?.messageKind == EventKind.fileMessage
          ? _filePreviewToken(latest?.fileType)
          : latest?.content;
      // Force the preview update because the newest remaining message can
      // be older than the deleted one, and the preview may now be empty.
      await _conversationsDao.upsertConversation(
        id: conversationId,
        participantPubkeys: conversation.participantPubkeys,
        isGroup: conversation.isGroup,
        createdAt: conversation.createdAt,
        lastMessageId: latest?.id,
        lastMessageContent: previewContent,
        lastMessageTimestamp: latest?.createdAt,
        lastMessageSenderPubkey: latest?.senderPubkey,
        subject: subject,
        isRead: conversation.isRead,
        currentUserHasSent: conversation.currentUserHasSent,
        ownerPubkey: conversation.ownerPubkey,
        dmProtocol: conversation.dmProtocol,
        forceUpdateLastMessage: true,
      );
    });
  }

  // -------------------------------------------------------------------------
  // Send - File (Kind 15)
  // -------------------------------------------------------------------------

  /// Send an encrypted file message to a 1:1 conversation.
  ///
  /// No NIP-04 fallback is sent for file messages because NIP-04 only
  /// supports plaintext content. File sharing requires NIP-17's kind 15
  /// with encrypted file metadata tags.
  ///
  /// The file should already be encrypted with AES-GCM and uploaded to a
  /// Blossom server. This method wraps the file URL and metadata in a
  /// Kind 15 event, then encrypts with NIP-59 gift wrapping.
  ///
  /// [extraTags] are appended to the rumor after the NIP-17 file tags, for
  /// app-level markers the recipient's client reads back from
  /// [DmMessage.tags]. They must not repeat a file tag this method writes.
  ///
  /// [createdAt] is the rumor's `created_at`, the time now when omitted.
  /// [onRumorCreatedAt] receives the `created_at` the rumor is built with,
  /// before it is published, and is not called when no rumor is built. A
  /// caller retrying the same file passes that value back as [createdAt].
  /// Preserve [rumor] too when ticket tags or the typing marker may change, so
  /// the retry keeps the first attempt's rumor id even when that attempt threw
  /// (A′ in `mobile/docs/NIP17_RETRY_CONTRACT.md`).
  ///
  /// [onRumorCreated] reports the complete initial rumor before publication.
  /// Retain it beside the upload and pass it as [rumor] on a retry: its ticket
  /// tags, typing marker and timestamp stay identical even after consent,
  /// tickets or the typing preference change.
  /// A retained rumor must match this account, recipient and file metadata.
  ///
  /// If this repository stops or changes account before the file is
  /// published, nothing is published and the result is a failure. If it stops
  /// after the publish, nothing is stored locally and the result is the
  /// publish's own, unless no self-copy was published to bring the message
  /// back: then it is a failure, so a retry stores the file.
  ///
  /// Throws [StateError] if the repository has not been initialized.
  /// Throws [ArgumentError] if [recipientPubkey] is invalid, [fileUrl] is
  /// empty, [fileMetadata] carries no file hash, or a retained [rumor] does
  /// not match this account, recipient, file and [createdAt].
  @useResult
  Future<NIP17SendResult> sendFileMessage({
    required String recipientPubkey,
    required String fileUrl,
    required DmFileMetadata fileMetadata,
    String? replyToId,
    List<List<String>> extraTags = const [],
    int? createdAt,
    void Function(int createdAt)? onRumorCreatedAt,
    Event? rumor,
    void Function(Event rumor)? onRumorCreated,
  }) async {
    _assertInitialized();
    validatePubkey(recipientPubkey);
    final owner = _userPubkey;
    final generation = _resetGeneration;
    final service = _messageService!;
    bool ended() => _ingestSessionEnded(owner, generation);
    const accountChanged = NIP17SendResult.failure(
      'The account changed before the file message was sent',
    );
    // Keyed `[me, me]` like a text note to self (see [_prepareSend]).
    final recipient = _isSelf(recipientPubkey) ? owner : recipientPubkey;
    // A file send has no queue row to keep the sender's own copy owed, so a
    // recipient hidden from DMs is refused outright, before a ticket is
    // fetched for them (#8353).
    final fileHiddenState = _dmHiddenState(recipient, owner: owner);
    if (fileHiddenState == true) {
      return _hiddenRecipientRefusal;
    }
    if (fileHiddenState == null) {
      return _hiddenStatePendingDeferral;
    }
    if (fileUrl.trim().isEmpty) {
      throw ArgumentError.value(fileUrl, 'fileUrl', 'must not be empty');
    }
    final fileHash = fileMetadata.encryptedFileHash;
    if (fileHash == null) {
      // Never quotes the metadata: it carries the decryption key.
      throw ArgumentError("fileMetadata must carry the encrypted file's hash");
    }

    // Protected-minor gate (#176): the file path intentionally relies on the
    // single authoritative choke point in `sendRumor` (via sendPrivateMessage)
    // rather than adding its own pre-check like sendMessage/sendGroupMessage. A
    // blocked recipient is refused there before any publish; the extra pre-gate
    // on the text paths is only an early-out to avoid enqueuing a doomed 1:1/
    // group intent, which the single-shot file send does not create.

    final additionalTags = _fileMessageTags(
      fileMetadata,
      fileHash: fileHash,
      replyToId: replyToId,
      extraTags: extraTags,
    );
    if (rumor != null) {
      // Only the original ticket and signals marker may differ from today's
      // state. The caller's retained upload must still describe this account,
      // recipient and file.
      final expectedTags = [
        ['p', recipient],
        ...additionalTags,
      ];
      // The marker follows today's preference, so a retry after it flipped
      // keeps the retained rumor and its id.
      List<List<String>> withoutTicketsOrMarker(List<List<String>> tags) => [
        for (final tag in tags)
          if (tag.isEmpty ||
              (tag.first != DmPushTickets.tag && tag.first != dmSignalsTagName))
            tag,
      ];
      final canonical = Event(
        owner,
        EventKind.fileMessage,
        rumor.tags,
        fileUrl,
        createdAt: rumor.createdAt,
      );
      if (rumor.pubkey != owner ||
          rumor.kind != EventKind.fileMessage ||
          rumor.content != fileUrl ||
          canonical.id != rumor.id ||
          rumor.tags.isEmpty ||
          jsonEncode(rumor.tags.first) != jsonEncode(['p', recipient]) ||
          (createdAt != null && createdAt != rumor.createdAt) ||
          jsonEncode(withoutTicketsOrMarker(rumor.tags)) !=
              jsonEncode(withoutTicketsOrMarker(expectedTags))) {
        throw ArgumentError('The retained rumor does not match this file send');
      }
      additionalTags
        ..clear()
        ..addAll(rumor.tags.skip(1).map(List<String>.of));
    }

    // Routed like a text message: to the recipient's kind-10050 inbox, the
    // default pool only when they advertise none, and confirmed by a relay
    // `OK` rather than a socket write (#9883). An unreadable inbox publishes
    // nothing. There is no retry row for a file send, so a pool `OK` there
    // could neither be scored as delivery nor re-resolved later, and its
    // self-copy would put a sent video in the thread the sender was told
    // failed. The same reason keeps the self-copy back when the recipient
    // `OK` never arrives.
    final (inbox, selfWrapRelays) = await (
      resolveDmInboxRelaysDetailed(recipient),
      _selfWrapTargetRelays(),
    ).wait;
    if (ended()) return accountChanged;
    if (inbox.state == DmInboxResolution.unreadable) {
      return const NIP17SendResult.failure(
        'Recipient DM inbox unreadable; file message not published',
      );
    }

    final rumorCreatedAt =
        rumor?.createdAt ?? createdAt ?? DmClock.now().nowSeconds;
    _DmIssuedTicketGuard? grant;
    bool canNotify() =>
        (grant?.canNotify() ?? true) &&
        _alertsApply(EventKind.fileMessage, owner, recipientPubkey);
    final alerts = canNotify();
    final recipientNotify = alerts
        ? await _recipientNotifySpec(owner, recipientPubkey)
        : null;
    if (ended()) return accountChanged;
    if (rumor == null && _pushTickets != null) {
      final ticket = await _pushTicketFor(owner, recipientPubkey, generation);
      if (ended()) return accountChanged;
      if (ticket != null && ticket.valid()) {
        additionalTags.add(_pushTickets.ticketTag(ticket.ticket));
      }
    }
    if (rumor == null) {
      additionalTags.addAll(
        _typingMarkerTags(owner, [recipient]).map(List<String>.of),
      );
    }
    final originalRumor = Event(
      owner,
      EventKind.fileMessage,
      [
        ['p', recipient],
        ...additionalTags.map(List<String>.of),
      ],
      fileUrl,
      createdAt: rumorCreatedAt,
    );
    onRumorCreated?.call(originalRumor);
    if (ended()) return accountChanged;
    onRumorCreatedAt?.call(rumorCreatedAt);
    if (ended()) return accountChanged;
    grant = await _issuedTicketGuard(originalRumor, recipient);
    if (ended()) return accountChanged;
    if (grant?.refusal() case final refused?) return refused;
    // As for a text message: before the recipient publish, released when
    // their relay accepts it (#11819).
    _typingSender.messageStarting(recipient);
    DmNotifyRequest? armed;
    int? ackWatchUntil;
    NIP17SendResult? kept;
    final NIP17SendResult result;
    try {
      result = await service.sendPrivateMessage(
        recipientPubkey: recipient,
        content: fileUrl,
        eventKind: EventKind.fileMessage,
        additionalTags: additionalTags,
        createdAt: rumorCreatedAt,
        targetRelays: inbox.relays,
        selfWrapTargetRelays: selfWrapRelays,
        awaitRecipientOk: true,
        selfWrapOnSoftUnconfirmed: false,
        sessionRefusal: () => ended() ? accountChanged : null,
        grantRefusal: grant?.refusal,
        onRecipientAccepted: () {
          if (ended()) return;
          _typingSender.messageSent(recipient, rumorCreatedAt);
        },
        canNotify: alerts ? canNotify : null,
        publishRefusal: () {
          if (ended()) return accountChanged;
          final state = _dmHiddenState(recipient, owner: owner);
          if (state == true) return _hiddenRecipientRefusal;
          if (state == null) return _hiddenStatePendingDeferral;
          return null;
        },
        recipientNotify: recipientNotify,
        notifyRelayUrl: alerts ? _notify?.relayUrl : null,
        onRecipientNotify: alerts
            ? (request, divineAck) {
                if (ended()) return;
                armed = request;
                ackWatchUntil = _armNotify(owner, request.wrapId, divineAck);
              }
            : null,
      );
      // Only a session still here records the delivery a request waits for.
      if (!ended()) kept = result;
    } finally {
      // Decided even when the send threw or the session ended. A file send
      // has no queue to retry it, so only a delivered wrap's request is
      // worth keeping.
      final request = armed;
      if (request != null) {
        await _keepNotifyRequest(
          owner,
          null,
          request,
          kept,
          ackWatchUntil: ackWatchUntil,
          keepUnconfirmed: false,
        );
      }
    }
    // The file is on the relays now. A stop of this repository for the same
    // account still skips the local copy, which a published self-copy brings
    // back, so the delivery is reported rather than a failure its sender would
    // resend. Without a self-copy the failure stays: its retry stores the file.
    NIP17SendResult endedAfterPublish() {
      if (_userPubkey != owner) return accountChanged;
      return result.success && result.selfWrapPublished != true
          ? accountChanged
          : result;
    }

    // No queue row resumes a file send's request, so one kept for a delivery
    // that was never recorded would never be sent.
    Future<NIP17SendResult> endedBeforeDelivery() async {
      if (kept != null) await _discardNotify(owner, armed?.wrapId);
      return endedAfterPublish();
    }

    if (ended()) return endedBeforeDelivery();
    if (result.success) {
      final participants = [owner, recipient]..sort();
      final conversationId = computeConversationId(participants);
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      // Roll back if the session ends while any persistence step is held.
      void requireCurrentSession() {
        if (ended()) throw const _FileSendSessionEnded();
      }

      try {
        await _conversationsDao.runInTransaction(() async {
          requireCurrentSession();
          await _directMessagesDao.insertMessage(
            id: result.rumorEventId!,
            conversationId: conversationId,
            senderPubkey: owner,
            content: fileUrl,
            // The rumor's own time, NOT the time the upload and publish
            // finished: a file sent with a text keeps its place before it,
            // as the recipient sees it, even when the text was out first.
            createdAt: rumorCreatedAt,
            giftWrapId: result.messageEventId!,
            messageKind: EventKind.fileMessage,
            replyToId: replyToId,
            fileType: fileMetadata.fileType,
            encryptionAlgorithm: fileMetadata.encryptionAlgorithm,
            decryptionKey: fileMetadata.decryptionKey,
            decryptionNonce: fileMetadata.decryptionNonce,
            fileHash: fileMetadata.encryptedFileHash,
            originalFileHash: fileMetadata.originalFileHash,
            fileSize: fileMetadata.fileSize,
            dimensions: fileMetadata.dimensions,
            blurhash: fileMetadata.blurhash,
            thumbnailUrl: fileMetadata.thumbnailUrl,
            tagsJson: jsonEncode(additionalTags),
            ownerPubkey: owner,
          );

          requireCurrentSession();
          final existingFile = await _conversationsDao.getConversation(
            conversationId,
            ownerPubkey: owner,
          );
          requireCurrentSession();
          await _upsertSentConversationAndMarkRead(
            id: conversationId,
            participantPubkeys: jsonEncode(participants),
            isGroup: false,
            createdAt: existingFile?.createdAt ?? now,
            lastMessageId: result.rumorEventId,
            lastMessageContent: _filePreviewToken(fileMetadata.fileType),
            // A newer message already previewed keeps the preview.
            lastMessageTimestamp: rumorCreatedAt,
            lastMessageSenderPubkey: owner,
            ownerPubkey: owner,
            dmProtocol: existingFile?.dmProtocol,
          );
          requireCurrentSession();
          await _markNotifyDelivered(owner, result.messageEventId);
          requireCurrentSession();
        });
      } on _FileSendSessionEnded {
        return endedBeforeDelivery();
      }
      if (ended()) return endedAfterPublish();
      _settleNotifyDetached(owner, result.messageEventId);
    }

    return result;
  }

  /// The NIP-17 tags a kind 15 file message carries after its `p` tags.
  static List<List<String>> _fileMessageTags(
    DmFileMetadata fileMetadata, {
    required String fileHash,
    String? replyToId,
    List<List<String>> extraTags = const [],
  }) => <List<String>>[
    ['file-type', fileMetadata.fileType],
    ['encryption-algorithm', fileMetadata.encryptionAlgorithm],
    ['decryption-key', fileMetadata.decryptionKey],
    ['decryption-nonce', fileMetadata.decryptionNonce],
    ['x', fileHash],
    if (fileMetadata.originalFileHash != null)
      ['ox', fileMetadata.originalFileHash!],
    if (fileMetadata.fileSize != null)
      ['size', fileMetadata.fileSize.toString()],
    if (fileMetadata.dimensions != null) ['dim', fileMetadata.dimensions!],
    if (fileMetadata.blurhash != null) ['blurhash', fileMetadata.blurhash!],
    if (fileMetadata.thumbnailUrl != null)
      ['thumb', fileMetadata.thumbnailUrl!],
    if (replyToId != null) ['e', replyToId],
    ...extraTags,
  ];

  /// Sends an encrypted file message to every member of a group conversation.
  ///
  /// The group counterpart of [sendFileMessage]: one kind 15 rumor, `p`-tagged
  /// for every member as [sendGroupMessage] builds it, wrapped once per member
  /// and confirmed by a relay `OK` at that member's inbox. Like
  /// [sendFileMessage] it has no queue row: the caller keeps the upload and
  /// the rumor and retries with them.
  ///
  /// The sender's own copy is published, and the message stored, only once
  /// every member has it, so the sender never sees a sent file some members
  /// never got. [onDelivered] reports each member a relay accepted the wrap
  /// for. A retry passes those back as [deliveredPubkeys] and sends the same
  /// rumor to the others only.
  ///
  /// A member whose inbox cannot be read is not sent to, and the send fails
  /// until it can be. Members the user blocked or muted are sent to, as a
  /// group text message is.
  ///
  /// [createdAt], [rumor] and [onRumorCreated] work as in [sendFileMessage].
  /// A retained rumor must match this account, the members and the file.
  ///
  /// Returns a success carrying the rumor's id once every member has the
  /// message and it is stored; if the session ends after the own copy is
  /// published, or the group is left while the last copies go out, the
  /// success comes back without the local row. Its `recipientPubkey` is the
  /// first member, in the order the rumor tags them. Returns a blocked
  /// result, sending nothing, when the send policy refuses any member, as
  /// [sendGroupMessage] does, and a failure otherwise.
  ///
  /// A Leave made after the send was asked for, at the rumor's `created_at`,
  /// cancels it rather than being undone by it; a group left before then is
  /// brought back, as a text written in it is (#10150).
  ///
  /// Throws [StateError] if the repository has not been initialized.
  /// Throws [ArgumentError] if fewer than two members are given, a member is
  /// invalid or this account, [fileUrl] is empty, [fileMetadata] carries no
  /// file hash, or a retained [rumor] does not match this send.
  @useResult
  Future<NIP17SendResult> sendGroupFileMessage({
    required List<String> recipientPubkeys,
    required String fileUrl,
    required DmFileMetadata fileMetadata,
    List<List<String>> extraTags = const [],
    int? createdAt,
    Event? rumor,
    void Function(Event rumor)? onRumorCreated,
    Set<String> deliveredPubkeys = const {},
    void Function(String pubkey)? onDelivered,
  }) async {
    _assertInitialized();
    recipientPubkeys.forEach(validatePubkey);
    final members = {...recipientPubkeys}.toList()..sort();
    if (members.length < 2) {
      throw ArgumentError.value(
        recipientPubkeys,
        'recipientPubkeys',
        'a group needs at least two other members',
      );
    }
    if (members.any(_isSelf)) {
      throw ArgumentError.value(
        recipientPubkeys,
        'recipientPubkeys',
        'must not include this account',
      );
    }
    if (fileUrl.trim().isEmpty) {
      throw ArgumentError.value(fileUrl, 'fileUrl', 'must not be empty');
    }
    final fileHash = fileMetadata.encryptedFileHash;
    if (fileHash == null) {
      // Never quotes the metadata: it carries the decryption key.
      throw ArgumentError("fileMetadata must carry the encrypted file's hash");
    }

    final owner = _userPubkey;
    final generation = _resetGeneration;
    final service = _messageService!;
    bool ended() => _ingestSessionEnded(owner, generation);
    const accountChanged = NIP17SendResult.failure(
      'The account changed before the group file message was sent',
    );
    const leftGroup = NIP17SendResult.failure('group send cancelled by Leave');

    // All or nothing, as [sendGroupMessage] (#176): if the send policy refuses
    // any member, nobody gets the file.
    for (final pubkey in members) {
      final permitted = await service.canSendTo(pubkey);
      if (ended()) return accountChanged;
      if (!permitted) {
        return const NIP17SendResult.blocked(
          'blocked: group contains a non-approved recipient',
        );
      }
    }

    final participants = [owner, ...members]..sort();
    final conversationId = computeConversationId(participants);
    final fileTags = _fileMessageTags(
      fileMetadata,
      fileHash: fileHash,
      extraTags: extraTags,
    );
    final Event groupRumor;
    if (rumor != null) {
      // Only the typing marker may differ from today's state.
      List<List<String>> withoutMarker(List<List<String>> tags) => [
        for (final tag in tags)
          if (tag.isEmpty || tag.first != dmSignalsTagName) tag,
      ];
      final canonical = Event(
        owner,
        EventKind.fileMessage,
        rumor.tags,
        fileUrl,
        createdAt: rumor.createdAt,
      );
      final expectedTags = [
        for (final pubkey in members) ['p', pubkey],
        ...fileTags,
      ];
      if (rumor.pubkey != owner ||
          rumor.kind != EventKind.fileMessage ||
          rumor.content != fileUrl ||
          canonical.id != rumor.id ||
          (createdAt != null && createdAt != rumor.createdAt) ||
          jsonEncode(withoutMarker(rumor.tags)) != jsonEncode(expectedTags)) {
        throw ArgumentError(
          'The retained rumor does not match this group file send',
        );
      }
      groupRumor = rumor;
      onRumorCreated?.call(groupRumor);
      if (ended()) return accountChanged;
    } else {
      groupRumor = service.buildGroupRumor(
        recipientPubkeys: members,
        content: fileUrl,
        eventKind: EventKind.fileMessage,
        additionalTags: [...fileTags, ..._typingMarkerTags(owner, members)],
        createdAt: createdAt ?? DmClock.now().nowSeconds,
      );
      if (_refuseIfOversized(groupRumor) case final oversized?) {
        return oversized;
      }
      onRumorCreated?.call(groupRumor);
      if (ended()) return accountChanged;
    }

    // Writing in a group the user left brings it back, as a text does
    // (#10150). The rejoin of a local send counts whatever its stamp, and
    // this runs after the upload, so a Leave made since the send was asked
    // for is checked first: it wins.
    final tombstone = await _removedConversationsDao?.tombstoneFor(
      conversationId: conversationId,
      ownerPubkey: owner,
    );
    if (ended()) return accountChanged;
    if (tombstone != null &&
        tombstone.rejoinedAt == null &&
        tombstone.removedAt > groupRumor.createdAt) {
      return leftGroup;
    }
    await _removedConversationsDao?.markRejoined(
      conversationId: conversationId,
      ownerPubkey: owner,
      at: groupRumor.createdAt,
      isLocalSend: true,
    );
    if (ended()) return accountChanged;

    final delivered = {
      for (final pubkey in deliveredPubkeys)
        if (members.contains(pubkey)) pubkey,
    };
    final pending = [
      for (final pubkey in members)
        if (!delivered.contains(pubkey)) pubkey,
    ];
    // Every inbox at once, so discovery does not stack one timeout per
    // member, with the own copy's relays in the same stage.
    final inboxes = <String, DmInboxLookup>{};
    final (_, selfWrapRelays) = await (
      Future.wait([
        for (final pubkey in pending)
          resolveDmInboxRelaysDetailed(
            pubkey,
          ).then((inbox) => inboxes[pubkey] = inbox),
      ]),
      _selfWrapTargetRelays(),
    ).wait;
    if (ended()) return accountChanged;

    // The copy the signer built beside a member's wrap, published once for
    // the whole group below (#10016).
    Event? prebuiltOwnCopy;
    final wrapIds = <String>[];
    for (final pubkey in pending) {
      if (ended()) return accountChanged;
      if (await _isLeftConversation(conversationId)) return leftGroup;
      // Without a readable inbox a pool `OK` is not delivery, and with no
      // queue row nothing would send it again (#9883).
      if (inboxes[pubkey]?.state == DmInboxResolution.unreadable) continue;
      NIP17SendResult result;
      try {
        result = await _sendRumorWithTimeout(
          generation: generation,
          rumor: groupRumor,
          recipientPubkey: pubkey,
          targetRelays: inboxes[pubkey]?.relays,
          selfWrapTargetRelays: selfWrapRelays,
          awaitRecipientOk: true,
          onSelfWrapDue: (wrap) => prebuiltOwnCopy ??= wrap,
        );
      } on Object catch (e, stackTrace) {
        // The message service returns its failures as results, so a throw is
        // a defect. It costs that member only.
        Log.error(
          'Group file send to ${pubkeyForLogs(pubkey)} threw outside its '
          'result; recorded as a failure for that member',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        _errorReporter?.call(
          e,
          stackTrace,
          site: DmRepositoryReportableSites.groupMemberAttemptUnexpectedThrow,
        );
        continue;
      }
      if (!result.success) continue;
      delivered.add(pubkey);
      onDelivered?.call(pubkey);
      if (result.messageEventId case final wrapId?) wrapIds.add(wrapId);
    }

    // A member who has the message gets its alert even when others do not.
    for (final wrapId in wrapIds) {
      await _markNotifyDelivered(owner, wrapId);
      _settleNotifyDetached(owner, wrapId);
    }
    if (ended()) return accountChanged;
    if (delivered.length < members.length) {
      final missing = [
        for (final pubkey in members)
          if (!delivered.contains(pubkey)) pubkeyForLogs(pubkey),
      ];
      Log.warning(
        'Group file message ${groupRumor.id} still missing for '
        '${missing.join(', ')}; kept for a retry',
        category: LogCategory.system,
      );
      return NIP17SendResult.failure(
        'Group file message reached ${delivered.length} of '
        '${members.length} members',
      );
    }

    final ownCopy = await service.publishSelfWrap(
      rumorEvent: groupRumor,
      targetRelays: selfWrapRelays,
      prebuiltSelfWrap: prebuiltOwnCopy,
      sessionRefusal: () => ended() ? accountChanged : null,
    );
    final success = NIP17SendResult.success(
      rumorEventId: groupRumor.id,
      messageEventId:
          ownCopy.messageEventId ??
          (wrapIds.isEmpty ? groupRumor.id : wrapIds.first),
      recipientPubkey: members.first,
      selfWrapPublished: ownCopy.success,
    );
    // A session that ended after the publish keeps the delivery when the own
    // copy brings the message back, as [sendFileMessage] does.
    NIP17SendResult endedAfterPublish() =>
        _userPubkey == owner && ownCopy.success ? success : accountChanged;
    if (ended()) return endedAfterPublish();

    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    void requireCurrentSession() {
      if (ended()) throw const _FileSendSessionEnded();
    }

    try {
      await _conversationsDao.runInTransaction(() async {
        requireCurrentSession();
        // A Leave during the last copies' publish found nothing to remove.
        // Storing now would bring the group back while the Leave stands and
        // keep its members' replies out, so the Leave wins, as it does for
        // a group text (#10150). Every member has the file all the same.
        if (await _isLeftConversation(conversationId)) {
          Log.info(
            'Group file message ${groupRumor.id} went out after the user '
            'left conversation $conversationId; not stored.',
            category: LogCategory.system,
          );
          return;
        }
        await _directMessagesDao.insertMessage(
          id: groupRumor.id,
          conversationId: conversationId,
          senderPubkey: owner,
          content: fileUrl,
          // The rumor's own time, so a file sent with a text keeps its place
          // before it, as the members see it.
          createdAt: groupRumor.createdAt,
          giftWrapId: success.messageEventId!,
          messageKind: EventKind.fileMessage,
          fileType: fileMetadata.fileType,
          encryptionAlgorithm: fileMetadata.encryptionAlgorithm,
          decryptionKey: fileMetadata.decryptionKey,
          decryptionNonce: fileMetadata.decryptionNonce,
          fileHash: fileHash,
          originalFileHash: fileMetadata.originalFileHash,
          fileSize: fileMetadata.fileSize,
          dimensions: fileMetadata.dimensions,
          blurhash: fileMetadata.blurhash,
          thumbnailUrl: fileMetadata.thumbnailUrl,
          // With the `p` tags: a destroyed room's membership is rebuilt from
          // them (#8407).
          tagsJson: jsonEncode(groupRumor.tags),
          ownerPubkey: owner,
        );

        requireCurrentSession();
        final existing = await _conversationsDao.getConversation(
          conversationId,
          ownerPubkey: owner,
        );
        requireCurrentSession();
        await _upsertSentConversationAndMarkRead(
          id: conversationId,
          participantPubkeys: jsonEncode(participants),
          isGroup: true,
          createdAt: existing?.createdAt ?? now,
          lastMessageId: groupRumor.id,
          lastMessageContent: _filePreviewToken(fileMetadata.fileType),
          lastMessageTimestamp: groupRumor.createdAt,
          lastMessageSenderPubkey: owner,
          ownerPubkey: owner,
          dmProtocol: existing?.dmProtocol,
        );
        requireCurrentSession();
      });
    } on _FileSendSessionEnded {
      return endedAfterPublish();
    }
    if (ended()) return endedAfterPublish();
    return success;
  }

  // -------------------------------------------------------------------------
  // Send - NIP-04 fallback (Kind 4)
  // -------------------------------------------------------------------------

  /// Clears a `'nip04'` latch when the peer advertises a kind-10050 DM inbox.
  ///
  /// Weaker evidence than a NIP-17 event from them, and deliberately so: it is
  /// the only signal available on a thread where they never send anything. A
  /// client that publishes a kind-10050 implements NIP-17 and can read a gift
  /// wrap, so the cleartext twin buys them nothing.
  ///
  /// The clearing is one-way: nothing re-latches a thread
  /// (`_handleNip04Event` preserves the stored value — a property inherited
  /// from the pre-latch upsert, not a designed guard), so a kind-10050 left
  /// behind by a client the peer has since abandoned can permanently cut a
  /// legacy-only reader off from the one copy they can read. Accepted:
  /// #8519 weighs exactly this residual, and whether a later peer-authored
  /// kind-4 may re-latch is a receive-path decision of the same "decide
  /// whether" family, deliberately not taken here. A stale list held only in
  /// the local cache cannot clear the latch: a counterparty's lookup never
  /// reads the cache (#8528).
  ///
  /// Best-effort. A failure leaves the thread latched and the next send
  /// presents the same evidence again, so it must never cost the message.
  Future<void> _clearLatchOnAdvertisedInbox(
    String conversationId,
    DmInboxResolution state,
  ) async {
    if (state != DmInboxResolution.found) return;
    try {
      final cleared = await _conversationsDao.clearNip04ProtocolLatch(
        conversationId,
        ownerPubkey: _userPubkey,
      );
      if (cleared) {
        Log.info(
          'Cleared the nip04 protocol latch on conversation $conversationId: '
          'the recipient advertises a kind-10050 DM inbox, so the legacy '
          'kind-4 copy is no longer published to them',
          category: LogCategory.system,
        );
      }
    } on Object catch (e) {
      Log.warning(
        'Could not clear the nip04 protocol latch on conversation '
        '$conversationId from the advertised inbox: $e — the thread keeps '
        'dual-sending until the next attempt',
        category: LogCategory.system,
      );
    }
  }

  /// The event id to put in a kind-4 `e` tag for a reply, or `null` when the
  /// reply target is not one the legacy recipient can resolve.
  ///
  /// Returns the id only for a peer-authored row with the NIP-04 arrival shape,
  /// so the reference names a public event the recipient has seen. Own NIP-17
  /// sends before #2654 also have `id == giftWrapId` (#8211/#8216), so sender
  /// identity is required to keep those private wrap ids out of public tags.
  Future<String?> _resolveNip04ReplyTag(String? replyToId) async {
    if (replyToId == null) return null;
    try {
      final row = await _directMessagesDao.getMessageById(
        replyToId,
        ownerPubkey: _userPubkey,
      );
      if (row == null) return null;
      final arrivedFromPeerOverNip04 =
          row.senderPubkey != _userPubkey && row.id == row.giftWrapId;
      return arrivedFromPeerOverNip04 ? row.id : null;
    } on Object catch (e) {
      // Best-effort threading must never cost the message. A lookup failure
      // sends the copy untagged rather than not at all.
      Log.warning(
        'Could not resolve a NIP-04 reply tag for $replyToId: $e — sending '
        'the legacy kind-4 copy unthreaded',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Starts [_sendNip04Message] off the send's critical path.
  ///
  /// This leg is best-effort legacy interop, so it stays `unawaited`. Only
  /// thrown failures land in the handler below — a signer that reports by
  /// THROWING (Keycast's RPC layer raises RpcException on 401/403/504, and a
  /// bunker request raises TimeoutException). Signers that report by
  /// returning null, and every relay refusal, are logged inside
  /// [_sendNip04Message] instead, because a returned failure never reaches
  /// this handler (#8262).
  void _fireNip04Copy({
    required String recipientPubkey,
    required String content,
    required String messageId,
    required String conversationId,
    String? replyToId,
  }) {
    unawaited(
      _sendNip04Message(
        recipientPubkey: recipientPubkey,
        content: content,
        messageId: messageId,
        conversationId: conversationId,
        replyToId: replyToId,
      ).catchError((Object e, StackTrace stackTrace) {
        Log.error(
          'NIP-04 fallback threw — the legacy kind-4 copy of message '
          '$messageId for ${pubkeyForLogs(recipientPubkey)} was not sent: $e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
      }),
    );
  }

  /// Whether [rumor] is a plain kind-14 text message: no tags beyond its
  /// recipient, a reply reference, the client-internal send batch token and
  /// the typing marker.
  ///
  /// The `p` and `e` tags must name [recipientPubkey] and [replyToId]. Any
  /// other one is a structured tag a caller added, so it fails closed.
  static bool _isPlainTextRumor(
    Event rumor, {
    required String recipientPubkey,
    required String? replyToId,
  }) =>
      rumor.kind == EventKind.privateDirectMessage &&
      rumor.tags.every(
        (tag) =>
            tag.length >= 2 &&
            switch (tag.first) {
              'p' => tag[1] == recipientPubkey,
              'e' => tag[1] == replyToId,
              _sendBatchTagKey || DmPushTickets.tag || dmSignalsTagName => true,
              _ => false,
            },
      );

  /// Whether [rumor] has the shape the share sheet queued before outbox rows
  /// recorded `isVideoShare`: a kind-14 video citation with no tags beyond its
  /// recipient, the `q` citation, the send batch token and the typing marker.
  ///
  /// A reel reply carries an `e` tag and a question answer its question tag,
  /// so neither matches.
  static bool _isLegacyShareSheetRumor(
    Event rumor, {
    required String recipientPubkey,
  }) =>
      rumor.kind == EventKind.privateDirectMessage &&
      DmSharedVideoCitation.parse(rumor.tags) != null &&
      rumor.tags.every(
        (tag) =>
            tag.length >= 2 &&
            switch (tag.first) {
              'p' => tag[1] == recipientPubkey,
              'q' ||
              _sendBatchTagKey ||
              DmPushTickets.tag ||
              dmSignalsTagName => true,
              _ => false,
            },
      );

  /// Sends the legacy kind-4 copy of a message to [recipientPubkey], on a
  /// thread still latched to NIP-04.
  ///
  /// Every outcome is logged rather than returned: the caller fires this
  /// unawaited, so a returned failure that logged nothing was invisible on both
  /// devices — the sender saw a delivered message and the legacy recipient
  /// never got one (#8262).
  ///
  /// A copy no relay accepted is published again, up to
  /// [_nip04CopyRetryDelays] more times, while its message and its latch last
  /// (#8506). Preparation runs once: retrying it would re-encrypt and re-sign,
  /// and the recipient could see the same message twice under two ids.
  Future<void> _sendNip04Message({
    required String recipientPubkey,
    required String content,
    required String messageId,
    required String conversationId,
    String? replyToId,
  }) async {
    final ownerPubkey = _userPubkey;
    final generation = _resetGeneration;
    final signed = await _prepareNip04Copy(
      recipientPubkey: recipientPubkey,
      content: content,
      replyToId: replyToId,
      ownerPubkey: ownerPubkey,
      generation: generation,
    );
    if (signed == null) return;
    await _attemptNip04Copy((
      signed: signed,
      recipientPubkey: recipientPubkey,
      messageId: messageId,
      conversationId: conversationId,
      ownerPubkey: ownerPubkey,
      generation: generation,
    ), attempt: 1);
  }

  /// Encrypts, builds and signs the kind-4 copy, or logs why it could not and
  /// returns `null`.
  ///
  /// A signer that reports failure by throwing — Keycast's RPC layer raises
  /// `RpcException`, a bunker request `TimeoutException` — is left to the
  /// caller.
  ///
  /// Encryption, the reply lookup and signing await the signer and the
  /// database, and an account switch or a stop can land in between. A copy
  /// whose session, identified by [ownerPubkey] and [generation], ended
  /// meanwhile is abandoned: before signing, so the outgoing account's signer,
  /// which may be a remote Keycast or bunker signer, is not asked to sign for
  /// a session that is over; after signing, because a copy with no live
  /// session has no standing to publish, as a retry has none.
  Future<Event?> _prepareNip04Copy({
    required String recipientPubkey,
    required String content,
    required String ownerPubkey,
    required int generation,
    String? replyToId,
  }) async {
    final signer = _signer;
    if (signer == null) {
      Log.warning(
        'NIP-04 fallback: no signer for ${pubkeyForLogs(recipientPubkey)} — '
        'the legacy kind-4 copy was not sent',
        category: LogCategory.system,
      );
      return null;
    }

    final ciphertext = await signer.encrypt(recipientPubkey, content);
    if (ciphertext == null) {
      // A signer can do NIP-44 (used by the NIP-17 leg) and still lack
      // NIP-04: it is a separate capability, and a null here means the
      // signer cannot do NIP-04 at all. A refusal throws instead (#8713) and
      // is logged by [_fireNip04Copy].
      Log.warning(
        'NIP-04 fallback: encrypt returned null for '
        '${pubkeyForLogs(recipientPubkey)} — the legacy kind-4 copy was not '
        'sent',
        category: LogCategory.system,
      );
      return null;
    }

    // NIP-04 reply tags are public. Resolve through the stored row so only a
    // kind-4 id already visible to the peer can leave this private store.
    final replyTag = await _resolveNip04ReplyTag(replyToId);
    void logSessionEnded() => Log.info(
      'NIP-04 fallback: the account session ended while the legacy kind-4 '
      'copy for ${pubkeyForLogs(recipientPubkey)} was being prepared — it '
      'was not sent',
      category: LogCategory.system,
    );
    if (_ingestSessionEnded(ownerPubkey, generation)) {
      logSessionEnded();
      return null;
    }
    final event = Event(ownerPubkey, EventKind.directMessage, [
      ['p', recipientPubkey],
      if (replyTag != null) ['e', replyTag],
    ], ciphertext);

    final signed = await signer.signEvent(event);
    if (signed == null) {
      Log.warning(
        'NIP-04 fallback: signEvent returned null for '
        '${pubkeyForLogs(recipientPubkey)} — the legacy kind-4 copy was not '
        'sent',
        category: LogCategory.system,
      );
      return null;
    }
    if (_ingestSessionEnded(ownerPubkey, generation)) {
      logSessionEnded();
      return null;
    }
    return signed;
  }

  /// Publishes [copy] as attempt number [attempt], and schedules the next
  /// attempt when no relay accepted it.
  ///
  /// Every attempt publishes the same signed event. An `OK` deadline can pass
  /// after a relay stored the event, and a relay answers the repeat with
  /// `duplicate:` on `true` (01.md:169), so the recipient still sees one
  /// message.
  Future<void> _attemptNip04Copy(
    _Nip04Copy copy, {
    required int attempt,
  }) async {
    final attempts = _nip04CopyRetryDelays.length + 1;
    final recipient = pubkeyForLogs(copy.recipientPubkey);
    final eventId = copy.signed.id;
    if (attempt > 1) {
      final stopReason = await _nip04CopyRetryStopReason(copy);
      if (stopReason != null) {
        Log.info(
          'NIP-04 fallback: not retrying the legacy kind-4 copy for '
          '$recipient (event $eventId) — $stopReason',
          category: LogCategory.system,
        );
        return;
      }
    }

    // OK-confirm the kind 4. `publishEvent` reports success on a WebSocket
    // frame write, so a relay answering `OK false` — rate limited, blocked by
    // policy, caught by a spam filter — came back as a delivered message.
    // Branch on the OK boolean and never on the reason prefix: NIP-01 puts
    // `duplicate:` and `pow:` on `true` (01.md:166-167).
    PublishOutcome? outcome;
    String failure;
    try {
      outcome = await _nostrClient.publishEventAwaitOk(copy.signed);
      failure = outcome.summary;
    } on Object catch (e) {
      failure = 'the publish threw: $e';
    }
    if (outcome != null && outcome.acceptedByAny) {
      _logNip04CopyAccepted(copy, outcome, attempt: attempt);
      return;
    }

    if (attempt >= attempts) {
      Log.error(
        'NIP-04 fallback: no relay accepted the legacy kind-4 copy for '
        '$recipient (event $eventId) after $attempts attempts — $failure; '
        'giving up, so this message will not reach them over NIP-04',
        category: LogCategory.system,
      );
      return;
    }
    // A publish can outlast the session that signed the copy; a timer armed
    // after the teardown would never be cancelled by it.
    if (_ingestSessionEnded(copy.ownerPubkey, copy.generation)) {
      Log.info(
        'NIP-04 fallback: no relay accepted the legacy kind-4 copy for '
        '$recipient (event $eventId) on attempt $attempt/$attempts — '
        '$failure; not retrying, the account session that signed it has ended',
        category: LogCategory.system,
      );
      return;
    }
    final delay = _nip04CopyRetryDelays[attempt - 1];
    Log.warning(
      'NIP-04 fallback: no relay accepted the legacy kind-4 copy for '
      '$recipient (event $eventId) on attempt $attempt/$attempts — $failure; '
      'retrying in ${delay.inSeconds}s',
      category: LogCategory.system,
    );
    late final Timer retry;
    retry = Timer(delay, () {
      _nip04CopyRetryTimers.remove(retry);
      unawaited(
        _attemptNip04Copy(copy, attempt: attempt + 1).catchError((
          Object e,
          StackTrace stackTrace,
        ) {
          Log.error(
            'NIP-04 fallback: retrying the legacy kind-4 copy for $recipient '
            '(event $eventId) threw: $e',
            category: LogCategory.system,
            error: e,
            stackTrace: stackTrace,
          );
        }),
      );
    });
    _nip04CopyRetryTimers[retry] = copy;
  }

  /// Why a pending retry of [copy] must not run, or `null` when it may.
  ///
  /// A retry republishes cleartext metadata, so it needs the same standing the
  /// first attempt had: the session that signed it, a message the user has not
  /// deleted, and a thread still latched to NIP-04.
  Future<String?> _nip04CopyRetryStopReason(_Nip04Copy copy) async {
    const sessionEnded = 'the account session that signed it has ended';
    if (_ingestSessionEnded(copy.ownerPubkey, copy.generation)) {
      return sessionEnded;
    }
    try {
      final message = await _directMessagesDao.getMessageById(
        copy.messageId,
        ownerPubkey: copy.ownerPubkey,
      );
      // Delete-for-everyone keeps the row as dedup evidence; removing the
      // conversation deletes it.
      if (message == null || message.isDeleted) {
        return 'the message was deleted';
      }
      final conversation = await _conversationsDao.getConversation(
        copy.conversationId,
        ownerPubkey: copy.ownerPubkey,
      );
      if (conversation?.dmProtocol != 'nip04') {
        return 'the thread is no longer latched to nip04';
      }
    } on Object catch (e, stackTrace) {
      Log.warning(
        'NIP-04 fallback: could not read back the message or thread of the '
        'legacy kind-4 copy (event ${copy.signed.id}): $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return 'its message or thread could not be read back';
    }
    return _ingestSessionEnded(copy.ownerPubkey, copy.generation)
        ? sessionEnded
        : null;
  }

  void _logNip04CopyAccepted(
    _Nip04Copy copy,
    PublishOutcome outcome, {
    required int attempt,
  }) {
    final attempts = _nip04CopyRetryDelays.length + 1;
    final recipient = pubkeyForLogs(copy.recipientPubkey);
    final eventId = copy.signed.id;
    // Partial acceptance still counts as sent, but a relay that refused is
    // worth a line: a policy or rate-limit refusal is invisible otherwise.
    if (outcome.rejectedBy.isNotEmpty) {
      Log.warning(
        'NIP-04 fallback: legacy kind-4 copy (event $eventId) refused by '
        '${outcome.rejectedBy.length} relay(s) but accepted elsewhere — '
        '${outcome.summary}',
        category: LogCategory.system,
      );
    }

    // Say so on SUCCESS too, not only on the failure paths #8262 instrumented.
    // A cleartext kind 4 leaving the device is the event worth a line: the
    // NIP-17 leg logs `Successfully published` either way, so without this a
    // support log for a latched thread reads as an ordinary private send with
    // no trace that a public-metadata copy went out beside it (#8519).
    Log.info(
      'NIP-04 fallback: published the legacy kind-4 copy for $recipient '
      '(event $eventId) on attempt $attempt/$attempts — this thread is still '
      'latched to nip04, so its metadata is public',
      category: LogCategory.system,
    );
  }

  /// Cancels every pending kind-4 copy retry. Shared by [_resetState] and
  /// [stopListening].
  void _cancelNip04CopyRetries() {
    for (final MapEntry(key: retry, value: copy)
        in _nip04CopyRetryTimers.entries) {
      retry.cancel();
      Log.info(
        'NIP-04 fallback: cancelled the pending retry of the legacy kind-4 '
        'copy for ${pubkeyForLogs(copy.recipientPubkey)} (event '
        '${copy.signed.id}) — the account session ended before it ran',
        category: LogCategory.system,
      );
    }
    _nip04CopyRetryTimers.clear();
  }

  // -------------------------------------------------------------------------
  // Query - Conversations
  // -------------------------------------------------------------------------

  /// Watch conversations (reactive stream), newest first.
  ///
  /// When [limit] is provided, only the top [limit] conversations are
  /// watched. Omit for all conversations.
  ///
  /// A text message the user has sent shows as its conversation's last
  /// message from the moment it is queued, as it does in the thread, and not
  /// only once relays accept it. It stops showing if the send fails or is
  /// cancelled, except a new conversation's first message, which is stored
  /// with the conversation when it is queued. A video message shows once it
  /// is sent. This holds for every conversation stream here; one-shot reads
  /// such as [getConversations] return the stored rows.
  Stream<List<DmConversation>> watchConversations({int? limit}) {
    final owner = _ownerPubkey;
    if (owner == null) return Stream.value(const <DmConversation>[]);
    return _watchConversationRows(
      owner,
      () => _conversationsDao.watchAllConversations(
        limit: limit,
        ownerPubkey: owner,
      ),
    );
  }

  /// Get a single conversation by ID.
  ///
  /// Returns `null` if no conversation with the given ID exists, or if no
  /// owner is known. Ownerless reads fail closed because the DAO's legacy
  /// null-owner contract otherwise widens them to every row.
  Future<DmConversation?> getConversation(String conversationId) async {
    final owner = _ownerPubkey;
    if (owner == null) return null;
    await _awaitInitialConversationMaintenance();
    final row = await _conversationsDao.getConversation(
      conversationId,
      ownerPubkey: owner,
    );
    return row == null
        ? null
        : (await _withPreviewMetadata([row], owner)).single;
  }

  /// Get all conversations.
  Future<List<DmConversation>> getConversations() async {
    final owner = _ownerPubkey;
    if (owner == null) return const [];
    await _awaitInitialConversationMaintenance();
    final rows = await _conversationsDao.getAllConversations(
      ownerPubkey: owner,
    );
    return _withPreviewMetadata(rows, owner);
  }

  /// For each conversation in [excludedSendersByConversation], what its inbox
  /// row shows once that conversation's excluded senders are set aside
  /// (#10150).
  ///
  /// Takes plain data: the caller decides whom to exclude, so this never
  /// consults a block or mute list. Give each conversation only its own
  /// members. A conversation the viewer has no row for is left out, and so is
  /// every conversation while no owner is known. Only reads, so the stored row
  /// and its read state stay as they are, and dropping a sender from the set
  /// restores what the row showed before.
  Future<Map<String, DmVisibleActivity>> visibleActivityExcluding(
    Map<String, Set<String>> excludedSendersByConversation,
  ) async {
    final owner = _ownerPubkey;
    if (owner == null || excludedSendersByConversation.isEmpty) return const {};
    await _awaitInitialConversationMaintenance();
    final rows = await _conversationsDao.visibleActivityExcluding(
      excludedSendersByConversation,
      ownerPubkey: owner,
    );
    return {
      for (final MapEntry(key: id, value: row) in rows.entries)
        id: (
          lastMessageContent: row.content,
          lastMessageIsVideoShare: _hasVideoCitation(row.tagsJson),
          lastMessageSubject: normalizedDmSubject(row.subject),
          lastMessageTimestamp: row.createdAt,
          lastMessageSenderPubkey: row.senderPubkey,
          hasUnread: row.hasUnread,
        ),
    };
  }

  /// Watch conversations where the user has sent at least one message.
  ///
  /// Supports pagination via [limit]. These conversations are never
  /// message requests. With [unreadOnly], only unread ones: for a reader that
  /// counts unread conversations, so a write re-reads those rather than the
  /// whole inbox (#7923).
  ///
  /// A conversation whose participant list is empty is omitted: every caller
  /// resolves the counterparty through `dmConversationFirstPeer`, which falls
  /// back to `participantPubkeys.first` and so throws on it. A note to
  /// yourself, whose participants are the viewer twice, is kept.
  Stream<List<DmConversation>> watchAcceptedConversations({
    int? limit,
    bool unreadOnly = false,
  }) {
    final owner = _ownerPubkey;
    if (owner == null) return Stream.value(const <DmConversation>[]);
    return _watchConversationRows(
      owner,
      () => _conversationsDao.watchAcceptedConversations(
        limit: limit,
        ownerPubkey: owner,
        unreadOnly: unreadOnly,
      ),
    ).map(
      (conversations) => conversations
          .where(
            (conversation) => conversation.participantPubkeys.isNotEmpty,
          )
          .toList(),
    );
  }

  /// Watch conversations where the user has never sent a message.
  ///
  /// These are potential message requests. Final classification (based on
  /// follow state) is applied by [classifyPotentialRequests]. Returned
  /// without pagination since the list is typically small and needed in full.
  /// [unreadOnly] narrows it as it does for [watchAcceptedConversations].
  ///
  /// A row whose reply is on its way carries `currentUserHasSent`, and that
  /// reply as its last message unless a newer message came in, as
  /// [watchConversations] describes, so [classifyPotentialRequests] moves it
  /// out of Message requests at once. A reply that fails leaves the row a
  /// request.
  Stream<List<DmConversation>> watchPotentialRequests({
    bool unreadOnly = false,
  }) {
    final owner = _ownerPubkey;
    if (owner == null) return Stream.value(const <DmConversation>[]);
    return _watchConversationRows(
      owner,
      () => _conversationsDao.watchPotentialRequestConversations(
        ownerPubkey: owner,
        unreadOnly: unreadOnly,
      ),
    );
  }

  /// Ids of every conversation the user dismissed, including one with no
  /// message yet, which the conversation watches cannot report.
  Stream<Set<String>> watchDismissedConversationIds() {
    final owner = _ownerPubkey;
    if (owner == null) return Stream.value(const <String>{});
    return _conversationsDao.watchDismissedIds(ownerPubkey: owner);
  }

  /// Classifies potential request conversations by follow state.
  ///
  /// Conversations where `currentUserHasSent == false` are "potential
  /// requests". A conversation goes to the followed list (Messages tab)
  /// when EVERY deduplicated non-self participant is followed — a 1:1
  /// from a followed contact, or a group made up entirely of followed
  /// contacts. Any unfollowed participant makes it a true request, so a
  /// stranger added to a group still lands under Message requests.
  ///
  /// Participant counting uses the deduplicated non-self set, NOT the
  /// denormalized `DmConversation.isGroup` flag. That column is written
  /// from `participants.length > 2` and overwritten on every upsert, so
  /// it can drift from a row's real participants — which was stranding
  /// followed 1:1 peers under "Message requests" (#5374).
  ///
  /// A participant set that collapses to the viewer alone is a note to
  /// yourself, and goes to the followed list: nobody else is in it to make it
  /// a request. It normally never gets here, since every message in it is the
  /// user's own and so marks the conversation sent. A conversation with no
  /// participants at all is omitted from both lists, as
  /// [watchAcceptedConversations] omits it.
  ///
  /// A conversation the user has sent in is never a request, so one that
  /// carries `currentUserHasSent` goes to the followed list whoever is in it.
  /// The stored rows here never do; [watchPotentialRequests] marks one while
  /// the user's reply is on its way, before relays accept it.
  static ({List<DmConversation> followed, List<DmConversation> requests})
  classifyPotentialRequests(
    List<DmConversation> potentialRequests, {
    required String userPubkey,
    required bool Function(String) isFollowing,
  }) {
    final followed = <DmConversation>[];
    final requests = <DmConversation>[];

    for (final conversation in potentialRequests) {
      // Case-insensitive, matching [_isSelf]: `validatePubkey` accepts
      // upper-case hex, so an exact `!=` would keep the viewer in
      // `otherPubkeys` under a different casing and strand a followed 1:1
      // peer under Message requests — the #5374 failure mode.
      final otherPubkeys = conversation.participantPubkeys
          .where((pk) => !pubkeysEqual(pk, userPubkey))
          .toSet();

      if (otherPubkeys.isEmpty) {
        if (conversation.participantPubkeys.isNotEmpty) {
          followed.add(conversation);
        } else if (_classifyDiagnostics) {
          Log.debug(
            'classifyPotentialRequests → hidden conversation with no '
            'participants: ${conversation.id}',
            category: LogCategory.system,
          );
        }
        continue;
      }

      // A conversation whose every (deduplicated) non-self participant is
      // followed is not a request even if the user hasn't replied yet —
      // 1:1 or group alike. Derived from actual participants rather than
      // the stored `isGroup` flag, which can drift from the row's real
      // participants and mis-route followed 1:1 peers to requests (#5374).
      //
      final allFollowed = otherPubkeys.every(isFollowing);

      if (conversation.currentUserHasSent || allFollowed) {
        followed.add(conversation);
      } else {
        if (_classifyDiagnostics) {
          final follows = otherPubkeys
              .map((pk) => '$pk:${isFollowing(pk)}')
              .join(', ');
          Log.debug(
            'classifyPotentialRequests → request: '
            'conversationId=${conversation.id} '
            'isGroup=${conversation.isGroup} '
            'participantCount=${conversation.participantPubkeys.length} '
            'otherPubkeys=${otherPubkeys.map(pubkeyForLogs).join(", ")} '
            'follows={$follows}',
            category: LogCategory.system,
          );
        }
        requests.add(conversation);
      }
    }

    return (followed: followed, requests: requests);
  }

  /// Merges accepted conversations with followed-but-unreplied ones
  /// and sorts by timestamp descending.
  static List<DmConversation> mergeAndSort(
    List<DmConversation> accepted,
    List<DmConversation> followedPotential,
  ) {
    if (followedPotential.isEmpty) return accepted;
    return [...accepted, ...followedPotential]..sort((a, b) {
      return b.effectiveTimestamp.compareTo(a.effectiveTimestamp);
    });
  }

  /// Lifts the Divine Moderation support thread out of the inbox and request
  /// lists so it renders once, as the pinned row (#6283).
  ///
  /// Only a thread on [supportPubkey] is touched: the row routes on the
  /// returned conversation's own participants and nothing remaps the recipient
  /// between there and [sendMessage], so adopting a pre-rotation thread would
  /// send support replies to a retired key.
  ///
  /// A thread on a *retired* moderation key is therefore left in whichever list
  /// it arrived in, exactly like any other conversation. Those rows carry
  /// inbound moderation history that was visible before #6283, and until the
  /// archived read-only shape exists (#6416) keeping the original row is safer
  /// than hiding the user's only in-app entry point to that history.
  ///
  /// Shared with the unread badge rather than reimplemented there, so the
  /// count cannot drift from the rows the list actually renders (#4976).
  ///
  /// `supportConversationId` is the id the pinned row must open: non-null
  /// whenever a pin is possible at all, so a caller that wants to synthesize a
  /// stand-in row has both the go/no-go answer and the id without re-deriving
  /// either. It is null — along with `pinned` — when there is no identity to
  /// key on, or when the signed-in user *is* the moderation account, in which
  /// case both lists come back untouched.
  static ({
    DmConversation? pinned,
    String? supportConversationId,
    List<DmConversation> inbox,
    List<DmConversation> requests,
  })
  extractPinnedSupport({
    required String userPubkey,
    required String? supportPubkey,
    required List<DmConversation> inbox,
    required List<DmConversation> requests,
  }) {
    if (userPubkey.isEmpty ||
        supportPubkey == null ||
        supportPubkey.isEmpty ||
        userPubkey == supportPubkey) {
      return (
        pinned: null,
        supportConversationId: null,
        inbox: inbox,
        requests: requests,
      );
    }

    final currentId = computeConversationId([userPubkey, supportPubkey]);

    DmConversation? pinned;
    final remainingInbox = <DmConversation>[];
    for (final conversation in inbox) {
      if (conversation.id == currentId) {
        pinned ??= conversation;
      } else {
        remainingInbox.add(conversation);
      }
    }

    // An inbound-only moderation DM (the team wrote first) has
    // currentUserHasSent == false and lands in requests, not the inbox.
    final remainingRequests = <DmConversation>[];
    for (final conversation in requests) {
      if (conversation.id == currentId) {
        pinned ??= conversation;
      } else {
        remainingRequests.add(conversation);
      }
    }

    return (
      pinned: pinned,
      supportConversationId: currentId,
      inbox: remainingInbox,
      requests: remainingRequests,
    );
  }

  /// Watch unread conversation count (all conversations).
  Stream<int> watchUnreadCount() {
    final owner = _ownerPubkey;
    if (owner == null) return Stream.value(0);
    return _conversationsDao.watchUnreadCount(ownerPubkey: owner);
  }

  /// Watch unread count for accepted conversations only (excludes requests).
  Stream<int> watchUnreadAcceptedCount() {
    final owner = _ownerPubkey;
    if (owner == null) return Stream.value(0);
    return _conversationsDao.watchUnreadAcceptedCount(ownerPubkey: owner);
  }

  /// Mark a conversation as read.
  ///
  /// Advances the conversation's read cursor (see
  /// [ConversationsDao.markAsRead]) and schedules a debounced cross-device
  /// read-state marker publish (#4977).
  /// Returns false without writing when no owner is known or no visible row
  /// exists. An already-read row is a successful, idempotent write.
  /// The owner check matters: [ConversationsDao.markAsRead] drops its owner
  /// clause entirely for a null owner, leaving a bare
  /// `UPDATE ... WHERE id = ?` that would advance any account's cursor.
  Future<bool> markConversationAsRead(String conversationId) async {
    final owner = _ownerPubkey;
    if (owner == null) {
      Log.warning(
        'Mark as read skipped: no account owns this repository',
        category: LogCategory.system,
      );
      return false;
    }
    final lease = _readLease(owner);
    final boundaries = await _readStateWriter.remember(
      lease,
      {conversationId},
      _participantTupleKey,
      ignoreOwnMessages: _isNoticeThread,
    );
    if (!lease.isCurrent) return false;
    final boundary = boundaries[conversationId];
    final written = await lease.write(
      () async => _syncState == null
          ? await _conversationsDao.markAsRead(
              conversationId,
              ownerPubkey: owner,
            )
          : boundary != null &&
                await _applyReadCursorPreservingBoundary(
                  conversationId,
                  boundary,
                  ownerPubkey: owner,
                ),
    );
    if (!written) {
      // Info, not warning: opening a thread that has no row yet lands here.
      Log.info(
        'Mark as read found no conversation row for $conversationId',
        category: LogCategory.system,
      );
      return false;
    }
    _scheduleReadMarkerPublish();
    return true;
  }

  /// Mark multiple conversations as read in a single batch.
  ///
  /// Returns true when every distinct requested conversation was found
  /// (including already-read rows), or the list is empty. Returns false for
  /// missing rows, and for an unknown owner without writing — see
  /// [markConversationAsRead]. Partial writes still sync their read cursors.
  Future<bool> markConversationsAsRead(List<String> conversationIds) async {
    if (conversationIds.isEmpty) return true;
    final owner = _ownerPubkey;
    if (owner == null) {
      Log.warning(
        'Batch mark as read skipped: no account owns this repository',
        category: LogCategory.system,
      );
      return false;
    }
    final ids = conversationIds.toSet().toList();
    final lease = _readLease(owner);
    final boundaries = await _readStateWriter.remember(
      lease,
      ids.toSet(),
      _participantTupleKey,
      ignoreOwnMessages: _isNoticeThread,
    );
    if (!lease.isCurrent) return false;
    var written = 0;
    if (_syncState == null) {
      written = await lease.write(
        () => _conversationsDao.markMultipleAsRead(
          ids,
          ownerPubkey: owner,
        ),
      );
    } else {
      for (final entry in boundaries.entries) {
        if (!lease.isCurrent) return false;
        if (await lease.write(
          () => _applyReadCursorPreservingBoundary(
            entry.key,
            entry.value,
            ownerPubkey: owner,
          ),
        )) {
          written++;
        }
      }
    }
    if (written > 0) _scheduleReadMarkerPublish();
    if (written == ids.length) return true;
    Log.warning(
      'Batch mark as read found $written of ${ids.length} conversations',
      category: LogCategory.system,
    );
    return false;
  }

  /// Put a conversation aside locally, retaining messages and acceptance state.
  /// Restoring makes it visible again. A newer incoming message also restores
  /// it through the conversation upsert. Account dismissal sync captures the
  /// exact through-message boundary; read cursors retain their existing marker.
  ///
  /// A conversation with no stored row, like a support chat nobody wrote in,
  /// is dismissed under its [participantPubkeys], and any message lifts it.
  ///
  /// An unread conversation the removal policy protects is left as it is, so a
  /// moderation notice that arrives while the menu is open is never put aside
  /// unseen (#12038).
  ///
  /// Returns false for such an unread conversation, when a message that arrived
  /// meanwhile keeps the conversation in view, and when the session ended
  /// first.
  Future<bool> setConversationDismissed(
    String conversationId, {
    required bool dismissed,
    List<String> participantPubkeys = const [],
  }) async {
    final owner = _ownerPubkey;
    if (owner == null) {
      throw StateError('Cannot dismiss a conversation without a known owner.');
    }
    final lease = _readLease(owner);
    if (!lease.isCurrent) return false;
    final state = _accountStateRepository;
    if (state != null && state.pubkey != owner) {
      throw StateError('Dismissal state belongs to another account');
    }
    final stored = await _conversationsDao.getConversation(
      conversationId,
      ownerPubkey: owner,
    );
    if (!lease.isCurrent) return false;
    final isNoticeThread = stored == null
        ? isRemovalProtectedParticipants(participantPubkeys)
        : _isNoticeThread(stored);
    final captured = await _conversationsDao.captureDismissalBoundary(
      conversationId,
      ownerPubkey: owner,
      ignoreOwnMessages: isNoticeThread,
    );
    if (!lease.isCurrent) return false;
    // Read after the boundary, so a message stored in between shows up here as
    // unread. One stored later lies beyond the boundary and stays visible.
    final row = await _conversationsDao.getConversation(
      conversationId,
      ownerPubkey: owner,
    );
    if (!lease.isCurrent) return false;
    if (row == null &&
        computeConversationId(participantPubkeys) != conversationId) {
      throw StateError('Conversation is no longer available.');
    }
    if (dismissed && _holdsUnreadNotice(row)) return false;
    if (state != null || _syncState != null) {
      final key = _participantTupleKey(
        row?.participantPubkeys ?? jsonEncode(participantPubkeys),
      );
      if (key == null) {
        throw StateError('Conversation participants are unavailable.');
      }
      final boundary =
          captured ?? (timestamp: 0, knownMessageIds: const <String>{});
      if (dismissed) {
        await lease.write(
          () async => _syncState?.rememberReadCursors(
            owner,
            {key: boundary.timestamp},
            boundaryMessageIds: {key: boundary.knownMessageIds},
          ),
        );
        if (!lease.isCurrent) return false;
      }
      await lease.write(
        () async => state?.setValue(
          key,
          dismissed
              ? {
                  'through': boundary.timestamp,
                  'known': boundary.knownMessageIds.toList()..sort(),
                }
              : null,
        ),
      );
      if (!lease.isCurrent) return false;
      final changed = await lease.write(
        () => _conversationsDao.applySyncedDismissal(
          conversationId,
          ownerPubkey: owner,
          dismissed: dismissed,
          boundaryTimestamp: boundary.timestamp,
          knownMessageIds: boundary.knownMessageIds,
          ignoreOwnMessages: isNoticeThread,
        ),
      );
      if (dismissed) _scheduleReadMarkerPublish();
      return changed;
    } else {
      final changed = await lease.write(
        () => _conversationsDao.setDismissed(
          conversationId,
          ownerPubkey: owner,
          dismissed: dismissed,
        ),
      );
      if (!changed) throw StateError('Conversation is no longer available.');
    }
    if (dismissed) _scheduleReadMarkerPublish();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Cross-device read-state sync (#4977)
  // ---------------------------------------------------------------------------

  /// Schedule a debounced publish of the read-state marker so a burst of reads
  /// coalesces into one self-encrypted kind-30078 marker.
  void _scheduleReadMarkerPublish() {
    if (_disposed || !isInitialized) return;
    _readMarkerDebounce?.cancel();
    _readMarkerDebounce = Timer(
      _readMarkerDebounceDelay,
      () => unawaited(flushPendingReadState()),
    );
  }

  Future<void>? _readFlush;
  final Duration _readStateRetryDelay;
  Timer? _readRetryTimer;
  int _readRetryAttempt = 0;

  /// Set when a retry would fail the same way: the signer needs the user, or
  /// every relay refused the marker for good. Only an explicit flush (a read,
  /// start-up, a reconnect) clears it; the timer does not.
  bool _readTimerRetryPaused = false;

  /// An explicit flush arrived while an attempt was in flight. That attempt's
  /// snapshot may predate the reads that asked for it, and it may end by
  /// pausing retries, so one more explicit flush runs after it.
  bool _readExplicitFlushQueued = false;

  void _resetReadMarkerFlush() {
    _readMarkerDebounce?.cancel();
    _readMarkerDebounce = null;
    _readRetryTimer?.cancel();
    _readRetryTimer = null;
    _readRetryAttempt = 0;
    _readTimerRetryPaused = false;
    _readExplicitFlushQueued = false;
    _readFlush = null;
  }

  /// Whether this account has durable read actions awaiting relay delivery.
  bool get hasPendingReadState {
    final owner = _ownerPubkey;
    return owner != null && (_syncState?.pendingReadRevision(owner) ?? 0) > 0;
  }

  void _schedulePendingReadRetry() {
    if (_disposed ||
        _readTimerRetryPaused ||
        !hasPendingReadState ||
        !isInitialized ||
        _messageService == null) {
      return;
    }
    if (_readRetryTimer != null) return;
    final milliseconds = min(
      60000,
      _readStateRetryDelay.inMilliseconds * (1 << min(_readRetryAttempt, 10)),
    );
    _readRetryAttempt++;
    _readRetryTimer = Timer(Duration(milliseconds: milliseconds), () {
      _readRetryTimer = null;
      unawaited(_flushReadStateWithPolicy(explicit: false));
    });
  }

  /// Retries durable reads without requiring another user action.
  Future<void> flushPendingReadState() =>
      _flushReadStateWithPolicy(explicit: true);

  Future<void> _flushReadStateWithPolicy({required bool explicit}) {
    if (_disposed) return Future<void>.value();
    if (explicit) _readTimerRetryPaused = false;
    if (_readTimerRetryPaused) return Future<void>.value();
    _readMarkerDebounce?.cancel();
    _readMarkerDebounce = null;
    final running = _readFlush;
    if (running != null) {
      if (explicit) _readExplicitFlushQueued = true;
      return running;
    }
    final generation = _resetGeneration;
    final operation = _applyAccountDismissals().then((_) async {
      if (!_disposed && generation == _resetGeneration) {
        await _publishReadMarker();
      }
    });
    _readFlush = operation;
    return operation.whenComplete(() {
      if (!identical(_readFlush, operation)) return;
      _readFlush = null;
      if (_readExplicitFlushQueued) {
        _readExplicitFlushQueued = false;
        unawaited(_flushReadStateWithPolicy(explicit: true));
        return;
      }
      if (hasPendingReadState) {
        _schedulePendingReadRetry();
      } else {
        _readRetryTimer?.cancel();
        _readRetryTimer = null;
        _readRetryAttempt = 0;
      }
    });
  }

  /// Build the current per-conversation read-cursor map and publish it as a
  /// self-addressed, NIP-44-sealed kind-30078 marker (#4977 v1).
  ///
  /// The revision is acknowledged only once a relay accepts the marker;
  /// otherwise it stays owed (#11979): retried by timer, or, when every relay
  /// refused it for good or the signer needs the user, on the next explicit
  /// flush (a read, start-up, a reconnect). Published through the
  /// normal pool so the marker keeps the pool's write redundancy; other
  /// devices and a reinstall recover it from the same pool that receives
  /// Divine's DM traffic.
  Future<void> _publishReadMarker() async {
    final service = _messageService;
    if (service == null || !isInitialized) return;
    final gen = _resetGeneration;
    final owner = _ownerPubkey;
    if (owner == null) return;
    final lease = _readLease(owner);
    if (!lease.isCurrent) return;
    try {
      final conversations = await _conversationsDao.getAllConversations(
        ownerPubkey: owner,
      );
      if (!lease.isCurrent) return;
      final snapshot = await _syncState?.readPublicationSnapshot(owner);
      if (!lease.isCurrent) return;
      final revision = snapshot?.revision ?? 0;
      if (_syncState != null && revision == 0) return;
      final journal = snapshot?.cursors ?? const <String, int>{};
      final raised = <String, int>{};
      final unrecorded = <String, int>{};
      // Newest conversation first, so the reverse below ends with it.
      for (final convo in conversations) {
        final cursor = convo.lastReadTimestamp;
        if (cursor == null || cursor <= 0) continue;
        final tupleKey = _participantTupleKey(convo.participantPubkeys);
        if (tupleKey == null) continue;
        final recorded = journal[tupleKey];
        if (recorded == null) {
          unrecorded[tupleKey] = max(cursor, unrecorded[tupleKey] ?? 0);
        } else if (cursor > recorded) {
          raised[tupleKey] = max(cursor, raised[tupleKey] ?? 0);
        }
      }
      // What a marker with too many conversations keeps comes last: the ones
      // read here, then the most recent of the rest.
      final readMap = <String, int>{
        ...Map.fromEntries(unrecorded.entries.toList().reversed),
        for (final entry in journal.entries)
          entry.key: raised[entry.key] ?? entry.value,
      };
      final content = DmReadMarker.encode(readMap);
      if (content == null) {
        await lease.write(
          () async => _syncState?.acknowledgeReadRevision(owner, revision),
        );
        return;
      }
      if (!lease.isCurrent) return;
      final published = await service.publishSelfApplicationMarkerDetailed(
        content: content,
        tags: const [
          ['d', _readMarkerDTag],
        ],
        canPublish: () => lease.isCurrent,
      );
      if (!lease.isCurrent ||
          _disposed ||
          _resetGeneration != gen ||
          _ownerPubkey != owner) {
        return;
      }
      switch (published) {
        case SelfApplicationMarkerResult.published:
          await lease.write(
            () async => _syncState?.acknowledgeReadRevision(owner, revision),
          );
        case SelfApplicationMarkerResult.refused ||
            SelfApplicationMarkerResult.signerUnavailable:
          _readTimerRetryPaused = true;
          _readRetryTimer?.cancel();
          _readRetryTimer = null;
        case SelfApplicationMarkerResult.retryableFailure:
          // Left owed; the flush that ran this schedules the timer retry.
          break;
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'DM read-marker publish failed (non-fatal): $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// The canonical cross-client wire key for a conversation: its participant
  /// pubkeys, sorted, comma-joined (matching divine-web's form). Each client
  /// maps this tuple to its own internal conversation id. Returns null when
  /// [participantPubkeysJson] can't be parsed.
  String? _participantTupleKey(String participantPubkeysJson) {
    try {
      final list = (jsonDecode(participantPubkeysJson) as List<dynamic>)
          .cast<String>();
      if (list.isEmpty) return null;
      final sorted = List<String>.from(list)..sort();
      return sorted.join(',');
    } on Object {
      return null;
    }
  }

  /// Reconcile a restored kind-30078 read-state marker rumor (#4977): advance
  /// each conversation's read cursor to the marker's timestamp (forward-only
  /// max). A conversation not yet ingested (marker processed before its
  /// messages) is stashed in [_pendingReadCursors], applied by
  /// [_applyQueuedReadCursor] once a message creates its row, and flushed
  /// again when the drain completes.
  ///
  /// Finishes for the account it started with even when the session ends
  /// meanwhile: nothing makes a relay send the marker again.
  Future<void> _reconcileReadMarker(Event rumor) async {
    if (!_hasReadMarkerDTag(rumor)) return;
    // The marker is a self-authored control message: the sender gift-wraps it
    // to their own pubkey, so the only legitimate author is the local user.
    // `rumor.pubkey` is the seal signer, authenticated by the Schnorr check in
    // GiftWrapUtil on every unwrap path, so anything else is forged — the
    // conversation id below is derived from participant pubkeys alone, which
    // are public. Fail closed when the local pubkey is unknown. #7343.
    if (_userPubkey.isEmpty || rumor.pubkey != _userPubkey) {
      Log.debug(
        'Ignoring DM read marker ${rumor.id}: author mismatch '
        '(event=${pubkeyForLogs(rumor.pubkey)}, '
        'user=${pubkeyForLogs(_userPubkey)})',
        category: LogCategory.system,
      );
      return;
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(rumor.content);
    } on Object {
      return;
    }
    if (decoded is! Map) return;
    final read = decoded['read'];
    if (read is! Map) return;
    // The cursor only ever moves forward, so an out-of-range value can never be
    // undone: one marker published by a device with a corrupt clock would pin
    // every conversation read for good. Clamp to the local clock, the same way
    // an incoming rumor's own created_at is clamped for ordering. #7343.
    final clock = DmClock.now();
    final cursors = <String, int>{};
    for (final entry in read.entries) {
      final tupleKey = entry.key;
      final ts = entry.value;
      if (tupleKey is! String || ts is! int) continue;
      final cursor = clock.atMostNow(ts);
      final pubkeys = tupleKey.split(',');
      if (pubkeys.length < 2) continue;
      final conversationId = computeConversationId(pubkeys);
      cursors[conversationId] = max(cursor, cursors[conversationId] ?? 0);
    }
    final owner = _ownerPubkey;
    if (owner == null) return;
    final missing = await _applyReadCursors(cursors, ownerPubkey: owner);
    if (_ownerPubkey != owner) return;
    for (final entry in missing.entries) {
      _pendingReadCursors[entry.key] = max(
        entry.value,
        _pendingReadCursors[entry.key] ?? 0,
      );
    }
  }

  /// Applies [cursors], keyed by conversation id, and returns those whose
  /// conversation is not stored yet. Stops early once [isCurrent] is false.
  ///
  /// A marker names every conversation read on any device, and each publish
  /// comes back here, so most of its cursors move nothing. Writing them anyway
  /// made the inbox reload once per conversation.
  Future<Map<String, int>> _applyReadCursors(
    Map<String, int> cursors, {
    required String ownerPubkey,
    bool Function()? isCurrent,
  }) async {
    final rows = await _conversationsDao.getConversationsByIds(
      cursors.keys,
      ownerPubkey: ownerPubkey,
    );
    // A message can have arrived in the second a chat was read. Where the read
    // state says it was not among those read, the chat is not done.
    final knownAtCursor = {
      for (final row in rows.values)
        row.id: ?_knownAtReadCursor(row, ownerPubkey),
    };
    final arrivedAtCursor = knownAtCursor.isEmpty
        ? const <String, Set<String>>{}
        : await _conversationsDao.getIncomingMessageIdsAtReadCursors(
            knownAtCursor.keys,
            ownerPubkey: ownerPubkey,
          );
    bool isDone(MapEntry<String, int> entry) =>
        _isReadThrough(rows[entry.key], entry.value) &&
        (knownAtCursor[entry.key]?.containsAll(
              arrivedAtCursor[entry.key] ?? const {},
            ) ??
            true);
    final moving = [
      for (final entry in cursors.entries)
        if (!isDone(entry)) entry,
    ];
    final missing = <String, int>{};
    for (var i = 0; i < moving.length; i += _readCursorBatchSize) {
      if (isCurrent != null && !isCurrent()) break;
      final batch = moving.skip(i).take(_readCursorBatchSize);
      // One transaction per batch, so watchers are told once for all of it.
      await _conversationsDao.runInTransaction(() async {
        for (final entry in batch) {
          final applied = await _applyReadCursorPreservingBoundary(
            entry.key,
            entry.value,
            ownerPubkey: ownerPubkey,
          );
          if (!applied) missing[entry.key] = entry.value;
        }
      });
    }
    return missing;
  }

  /// The messages known to have been read here in the second the read cursor of
  /// [row] stands at, or null where the journal does not tell.
  Set<String>? _knownAtReadCursor(ConversationRow row, String ownerPubkey) {
    final sync = _syncState;
    final cursor = row.lastReadTimestamp;
    final tuple = _participantTupleKey(row.participantPubkeys);
    if (sync == null || cursor == null || tuple == null) return null;
    return sync.readCursors(ownerPubkey)[tuple] == cursor
        ? sync.readBoundaryMessageIds(ownerPubkey, tuple)
        : null;
  }

  /// Whether [row] is read at least up to [cursor].
  ///
  /// A synced dismissal can hold a boundary that puts a message of the
  /// cursor's own second back to unread, so its conversation is never skipped.
  bool _isReadThrough(ConversationRow? row, int cursor) {
    if (row == null || !row.isRead || (row.lastReadTimestamp ?? 0) < cursor) {
      return false;
    }
    final state = _accountStateRepository;
    final tuple = _participantTupleKey(row.participantPubkeys);
    return state == null || tuple == null || !state.contains(tuple);
  }

  /// Applies a read cursor at [readAt] and returns whether its conversation is
  /// stored, keeping a message unread that arrived in the second it was read.
  Future<bool> _applyReadCursorPreservingBoundary(
    String id,
    int readAt, {
    required String? ownerPubkey,
  }) async {
    final owner = ownerPubkey;
    if (owner == null ||
        (_syncState == null && _accountStateRepository == null)) {
      return _conversationsDao.applyReadCursor(
        id,
        readAt,
        ownerPubkey: ownerPubkey,
      );
    }
    final row = await _conversationsDao.getConversation(
      id,
      ownerPubkey: owner,
    );
    // The row never goes back to an older cursor, so what was known at its own
    // decides whether anything is unread.
    final cursor = max(readAt, row?.lastReadTimestamp ?? 0);
    final tuple = row == null
        ? null
        : _participantTupleKey(row.participantPubkeys);
    final isNoticeThread = _isNoticeThread(row);
    if (tuple != null) {
      final retainedCursor = _syncState?.readCursors(owner)[tuple];
      // A chat with only the user's own messages retains IDs but no cursor.
      final retained = retainedCursor ?? 0;
      Set<String>? known;
      if (_syncState != null && retained == cursor) {
        known = _syncState.readBoundaryMessageIds(owner, tuple);
      }
      final state = _accountStateRepository;
      if (state != null && state.pubkey == owner) {
        final value = state.value(tuple);
        if (value is Map &&
            value['through'] == cursor &&
            value['known'] is List) {
          final ids = value['known'] as List;
          if (ids.every((id) => id is String)) {
            // The two phones may have read different messages up to here.
            known = {...?known, ...ids.cast<String>()};
          }
        }
      }
      if (known != null) {
        return _conversationsDao.applyReadBoundary(
          id,
          cursor,
          ownerPubkey: owner,
          knownMessageIds: known,
          ignoreOwnMessages: isNoticeThread,
        );
      }
      // Older journals cannot reconstruct IDs. Preserve an existing unread
      // exception at their equal cursor rather than undoing a restoration.
      if (retainedCursor == cursor &&
          row != null &&
          !row.isRead &&
          row.lastReadTimestamp == cursor &&
          row.lastMessageTimestamp == cursor) {
        return true;
      }
    }
    return _conversationsDao.applyReadCursor(
      id,
      cursor,
      ownerPubkey: ownerPubkey,
      ignoreOwnMessages: isNoticeThread,
    );
  }

  /// Applies a read-marker cursor that arrived before [conversationId] had a
  /// row (#4977) as soon as an ingested message creates or updates it.
  ///
  /// Waiting for [_restoreReadStateAfterDrain] is not enough: the drain only
  /// starts when Messages or a conversation opens, so a conversation the user
  /// already read would sit unread in the badge until then (#10275). The
  /// entry stays queued for the drain's flush; re-applying it is a no-op.
  Future<void> _applyQueuedReadCursor(
    String conversationId, {
    required String ownerPubkey,
  }) async {
    // Projection uses this transaction; the generic journal write queue must
    // never be awaited while holding its database lock. Ingest seeds afterward.
    await _applyAccountDismissals(
      conversationId: conversationId,
      ownerPubkey: ownerPubkey,
      migrateLegacy: false,
    );
    final sync = _syncState;
    if (sync != null) {
      final row = await _conversationsDao.getConversation(
        conversationId,
        ownerPubkey: ownerPubkey,
      );
      final tuple = row == null
          ? null
          : _participantTupleKey(row.participantPubkeys);
      final retained = tuple == null
          ? null
          : sync.readCursors(ownerPubkey)[tuple];
      if (retained != null &&
          retained > (_pendingReadCursors[conversationId] ?? 0)) {
        _pendingReadCursors[conversationId] = retained;
      }
    }
    final cursor = _pendingReadCursors[conversationId];
    if (cursor == null) return;
    await _applyReadCursorPreservingBoundary(
      conversationId,
      cursor,
      ownerPubkey: ownerPubkey,
    );
  }

  bool _hasDTag(Event rumor, String value) {
    for (final tag in rumor.tags) {
      if (tag.length >= 2 && tag[0] == 'd') return tag[1] == value;
    }
    return false;
  }

  /// Logs a failure of push-ticket work by [message], its type and its stack
  /// trace, never its text: a database error quotes the values it bound, a
  /// ticket among them. A programming error is also reported at [site] as a
  /// stand-in naming only that site and its type.
  void _logTicketFailure(
    String message,
    Object error,
    StackTrace stackTrace, {
    required String site,
  }) {
    Log.warning(
      '$message: ${error.runtimeType}',
      category: LogCategory.system,
      stackTrace: stackTrace,
    );
    if (error is StateError || error is TypeError || error is RangeError) {
      _errorReporter?.call(
        StateError('DM push ticket work failed at $site: ${error.runtimeType}'),
        stackTrace,
        site: site,
      );
    }
  }

  /// Checks the grant already inside a committed ordinary rumor. Retrying a
  /// signed or queued identity never changes its tags. A soft opt-out stops
  /// new proofs. A hard refusal stops the tagged send itself.
  Future<_DmIssuedTicketGuard?> _issuedTicketGuard(
    Event rumor,
    String recipient,
  ) async {
    if (!dmNotifyAppliesToKind(rumor.kind)) return null;
    final tags = rumor.tags.where(
      (t) => t.isNotEmpty && t.first == DmPushTickets.tag,
    );
    if (tags.isEmpty) return null;
    const blocked = NIP17SendResult.blocked(
      'Message can no longer be sent',
      disposition: NIP17BlockedSendDisposition.retain,
    );
    final tickets = _pushTickets;
    if (tickets == null || tags.length != 1) {
      return (refusal: () => blocked, canNotify: () => false);
    }
    final owner = rumor.pubkey.toLowerCase();
    final peer = recipient.toLowerCase();
    final current = tickets.captureGrantValidity();
    final consent = tickets.captureAttachmentValidity(owner, peer);
    bool? active;
    var mayNotify = false;
    try {
      active = await tickets.ownsActiveGrant(owner, peer, tags.single);
      if (active && _alertsApply(rumor.kind, owner, peer)) {
        mayNotify = await tickets.mayIssueTo(owner, peer);
      }
    } on Object {
      // A failed ticket read cannot authorize a disclosure.
    }
    NIP17SendResult? refusal() {
      final permitted = tickets.permitsCommittedGrant(owner, peer);
      if (permitted == false) return blocked;
      if (!current() || permitted == null || active == null) {
        return const NIP17SendResult.failure(
          'DM ticket eligibility is pending',
          retryablePending: true,
        );
      }
      return active ? null : blocked;
    }

    return (refusal: refusal, canNotify: () => mayNotify && consent());
  }

  /// The push ticket [owner] gives [recipient], or `null` without a ticket
  /// store. A failure costs the ticket, never the message.
  Future<({String ticket, bool Function() valid})?> _pushTicketFor(
    String owner,
    String recipient,
    int generation,
  ) async {
    final tickets = _pushTickets;
    if (tickets == null) return null;
    try {
      final ticket = await tickets.ticketFor(owner, recipient);
      if (ticket == null || _sendSessionEnded(owner, generation)) return null;
      final valid = tickets.captureAttachmentValidity(owner, recipient);
      if (!await tickets.ownsActiveGrant(
            owner,
            recipient,
            tickets.ticketTag(ticket),
          ) ||
          !await tickets.mayIssueTo(owner, recipient)) {
        return null;
      }
      return (ticket: ticket, valid: valid);
    } on Object catch (e, stackTrace) {
      _logTicketFailure(
        'Could not issue a DM push ticket for '
        '${pubkeyForLogs(recipient)}; sending without one',
        e,
        stackTrace,
        site: DmRepositoryReportableSites.pushTicketIssueUnexpectedFailure,
      );
      return null;
    }
  }

  /// Whether a send of a rumor of [kind] from [owner] to [recipientPubkey] may
  /// ask for an alert: a message or file to someone else, while alerts are
  /// wired and on. The app's switch is also off for a protected minor.
  bool _alertsApply(int kind, String owner, String recipientPubkey) {
    final notify = _notify;
    return notify != null &&
        _pushTickets != null &&
        _notifyRequests != null &&
        dmNotifyAppliesToKind(kind) &&
        owner.isNotEmpty &&
        recipientPubkey.toLowerCase() != owner.toLowerCase() &&
        notify.status() == DmNotifyStatus.enabled;
  }

  /// The notify request to sign for the wrap to [recipient]: one only when
  /// [recipient] gave [owner] a ticket. A failed read costs the alert, never
  /// the message.
  Future<DmNotifySpec?> _recipientNotifySpec(
    String owner,
    String recipient,
  ) async {
    final notify = _notify;
    final tickets = _pushTickets;
    if (notify == null || tickets == null) return null;
    try {
      final ticket = await tickets.receivedForNotify(
        owner,
        recipient,
        notify.url,
      );
      if (ticket == null || notify.status() != DmNotifyStatus.enabled) {
        return null;
      }
      return DmNotifySpec(
        url: notify.url.toString(),
        recipientPubkey: recipient,
        ticket: ticket,
      );
    } on Object catch (e, stackTrace) {
      _logTicketFailure(
        'Could not read a DM push ticket; no alert for this message',
        e,
        stackTrace,
        site: DmRepositoryReportableSites.pushTicketReadUnexpectedFailure,
      );
      return null;
    }
  }

  /// The alert request kept with [row]'s unconfirmed wrap, or `null`.
  ///
  /// Sent as it is with that wrap, whatever ticket is stored now: the proof
  /// signed exactly these bytes.
  Future<DmNotifyRequest?> _storedNotifyRequest(
    String owner,
    OutgoingDm row,
  ) async {
    final dao = _notifyRequests;
    final notify = _notify;
    final wrap = _storedUnconfirmedWrap(row);
    if (dao == null || notify == null || wrap == null || !_notifyRowsMayExist) {
      return null;
    }
    final stored = await _guardNotifyStore(() => dao.find(owner, wrap.id));
    if (stored == null) return null;
    final request = DmNotifyRequest.stored(
      wrapId: stored.wrapId,
      body: stored.requestBody,
      proofJson: stored.proofJson,
    );
    return request != null &&
            request.belongsTo(wrap) &&
            request.authorizesUrl(notify.url)
        ? request
        : null;
  }

  /// Stores [request] once its wrap reached a relay: delivered by [result], or
  /// kept for a retry as its unconfirmed wrap when [keepUnconfirmed]. A wrap
  /// that went nowhere, or a send that threw or whose session ended ([result]
  /// `null`), needs no request. Either way the send's decision is made, so an
  /// ACK or a miss remembered for a request that is not stored is forgotten.
  Future<void> _keepNotifyRequest(
    String owner,
    String? outgoingId,
    DmNotifyRequest request,
    NIP17SendResult? result, {
    required int? ackWatchUntil,
    required bool keepUnconfirmed,
  }) async {
    final wrapId = request.wrapId;
    final reached = switch (result) {
      NIP17SendSuccess(:final messageEventId) => messageEventId == wrapId,
      NIP17SendFailure(:final unconfirmedRecipientWrap) =>
        keepUnconfirmed && unconfirmedRecipientWrap?.id == wrapId,
      null => false,
    };
    final dao = _notifyRequests;
    try {
      if (!reached || dao == null) {
        if (!_undecided(wrapId, afterThis: true)) {
          _ackedNotifyWraps.remove(wrapId);
        }
        return;
      }
      _notifyRowsMayExist = true;
      await _guardNotifyStore(
        () => dao.keep(
          ownerPubkey: owner,
          wrapId: wrapId,
          outgoingId: outgoingId,
          requestBody: request.body,
          proofJson: request.proofJson,
          expiresAt: request.expiresAt,
          acked: _ackedNotifyWraps.remove(wrapId),
          ackWatchUntil: ackWatchUntil,
        ),
      );
    } finally {
      _decrement(_undecidedNotifyStores, wrapId);
    }
  }

  /// Whether a send other than the calling one (with [afterThis]) still has
  /// [wrapId]'s request undecided.
  bool _undecided(String wrapId, {bool afterThis = false}) =>
      (_undecidedNotifyStores[wrapId] ?? 0) > (afterThis ? 1 : 0);

  static void _increment(Map<String, int> counts, String key) =>
      counts[key] = (counts[key] ?? 0) + 1;

  static void _decrement(Map<String, int> counts, String key) {
    final left = (counts[key] ?? 0) - 1;
    if (left > 0) {
      counts[key] = left;
    } else {
      counts.remove(key);
    }
  }

  /// Marks the alert request of [wrapId] delivered. Runs inside the
  /// transaction that finalizes that wrap's delivery and never throws, so a
  /// failure costs the alert, never the message.
  Future<void> _markNotifyDelivered(String owner, String? wrapId) async {
    final dao = _notifyRequests;
    if (dao == null || wrapId == null || !_notifyRowsMayExist) return;
    await _guardNotifyStore(() => dao.markDelivered(owner, wrapId));
  }

  /// Forgets the undelivered alert request of queued DM [outgoingId]. Queue
  /// row ids are unique across accounts, so no owner is needed.
  Future<void> _discardKeptNotify(String outgoingId) async {
    final dao = _notifyRequests;
    if (dao == null || !_notifyRowsMayExist) return;
    await _guardNotifyStore(() => dao.discardKept(outgoingId));
  }

  /// Forgets the alert request of [wrapId].
  Future<void> _discardNotify(String owner, String? wrapId) async {
    final dao = _notifyRequests;
    if (dao == null || wrapId == null || !_notifyRowsMayExist) return;
    await _guardNotifyStore(() => dao.remove(owner, wrapId));
  }

  /// Runs [operation] on the alert store, logging a failure by type only:
  /// the store holds tickets and proofs, and a database error can quote
  /// what it bound.
  Future<T?> _guardNotifyStore<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on Object catch (e, stackTrace) {
      _logNotifyFailure(e, stackTrace);
      return null;
    }
  }

  /// Starts tracking [wrapId]'s request, built by a send that has not yet
  /// decided whether to store it, and watches [divineAck], whether the Divine
  /// relay accepted that wrap. Returns the stored deadline of that watch:
  /// unix seconds by which it has ended, with a second's slack.
  int _armNotify(String owner, String wrapId, Future<bool> divineAck) {
    _increment(_undecidedNotifyStores, wrapId);
    _increment(_liveAckWatches, wrapId);
    _runNotifyDetached(_watchDivineAck(owner, wrapId, divineAck));
    final now = _alertNow().millisecondsSinceEpoch ~/ 1000;
    return now + dmNotifyAckWindow.inSeconds + 1;
  }

  /// Records what [divineAck] says of [wrapId] and settles its request. The
  /// watch counts as live until the answer is recorded, so a settle running
  /// meanwhile never takes the request for one the relay did not confirm.
  Future<void> _watchDivineAck(
    String owner,
    String wrapId,
    Future<bool> divineAck,
  ) async {
    try {
      final accepted = await divineAck;
      final dao = _notifyRequests;
      if (dao == null) return;
      if (accepted) {
        // Remembered before the write, for a send still deciding whether to
        // store the request, and only for it: that send consumes it, and
        // forgets it when it keeps nothing.
        if (_undecided(wrapId)) _ackedNotifyWraps.add(wrapId);
        final recorded =
            await _guardNotifyStore(() => dao.markAcked(owner, wrapId)) ??
            false;
        if (recorded) _ackedNotifyWraps.remove(wrapId);
      }
    } finally {
      _decrement(_liveAckWatches, wrapId);
    }
    await _settleNotify(owner, wrapId);
  }

  /// Settles the alert request of [wrapId] detached from the send that
  /// delivered it.
  void _settleNotifyDetached(String owner, String? wrapId) {
    if (wrapId == null || _notifyRequests == null || !_notifyRowsMayExist) {
      return;
    }
    _runNotifyDetached(_settleNotify(owner, wrapId));
  }

  /// Sends the alert request of [wrapId] once its wrap is delivered and the
  /// Divine relay accepted it, and discards it once it is delivered and the
  /// relay's watch ended without that ACK. Anything else waits.
  Future<void> _settleNotify(String owner, String wrapId) async {
    final dao = _notifyRequests;
    if (dao == null || !_notifySessionLive(owner)) return;
    final generation = _resetGeneration;
    final row = await dao.find(owner, wrapId);
    if (_sendSessionEnded(owner, generation)) return;
    if (row == null || !row.delivered) return;
    if (row.divineAcked) {
      _alertAckDeadlines.remove(wrapId)?.timer.cancel();
      return _sendNotify(owner, wrapId);
    }
    if (_liveAckWatches.containsKey(wrapId)) return;
    // Another instance may still record its ACK. If it died, this session
    // must settle the request itself once the persisted watch expires.
    final deadline = row.ackWatchUntil;
    if (deadline != null) {
      final remaining = DateTime.fromMillisecondsSinceEpoch(
        deadline * Duration.millisecondsPerSecond,
      ).difference(_alertNow());
      if (remaining > Duration.zero) {
        if (_alertAckDeadlines[wrapId]?.deadline != deadline) {
          _alertAckDeadlines.remove(wrapId)?.timer.cancel();
          final timer = Timer(remaining, () {
            if (_sendSessionEnded(owner, generation)) return;
            _alertAckDeadlines.remove(wrapId);
            _runNotifyDetached(_settleNotify(owner, wrapId));
          });
          _alertAckDeadlines[wrapId] = (deadline: deadline, timer: timer);
        }
        return;
      }
    }
    _alertAckDeadlines.remove(wrapId)?.timer.cancel();
    // Conditional, so an ACK recorded since the read above keeps it.
    final now = _alertNow().millisecondsSinceEpoch ~/ 1000;
    if (!await dao.discardUnacked(owner, wrapId, nowSeconds: now)) {
      if (_sendSessionEnded(owner, generation)) return;
      return _settleNotify(owner, wrapId);
    }
    if (_sendSessionEnded(owner, generation)) return;
    Log.info(
      'DM alert not requested: the Divine relay did not confirm the message',
      category: LogCategory.system,
    );
  }

  /// Posts the stored alert request of [wrapId], exactly as it was built, and
  /// schedules the next attempt while the relay asks to be tried again.
  ///
  /// Ends, deleting the request, on the relay's answer, when the alert is
  /// switched off (or the account became a protected minor), on expiry, or
  /// after [_alertRetryDelays] runs out. A wrap being posted, or waiting for
  /// its scheduled retry, is left to that: another trigger, such as a
  /// reconnect's resume, neither spends an attempt early nor stacks a second
  /// retry. Logs carry no wrap id, ticket, proof or body.
  Future<void> _sendNotify(String owner, String wrapId) async {
    final dao = _notifyRequests;
    final notify = _notify;
    final generation = _resetGeneration;
    bool isCurrent() =>
        _notifySessionLive(owner) && generation == _resetGeneration;
    final flight = (generation, wrapId);
    if (dao == null ||
        notify == null ||
        _alertRetryTimers.containsKey(wrapId) ||
        !isCurrent() ||
        !_notifyInFlight.add(flight)) {
      return;
    }
    try {
      final row = await dao.find(owner, wrapId);
      if (!isCurrent()) return;
      if (row == null || !row.delivered || !row.divineAcked) return;
      final now = _alertNow().millisecondsSinceEpoch ~/ 1000;
      final status = notify.status();
      if (status == DmNotifyStatus.disabled || now >= row.expiresAt) {
        await dao.remove(owner, wrapId);
        Log.info(
          'DM alert dropped unsent: alerts are off or it expired',
          category: LogCategory.system,
        );
        return;
      }
      // Not known yet: the request waits for the account's next start.
      if (status == DmNotifyStatus.unknown) return;
      final request = DmNotifyRequest.stored(
        wrapId: wrapId,
        body: row.requestBody,
        proofJson: row.proofJson,
      );
      if (request == null) {
        await dao.remove(owner, wrapId);
        Log.warning(
          'DM alert dropped unsent: its stored request is unreadable',
          category: LogCategory.system,
        );
        return;
      }
      // The same account can open this database in another environment.
      // Keep the request for its signed endpoint without posting its ticket.
      if (!request.authorizesUrl(notify.url)) return;
      final attempts = _alertRetryDelays.length + 1;
      final attempt = await dao.reserveAttempt(
        owner,
        wrapId,
        maxAttempts: attempts,
        isCurrent: isCurrent,
      );
      if (!isCurrent()) return;
      if (attempt == null) {
        // The store deletes a request whose attempts are all reserved.
        if (row.attempts >= attempts) {
          Log.info(
            'DM alert dropped unsent: its $attempts attempts are used up',
            category: LogCategory.system,
          );
        }
        return;
      }
      switch (notify.status()) {
        case DmNotifyStatus.disabled:
          await dao.remove(owner, wrapId);
          Log.info(
            'DM alert dropped unsent: alerts went off before it was posted',
            category: LogCategory.system,
          );
          return;
        case DmNotifyStatus.unknown:
          return;
        case DmNotifyStatus.enabled:
          break;
      }
      final outcome = await notify.client.send(
        url: notify.url,
        body: request.body,
        authorization: request.authorization,
      );
      switch (outcome) {
        case DmNotifyOutcome.accepted:
        case DmNotifyOutcome.rejected:
          await dao.remove(owner, wrapId);
          Log.info(
            outcome == DmNotifyOutcome.accepted
                ? 'DM alert requested on attempt $attempt/$attempts'
                : 'DM alert request refused by the relay on attempt '
                      '$attempt/$attempts',
            category: LogCategory.system,
          );
          return;
        case DmNotifyOutcome.retryable:
          break;
      }
      if (attempt >= attempts) {
        await dao.remove(owner, wrapId);
        Log.info(
          'DM alert request not answered after $attempt/$attempts attempts; '
          'giving up, the message itself is delivered',
          category: LogCategory.system,
        );
        return;
      }
      if (!isCurrent()) return;
      _alertRetryTimers[wrapId] = Timer(_alertRetryDelays[attempt - 1], () {
        _alertRetryTimers.remove(wrapId);
        _runNotifyDetached(_sendNotify(owner, wrapId));
      });
    } finally {
      _notifyInFlight.remove(flight);
    }
  }

  /// Picks up the alert requests the last session of this account left:
  /// a delivered and acknowledged one is sent, and a delivered one whose ACK
  /// watch ended with the process is discarded, since its evidence can no
  /// longer arrive. Requests kept for a retry stay for it. Run each time the
  /// account starts listening, a reconnect included; a request this session
  /// is posting or will retry is left to that.
  @visibleForTesting
  Future<void> resumeRecipientAlerts() async {
    final dao = _notifyRequests;
    final owner = _userPubkey;
    if (dao == null || !_notifySessionLive(owner)) return;
    final generation = _resetGeneration;
    // Alerts are off for good: whatever an earlier session stored is dropped
    // unsent, here, once. From then on a send touches the alert store only
    // if it keeps a request, so with alerts off no send pays for it.
    if (_notify?.status() == DmNotifyStatus.disabled) {
      await dao.clearAllForUser(owner);
      if (!_sendSessionEnded(owner, generation)) _notifyRowsMayExist = false;
      return;
    }
    final rows = await dao.deliveredFor(owner);
    for (final row in rows) {
      if (_sendSessionEnded(owner, generation)) return;
      await _settleNotify(owner, row.wrapId);
    }
  }

  /// Whether [owner]'s session can still post alerts.
  bool _notifySessionLive(String owner) =>
      !_disposed && owner.isNotEmpty && _userPubkey == owner;

  /// Runs alert [work] detached from the send. A failure is logged with its
  /// stack trace and type, never its message, which could quote a ticket or
  /// proof; a programming error is also reported, as a bare type.
  void _runNotifyDetached(Future<void> work) {
    unawaited(work.catchError(_logNotifyFailure));
  }

  void _logNotifyFailure(Object error, StackTrace stackTrace) {
    Log.error(
      'DM alert work failed: ${error.runtimeType}',
      category: LogCategory.system,
      stackTrace: stackTrace,
    );
    if (error is StateError || error is TypeError || error is RangeError) {
      _errorReporter?.call(
        StateError('DM alert work failed: ${error.runtimeType}'),
        stackTrace,
        site: DmRepositoryReportableSites.recipientAlertUnexpectedFailure,
      );
    }
  }

  /// Cancels pending retries and ACK deadline checks. Stored requests are
  /// picked up on the next start.
  void _cancelRecipientAlertTimers() {
    for (final watch in _alertAckDeadlines.values) {
      watch.timer.cancel();
    }
    _alertAckDeadlines.clear();
    for (final retry in _alertRetryTimers.values) {
      retry.cancel();
    }
    _alertRetryTimers.clear();
  }

  /// [_cancelRecipientAlertTimers], and forgets this session's alert state.
  void _resetRecipientAlerts() {
    _cancelRecipientAlertTimers();
    _liveAckWatches.clear();
    _undecidedNotifyStores.clear();
    _ackedNotifyWraps.clear();
  }

  /// Stores the push ticket a decrypted 1:1 [rumor] carries, and returns
  /// `false` only when the store failed. Best-effort: a failure must never
  /// cost the message.
  Future<bool> _ingestPushTicket(String owner, Event rumor) async {
    final tickets = _pushTickets;
    if (tickets == null) return true;
    try {
      final outgoing = pubkeysEqual(rumor.pubkey, owner);
      await tickets.ingestRumor(
        owner,
        rumor,
        outgoing: outgoing,
        reconsiderEligibility: (peer) async {
          final removedAt = await _removedConversationsDao?.removedAtFor(
            conversationId: computeConversationId([owner, peer]),
            ownerPubkey: owner,
          );
          return (removedAt != null &&
                  (_hasDTag(rumor, DmPushTickets.handoffDTag) ||
                      rumor.createdAt <= removedAt)) ||
              await _wasRemovedWithConversation(rumor.id, owner);
        },
      );
      return true;
    } on Object catch (e, stackTrace) {
      _logTicketFailure(
        'Could not store the DM push ticket of rumor ${rumor.id}',
        e,
        stackTrace,
        site: DmRepositoryReportableSites.pushTicketIngestUnexpectedFailure,
      );
      return false;
    }
  }

  /// Hands [owner]'s DM push ticket over to the contacts
  /// [DmPushTickets.planHandoffs] names, each in a hidden gift-wrapped
  /// kind-30078 rumor with an empty content and the tags
  /// [DmPushTickets.ticketTag], and returns how many were queued.
  ///
  /// Each handoff is a durable row in the outgoing queue, with a recipient
  /// wrap and a self-wrap, no NIP-04 fallback and no idempotency key. It is
  /// delivered on the background delivery tail, one at a time, and retried by
  /// [recoverFullSend] like a message, but it never writes a message or a
  /// conversation and never asks for an alert. Before it goes out the contact
  /// must still qualify and the ticket must still be current; otherwise the
  /// row is dropped.
  ///
  /// Does nothing unless the switch is on, [owner] is the signed-in account,
  /// and the ticket store and the queue are wired. A call for the same account
  /// while its run is in progress makes that run go once more and returns its
  /// result; a call after an account switch starts its own.
  Future<int> handOffTickets(String owner) {
    final key = owner.toLowerCase();
    final generation = _resetGeneration;
    final running = _handoffRun;
    if (running != null &&
        running.owner == key &&
        running.generation == generation) {
      _handoffRunAgain = true;
      return running.run;
    }
    final run = () async {
      var queued = 0;
      do {
        _handoffRunAgain = false;
        queued += await _runTicketHandoffs(key, generation);
      } while (_handoffRunAgain && _resetGeneration == generation);
      return queued;
    }();
    _handoffRun = (owner: key, generation: generation, run: run);
    unawaited(
      run.whenComplete(() {
        if (identical(_handoffRun?.run, run)) _handoffRun = null;
      }),
    );
    return run;
  }

  /// Runs [handOffTickets] for [owner] now, and again whenever its 1:1
  /// conversations, its block or mute lists, [followChanges] or
  /// [gateChanges] change, and when a resend or the daily limit's window
  /// falls due, until the account changes or listening stops.
  ///
  /// [gateChanges] fires when something that can open a closed gate may have
  /// changed: the DM alert preference, the switch's flag loading or flipping,
  /// or the account's protected-minor status. A closed gate plans nothing and
  /// sets no timer, so only these reopen it. Calling this again replaces the
  /// earlier triggers.
  void startTicketHandoffs(
    String owner, {
    Stream<void> followChanges = const Stream<void>.empty(),
    Stream<void> gateChanges = const Stream<void>.empty(),
  }) {
    final key = owner.toLowerCase();
    if (_userPubkey.isEmpty || key != _userPubkey.toLowerCase()) return;
    _stopTicketHandoffs();
    void onError(Object error, StackTrace stackTrace) => _logTicketFailure(
      'DM push ticket handoff trigger failed',
      error,
      stackTrace,
      site: DmRepositoryReportableSites.pushTicketHandoffUnexpectedFailure,
    );
    // The conversation list is watched only while the switch is on: off,
    // every change to it would run a query that can lead to nothing. A gate
    // change is what turns the switch, so it starts and stops the watch.
    void watchConversationsWhileOn() {
      final on = _ticketHandoffsEnabled() ?? false;
      if (!on) {
        unawaited(_handoffConversationWatch?.cancel());
        _handoffConversationWatch = null;
        return;
      }
      _handoffConversationWatch ??= _conversationsDao
          .watchAllConversations(ownerPubkey: _userPubkey)
          .map(_handoffConversationSignature)
          .distinct()
          .listen((_) => unawaited(handOffTickets(key)), onError: onError);
    }

    _handoffTriggers = Rx.merge<void>([
      followChanges,
      gateChanges.doOnData((_) => watchConversationsWhileOn()),
      _pushTickets?.hiddenChanges ?? const Stream<void>.empty(),
    ]).listen((_) => unawaited(handOffTickets(key)), onError: onError);
    watchConversationsWhileOn();
    // The watch's first emission runs it while the switch is on; off, there
    // is nothing to hand over, and a gate change runs it.
  }

  /// Stops the triggers and forgets the session's handoff run and queued
  /// deliveries. Their own work bails on the generation bump that precedes
  /// this; none of their state may hold up or swallow the next session's.
  /// [forgetResumed] also forgets which pending rows were resumed: after an
  /// account switch. A stopped session of the same account may still have
  /// one in flight, which the retry sweep re-drives once it ends.
  void _resetTicketHandoffs({required bool forgetResumed}) {
    _stopTicketHandoffs();
    _handoffRun = null;
    _handoffRunAgain = false;
    _handoffPump = null;
    _handoffDeliveries.clear();
    if (forgetResumed) _resumedHandoffs.clear();
    final handoffsIdle = _handoffsIdle;
    _handoffsIdle = null;
    handoffsIdle?.complete();
  }

  void _stopTicketHandoffs() {
    unawaited(_handoffTriggers?.cancel());
    _handoffTriggers = null;
    unawaited(_handoffConversationWatch?.cancel());
    _handoffConversationWatch = null;
    _handoffTimer?.cancel();
    _handoffTimer = null;
    _handoffTimerDueAt = null;
  }

  /// What of a conversation list can change who gets a handoff.
  static String _handoffConversationSignature(List<ConversationRow> rows) => [
    for (final row in rows)
      if (!row.isGroup) '${row.id}:${row.currentUserHasSent}',
  ].join(',');

  /// Whether the conversation list is being watched for handoffs: only
  /// while their switch is on.
  @visibleForTesting
  bool get watchesConversationsForHandoffs => _handoffConversationWatch != null;

  /// Completes once no handoff run is in progress and no queued handoff is
  /// waiting for delivery.
  @visibleForTesting
  Future<void> get ticketHandoffsIdle async {
    while (true) {
      final run = _handoffRun?.run;
      if (run != null) {
        await run;
        continue;
      }
      final idle = _handoffsIdle;
      if (idle != null) {
        await idle.future;
        continue;
      }
      return;
    }
  }

  /// Whether the session a handoff step started in is over: the account
  /// changed, or listening stopped, both of which bump the generation. Not
  /// tied to [stopListening]'s flag, which an account switch also sets until
  /// the next account starts listening: its handoffs need not wait for that.
  bool _sendSessionEnded(String account, int generation) =>
      _userPubkey != account || _resetGeneration != generation;

  Future<int> _runTicketHandoffs(String owner, int generation) async {
    final tickets = _pushTickets;
    final dao = _outgoingDmsDao;
    final service = _messageService;
    if (tickets == null ||
        dao == null ||
        service == null ||
        _resetGeneration != generation ||
        !isInitialized ||
        _ticketHandoffsEnabled() != true ||
        owner != _userPubkey.toLowerCase()) {
      return 0;
    }
    final account = _userPubkey;
    bool ended() => _sendSessionEnded(account, generation);
    final deliveries = <String>[];
    try {
      final inFlight = <String>{};
      for (final row in await dao.getAllForOwner(account)) {
        if (!DmPushTickets.isHandoffQueueRow(row) ||
            !_isLiveDelivery(row) ||
            !_matchesDeliveryEnvironment(row)) {
          continue;
        }
        // A handoff that kept failing is dropped. Its ticket is sent again
        // on the resend schedule, counted from when it was first queued, so
        // an unreachable contact costs a bounded number of attempts.
        if (row.recipientWrapStatus == OutgoingWrapStatus.failed &&
            row.retryCount >= maxHandoffAttempts) {
          await dao.deleteById(row.id);
          Log.info(
            'Dropped a DM push ticket handoff after ${row.retryCount} failed '
            'attempts',
            category: LogCategory.system,
          );
          continue;
        }
        inFlight.add(row.recipientPubkey.toLowerCase());
        // A handoff a previous session left pending goes out again once.
        // Failed ones are the retry sweep's.
        if (row.recipientWrapStatus == OutgoingWrapStatus.pending &&
            _resumedHandoffs.add(row.id)) {
          deliveries.add(row.id);
        }
      }
      if (ended()) return 0;
      final plan = await tickets.planHandoffs(owner, inFlight: inFlight);
      if (ended()) return 0;
      _scheduleHandoffRerun(
        owner,
        plan.nextDueAt,
        complete: plan.complete,
      );
      var queued = 0;
      for (final target in plan.targets) {
        if (ended() || _ticketHandoffsEnabled() != true) break;
        final ticket = await _pushTicketFor(account, target.peer, generation);
        if (ticket == null ||
            !ticket.valid() ||
            ended() ||
            _ticketHandoffsEnabled() != true) {
          continue;
        }
        final rumor = service.buildRumor(
          recipientPubkey: target.peer,
          content: '',
          eventKind: EventKind.appSpecificData,
          additionalTags: [
            ['d', DmPushTickets.handoffDTag],
            tickets.ticketTag(ticket.ticket),
          ],
        );
        final row = OutgoingDm(
          id: rumor.id,
          conversationId: DmPushTickets.handoffQueueConversationId(
            target.peer,
          ),
          recipientPubkey: target.peer,
          content: '',
          createdAt: rumor.createdAt,
          rumorEventJson: jsonEncode(rumor.toJson()),
          messageKind: rumor.kind,
          recipientWrapStatus: OutgoingWrapStatus.pending,
          selfWrapStatus: OutgoingWrapStatus.pending,
          queuedAt: DateTime.now(),
          ownerPubkey: account,
          environment: _environment,
          skipNip04Fallback: true,
        );
        await _conversationsDao.runInTransaction(() async {
          await dao.enqueue(row);
          await tickets.recordHandoffQueued(owner, target.peer, ticket.ticket);
        });
        _resumedHandoffs.add(row.id);
        deliveries.add(row.id);
        queued++;
      }
      if (queued > 0 && !ended()) {
        await _replanHandoffRerun(account, generation);
      }
      if (queued > 0) {
        Log.info(
          'Queued $queued DM push ticket handoff(s)',
          category: LogCategory.system,
        );
      }
      return queued;
    } on Object catch (error, stackTrace) {
      // A database error can quote the rumor, which carries the ticket.
      _logTicketFailure(
        'DM push ticket handoff run failed',
        error,
        stackTrace,
        site: DmRepositoryReportableSites.pushTicketHandoffUnexpectedFailure,
      );
      return 0;
    } finally {
      // Each mint invalidates outstanding ticket reads on this database.
      // Start publishing after this run's writes finish, including any
      // rows committed before a later write failed.
      if (!ended()) {
        for (final id in deliveries) {
          _scheduleHandoffDelivery(id, generation);
        }
      }
    }
  }

  /// Queue writes establish the daily budget and resend anchors; delivery
  /// can move an anchor later. Plan the timer from that recorded state.
  Future<void> _replanHandoffRerun(String owner, int generation) async {
    final tickets = _pushTickets;
    if (tickets == null || _sendSessionEnded(owner, generation)) return;
    final plan = await tickets.planHandoffs(owner);
    if (_sendSessionEnded(owner, generation)) return;
    _scheduleHandoffRerun(owner, plan.nextDueAt, complete: plan.complete);
  }

  /// Runs [handOffTickets] again at [dueAt], a Unix second on the ticket
  /// store's clock, but no sooner than [_minHandoffRerunDelay] from now,
  /// while triggers are running.
  ///
  /// A plan that is not [complete] left part of the answer unknown, so it
  /// cannot say a rerun planned earlier is no longer needed: that one is
  /// kept, unless this one falls due sooner.
  void _scheduleHandoffRerun(
    String owner,
    int? dueAt, {
    required bool complete,
  }) {
    final tickets = _pushTickets;
    final planned = _handoffTimerDueAt;
    if (!complete &&
        _handoffTimer != null &&
        planned != null &&
        (dueAt == null || planned <= dueAt)) {
      return;
    }
    _handoffTimer?.cancel();
    _handoffTimer = null;
    _handoffTimerDueAt = null;
    if (dueAt == null || tickets == null || _handoffTriggers == null) return;
    final delay = Duration(
      seconds: max(
        _minHandoffRerunDelay.inSeconds,
        dueAt - tickets.nowSeconds(),
      ),
    );
    _handoffTimerDueAt = dueAt;
    _handoffTimer = Timer(delay, () {
      _handoffTimer = null;
      _handoffTimerDueAt = null;
      unawaited(handOffTickets(owner));
    });
  }

  void _scheduleHandoffDelivery(String rowId, int generation) {
    final queued = _handoffDeliveries.any(
      (entry) => entry.rowId == rowId && entry.generation == generation,
    );
    if (queued) return;
    _handoffDeliveries.add((rowId: rowId, generation: generation));
    _handoffsIdle ??= Completer<void>();
    _pumpHandoffs();
  }

  /// Puts the next queued handoff on the background delivery tail, after
  /// whatever is already there, and the one after it once that settles.
  /// Entries an earlier session queued are dropped.
  void _pumpHandoffs() {
    if (_handoffPump != null) return;
    final generation = _resetGeneration;
    _handoffDeliveries.removeWhere((entry) => entry.generation != generation);
    if (_handoffDeliveries.isEmpty) {
      final idle = _handoffsIdle;
      _handoffsIdle = null;
      idle?.complete();
      return;
    }
    final next = _handoffDeliveries.removeAt(0);
    final token = Object();
    _handoffPump = token;
    final previous = _backgroundDeliveryTail;
    final delivery = () async {
      try {
        await previous;
        final dao = _outgoingDmsDao;
        if (dao == null || _resetGeneration != next.generation) return;
        await _joinOrStartRecovery(
          'full:${next.rowId}',
          () => _deliverQueuedHandoff(dao: dao, rowId: next.rowId),
        );
      } on Object catch (error, stackTrace) {
        // Caught here, so the tail stays usable and the next delivery runs;
        // the row stays queued.
        _logTicketFailure(
          'DM push ticket handoff delivery failed',
          error,
          stackTrace,
          site: DmRepositoryReportableSites.backgroundDeliveryUnexpectedThrow,
        );
      }
    }();
    _backgroundDeliveryTail = delivery;
    unawaited(
      delivery.whenComplete(() {
        if (!identical(_handoffPump, token)) return;
        _handoffPump = null;
        _pumpHandoffs();
      }),
    );
  }

  Future<NIP17SendResult> _deliverQueuedHandoff({
    required OutgoingDmsDao dao,
    required String rowId,
  }) async {
    try {
      final row = await dao.getById(rowId);
      if (row == null ||
          row.ownerPubkey != _userPubkey ||
          !_isLiveDelivery(row) ||
          !_matchesDeliveryEnvironment(row) ||
          !DmPushTickets.isHandoffQueueRow(row)) {
        return const NIP17SendResult.failure('ticket handoff not queued');
      }
      return await _deliverHandoffRow(dao: dao, row: row);
    } on Object catch (error, stackTrace) {
      _logTicketFailure(
        'DM push ticket handoff delivery failed',
        error,
        stackTrace,
        site: DmRepositoryReportableSites.pushTicketHandoffUnexpectedFailure,
      );
      return NIP17SendResult.failure(
        'ticket handoff failed: ${error.runtimeType}',
      );
    }
  }

  bool _matchesDeliveryEnvironment(OutgoingDm row) =>
      _environment == null ||
      row.environment == null ||
      row.environment == _environment;

  /// Delivers the queued handoff [row]: drops it when it is no longer due,
  /// publishes its recipient wrap and self-wrap otherwise, and records the
  /// delivery. Writes no message and no conversation.
  Future<NIP17SendResult> _deliverHandoffRow({
    required OutgoingDmsDao dao,
    required OutgoingDm row,
  }) async {
    final account = row.ownerPubkey;
    final generation = _resetGeneration;
    bool ended() => _sendSessionEnded(account, generation);
    try {
      final tickets = _pushTickets;
      Event? rumor;
      Object? readError;
      try {
        rumor = Event.fromJson(
          jsonDecode(row.rumorEventJson) as Map<String, dynamic>,
        );
      } on Object catch (error) {
        readError = error;
      }
      final ticket = rumor == null ? null : DmPushTickets.ticketIn(rumor);
      final peer = row.recipientPubkey;
      if (tickets == null || rumor == null || ticket == null) {
        await dao.deleteById(row.id);
        // The rumor quotes the ticket, so a read error is named by type only.
        Log.warning(
          'Dropped an unreadable DM push ticket handoff'
          '${readError == null ? '' : ': ${readError.runtimeType}'}',
          category: LogCategory.system,
        );
        return const NIP17SendResult.failure('ticket handoff unreadable');
      }
      Future<bool?> stillDue() async {
        final enabled = _ticketHandoffsEnabled();
        if (enabled != true) return enabled;
        return tickets.handoffStillDue(account, peer, ticket);
      }

      final due = await stillDue();
      if (ended()) return _queuedForDelivery(row.id);
      // Not known yet: the switch's flag, the block list or the follow list
      // has not loaded. Keep the row for a later attempt.
      if (due == null) return _queuedForDelivery(row.id);
      if (!due) {
        await dao.deleteById(row.id);
        Log.info(
          'Dropped a DM push ticket handoff that is no longer due',
          category: LogCategory.system,
        );
        return const NIP17SendResult.failure('ticket handoff no longer due');
      }
      if (row.recipientWrapStatus == OutgoingWrapStatus.sent) {
        // Delivered; only the account's own copy is missing.
        return await recoverSelfWrap(rumorId: row.id);
      }
      final (inbox, selfWrapRelays) = await (
        resolveDmInboxRelaysDetailed(peer),
        _selfWrapTargetRelays(),
      ).wait;
      if (ended()) return _queuedForDelivery(row.id);
      if (inbox.state == DmInboxResolution.unreadable) {
        // The pool may not be where they read: try again later rather than
        // count a pool OK as delivery.
        await _markHandoffFailed(dao, row.id, charge: true);
        _notifyRetryableWork();
        return const NIP17SendResult.failure(
          "ticket handoff waits for the contact's DM inbox",
          retryablePending: true,
        );
      }
      bool Function()? handoffValid;
      final result = await _sendRumorWithTimeout(
        handoffRefusal: () {
          final valid = handoffValid;
          return valid != null && (!valid() || _ticketHandoffsEnabled() != true)
              ? _queuedForDelivery(row.id)
              : null;
        },
        generation: generation,
        rumor: rumor,
        recipientPubkey: peer,
        targetRelays: inbox.relays,
        selfWrapTargetRelays: selfWrapRelays,
        awaitRecipientOk: true,
        publishRefusal: () async {
          final valid = tickets.captureHandoffValidity(account, peer);
          final consent = tickets.captureAttachmentValidity(account, peer);
          final due = await stillDue();
          final enabled = _ticketHandoffsEnabled();
          if (ended() || due == null || enabled == null) {
            return _queuedForDelivery(row.id);
          }
          if (!due || !enabled) {
            return const NIP17SendResult.blocked(
              'ticket handoff no longer due',
            );
          }
          handoffValid = () => valid() && consent();
          return null;
        },
      );
      if (ended()) return _queuedForDelivery(row.id);
      if (result is NIP17SendSuccess) {
        await _conversationsDao.runInTransaction(() async {
          if (await dao.getById(row.id) == null) return;
          await tickets.recordHandoffDelivered(account, peer, ticket);
          if (result.selfWrapPublished) {
            await dao.deleteById(row.id);
          } else {
            await dao.markRecipientWrapStatus(
              id: row.id,
              status: OutgoingWrapStatus.sent,
              eventId: result.messageEventId,
            );
            await dao.markSelfWrapStatus(
              id: row.id,
              status: OutgoingWrapStatus.failed,
              lastError: _handoffFailedError,
            );
            // A relay that took this copy without answering may hold it: the
            // retry sends that same event again (#11524).
            if (result.unconfirmedSelfWrap != null) {
              await _rememberOwnCopy(dao: dao, rowId: row.id, result: result);
            }
          }
        });
        if (!ended() && _handoffDeliveries.isEmpty) {
          await _replanHandoffRerun(account, generation);
        }
        if (!result.selfWrapPublished) _notifyRetryableWork();
        Log.info(
          'Delivered a DM push ticket handoff',
          category: LogCategory.system,
        );
        return result;
      }
      if (result.blocked) {
        await dao.deleteById(row.id);
        Log.info(
          'Dropped a DM push ticket handoff the send policy refuses',
          category: LogCategory.system,
        );
        return result;
      }
      if (result.queuedRumorId == row.id) return result;
      await _markHandoffFailed(dao, row.id, charge: !result.reachedNoRelay);
      _notifyRetryableWork();
      Log.info(
        'A DM push ticket handoff was not delivered; it stays queued',
        category: LogCategory.system,
      );
      return result;
    } on Object catch (error, stackTrace) {
      // A database error can quote the rumor and its ticket.
      _logTicketFailure(
        'DM push ticket handoff delivery failed',
        error,
        stackTrace,
        site: DmRepositoryReportableSites.pushTicketHandoffUnexpectedFailure,
      );
      return NIP17SendResult.failure(
        'ticket handoff failed: ${error.runtimeType}',
      );
    }
  }

  Future<void> _markHandoffFailed(
    OutgoingDmsDao dao,
    String rowId, {
    required bool charge,
  }) async {
    await dao.markRecipientWrapStatus(
      id: rowId,
      status: OutgoingWrapStatus.failed,
      lastError: _handoffFailedError,
    );
    await dao.markSelfWrapStatus(
      id: rowId,
      status: OutgoingWrapStatus.failed,
      lastError: _handoffFailedError,
    );
    if (charge) await dao.incrementRetry(rowId);
  }

  bool _hasReadMarkerDTag(Event rumor) => _hasDTag(rumor, _readMarkerDTag);

  /// After the history drain completes, restore read state (#4977):
  /// (1) the last-sent floor — for each conversation the user replied in,
  /// advance the cursor to their own most-recent sent message. An
  /// [_isNoticeThread] is compared with its own cursor instead, which may have
  /// moved before the notices it covers were back; and
  /// (2) flush [_pendingReadCursors] — markers whose conversations had not yet
  /// been ingested when the marker was first processed.
  Future<void> _restoreReadStateAfterDrain(
    String pubkey,
    int generation,
  ) async {
    try {
      final floors = await _conversationsDao.lastSentTimestampsByConversation(
        pubkey,
        ownerPubkey: pubkey,
      );
      bool isCurrent() => !_ingestSessionEnded(pubkey, generation);
      if (floors.isNotEmpty) {
        final rows = await _conversationsDao.getConversationsByIds(
          floors.keys,
          ownerPubkey: pubkey,
        );
        if (!isCurrent()) return;
        await _applyReadCursors(
          {
            for (final entry in floors.entries)
              if (_isNoticeThread(rows[entry.key]))
                entry.key: ?rows[entry.key]?.lastReadTimestamp
              else
                entry.key: entry.value,
          },
          ownerPubkey: pubkey,
          isCurrent: isCurrent,
        );
      }
      if (_pendingReadCursors.isNotEmpty && isCurrent()) {
        final pending = Map<String, int>.from(_pendingReadCursors);
        _pendingReadCursors.clear();
        await _applyReadCursors(
          pending,
          ownerPubkey: pubkey,
          isCurrent: isCurrent,
        );
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'DM read-state restore after drain failed: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Whether a peer's rumor may open a room this install does not hold yet
  /// (#7338), as the injected switch answers now.
  bool get receivesPeerRooms => _receivesPeerRooms();

  /// Whether [conversation] is one the injected policy refuses to remove.
  ///
  /// Exposed so a caller can withdraw a destructive affordance before offering
  /// it, rather than letting the user meet a refusal. The enforcement itself is
  /// in [removeConversation] / [removeConversations]; this is the cheap,
  /// synchronous question the UI asks.
  ///
  /// Self is excluded, so a signed-in moderation account can still clear its
  /// own threads. Only a one-to-one is protected: a room's members are whoever
  /// its author named, so a protected account in a room does not make the room
  /// that account's thread (#10151). Two distinct members is a one-to-one even
  /// while no account is signed in.
  bool isRemovalProtected(DmConversation conversation) =>
      isRemovalProtectedParticipants(conversation.participantPubkeys);

  /// The same policy for a resolved route's full participant set.
  bool isRemovalProtectedParticipants(Iterable<String> participantPubkeys) {
    final members = participantPubkeys.toSet();
    if (members.length != 2) return false;
    final me = _userPubkey;
    return members.any((pubkey) => pubkey != me && _removalPolicy(pubkey));
  }

  /// What a removal request resolves to before any row is touched.
  ///
  /// Three-valued because [_RemovalDisposition.absent] and
  /// [_RemovalDisposition.removable] both report success to the caller but must
  /// write different things: only a conversation that is actually on disk earns
  /// a suppression tombstone. See [_resolveRemoval].
  ///
  /// Resolving once and reusing the answer is also what keeps the guard's read
  /// and the delete on the same account by construction rather than by comment.
  Future<_RemovalDisposition> _resolveRemoval(
    String conversationId, {
    required String ownerPubkey,
  }) async {
    await _awaitInitialConversationMaintenance();
    final row = await _conversationsDao.getConversation(
      conversationId,
      ownerPubkey: ownerPubkey,
    );
    if (row == null) return _RemovalDisposition.absent;
    return isRemovalProtected(_conversationFromRow(row))
        ? _RemovalDisposition.protected
        : _RemovalDisposition.removable;
  }

  /// Remove a conversation, its messages, its queued sends, and its queued
  /// reactions atomically.
  ///
  /// Records an owner-scoped tombstone first so relay replay cannot restore
  /// history at or before the removal time. The marker is kept for the
  /// account's lifetime: a newer message recreates a one-to-one while earlier
  /// history stays suppressed. Removing a group leaves it: other members'
  /// messages stay out until the user writes in it again, and what they sent
  /// in between stays out after that (#10150).
  ///
  /// The tombstone is written **only for a conversation that is on disk**. It
  /// is a record of what this device removed, not of what it was asked to
  /// remove, and it is permanent — so writing one for an id with no local row
  /// suppresses a conversation the user never had (#7850).
  ///
  /// The `dm_message_reactions` delete is not housekeeping. Those rows are
  /// the durable outgoing queue for unpublished reactions and pending kind-5
  /// removals, and the retry sweep selects them by owner alone. Left behind,
  /// the sweep publishes a gift wrap into a conversation the user removed
  /// (#7857) — the reaction counterpart of the `outgoing_dms` delete above.
  ///
  /// The ids of the removed messages and reactions are recorded in the same
  /// transaction, before the delete, so a later kind 5 naming one can be
  /// settled and a replay of it is not stored again (#8179).
  ///
  /// So is the revocation check a 1:1 peer's push tickets owe, made once the
  /// transaction commits: one that fails, or never runs because the app
  /// stopped, waits for [DmPushTickets.recheckDeferredRevocations].
  ///
  /// Returns [ConversationRemovalOutcome.refused] without deleting anything
  /// when the injected [DmConversationRemovalPolicy] protects the peer — the
  /// single chokepoint every removal path inherits, so a new caller cannot
  /// forget it (#8391).
  ///
  /// A conversation that is **absent** fails OPEN and reports
  /// [ConversationRemovalOutcome.removed]: a stale id must never become an
  /// undeletable row.
  ///
  /// Throws:
  ///
  /// * `InvalidDataException` if a database constraint is violated.
  Future<ConversationRemovalOutcome> removeConversation(
    String conversationId,
  ) async {
    final owner = _ownerPubkey;
    if (owner == null) {
      throw StateError('Cannot remove a conversation without a known owner.');
    }
    final disposition = await _resolveRemoval(
      conversationId,
      ownerPubkey: owner,
    );
    switch (disposition) {
      case _RemovalDisposition.protected:
        return ConversationRemovalOutcome.refused;
      case _RemovalDisposition.absent:
        // Fails open, as before — a stale id must never become an undeletable
        // row. What changed is that it no longer leaves a tombstone behind
        // (#7850). Nothing local was removed, so there is no local history to
        // suppress; a marker here would instead drop every future relay replay
        // of a conversation this device never had, permanently and silently.
        // A moderation enforcement notice is the case that matters: its
        // created_at is always in the past, so it would never arrive again.
        return ConversationRemovalOutcome.removed;
      case _RemovalDisposition.removable:
        break;
    }
    final ticketPeers = await _oneToOnePeers([conversationId], owner);
    await _runRemovalTransaction(ticketPeers, () async {
      // Snapshot the owner for the whole transaction: an account switch
      // mid-flight must not mix one account's reads with another's writes.
      final removedAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      await _removedConversationsDao?.record(
        conversationId: conversationId,
        ownerPubkey: owner,
        removedAt: removedAt,
      );
      await _removedMessageIdsDao?.captureForConversations(
        conversationIds: [conversationId],
        ownerPubkey: owner,
        removedAt: removedAt,
      );
      await _directMessagesDao.deleteConversationMessages(
        conversationId,
        ownerPubkey: owner,
      );
      await _conversationsDao.deleteConversation(
        conversationId,
        ownerPubkey: owner,
      );
      await _outgoingDmsDao?.deleteForConversation(
        conversationId: conversationId,
        ownerPubkey: owner,
      );
      await _reactionsRepository?.deleteForConversations([
        conversationId,
      ], ownerPubkey: owner);
      await _owePushTicketChecks(owner, ticketPeers, since: removedAt);
    });
    await _revokeTicketsOfRemoved(owner, ticketPeers);
    return ConversationRemovalOutcome.removed;
  }

  /// Remove multiple conversations, their messages, their queued sends, and
  /// their queued reactions atomically. See [removeConversation] for why the
  /// reaction rows go with them, and for the ids and ticket checks it records.
  ///
  /// No-op when [conversationIds] is empty.
  ///
  /// **Filters rather than refusing the batch.** Protected conversations are
  /// skipped and counted in `refused`; the rest are removed. Refusing the whole
  /// batch would break the shipped "sweep the spam, keep the notice" behaviour
  /// (#6971), so the caller gets counts and decides what to say (#8391). The
  /// transaction still covers every row it does remove.
  ///
  /// Throws:
  ///
  /// * `InvalidDataException` if a database constraint is violated.
  Future<({int removed, int refused})> removeConversations(
    List<String> conversationIds,
  ) async {
    if (conversationIds.isEmpty) return (removed: 0, refused: 0);
    final owner = _ownerPubkey;
    if (owner == null) {
      throw StateError('Cannot remove conversations without a known owner.');
    }

    final removable = <String>[];
    var refused = 0;
    for (final conversationId in conversationIds) {
      switch (await _resolveRemoval(conversationId, ownerPubkey: owner)) {
        case _RemovalDisposition.protected:
          refused++;
        case _RemovalDisposition.absent:
          // Dropped from the batch rather than tombstoned, for the reason on
          // [removeConversation]. This is the reachable form of that bug: ids
          // are collected when the list renders and acted on later, so a row
          // that goes away in between arrives here absent. It stays out of
          // `removed` too, which already counted DAO deletes rather than
          // requests.
          break;
        case _RemovalDisposition.removable:
          removable.add(conversationId);
      }
    }
    if (removable.isEmpty) return (removed: 0, refused: refused);
    final ticketPeers = await _oneToOnePeers(removable, owner);
    var removed = 0;
    await _runRemovalTransaction(ticketPeers, () async {
      // Snapshot the owner for the whole transaction: an account switch
      // mid-flight must not mix one account's reads with another's writes.
      final removedAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      await _removedConversationsDao?.recordAll(
        conversationIds: removable,
        ownerPubkey: owner,
        removedAt: removedAt,
      );
      await _removedMessageIdsDao?.captureForConversations(
        conversationIds: removable,
        ownerPubkey: owner,
        removedAt: removedAt,
      );
      await _directMessagesDao.deleteMultipleConversationMessages(
        removable,
        ownerPubkey: owner,
      );
      removed = await _conversationsDao.deleteMultiple(
        removable,
        ownerPubkey: owner,
      );
      await _outgoingDmsDao?.deleteForConversations(
        conversationIds: removable,
        ownerPubkey: owner,
      );
      await _reactionsRepository?.deleteForConversations(
        removable,
        ownerPubkey: owner,
      );
      await _owePushTicketChecks(owner, ticketPeers, since: removedAt);
    });
    await _revokeTicketsOfRemoved(owner, ticketPeers);
    return (removed: removed, refused: refused);
  }

  Future<void> _runRemovalTransaction(
    List<String> ticketPeers,
    Future<void> Function() remove,
  ) {
    final tickets = _pushTickets;
    Future<void> transaction() => _conversationsDao.runInTransaction(remove);
    return tickets == null || ticketPeers.isEmpty
        ? transaction()
        : tickets.withTicketMutation(transaction);
  }

  /// The other participant of each 1:1 conversation among [conversationIds],
  /// read before removal deletes the rows. Empty without a ticket store.
  Future<List<String>> _oneToOnePeers(
    List<String> conversationIds,
    String owner,
  ) async {
    if (_pushTickets == null) return const [];
    final peers = <String>[];
    for (final conversationId in conversationIds) {
      final row = await _conversationsDao.getConversation(
        conversationId,
        ownerPubkey: owner,
      );
      if (row == null) continue;
      final others = {
        for (final pubkey in _conversationFromRow(row).participantPubkeys)
          if (!pubkeysEqual(pubkey, owner)) pubkey.toLowerCase(),
      };
      if (others.length == 1) peers.add(others.single);
    }
    return peers;
  }

  /// Records, in the removal's transaction, that the push tickets of [peers]
  /// owe a revocation check since [since], so the check survives a failure
  /// or a stop before [_revokeTicketsOfRemoved] makes it. A failed journal
  /// write rolls back the removal.
  Future<void> _owePushTicketChecks(
    String owner,
    List<String> peers, {
    required int since,
  }) async {
    final tickets = _pushTickets;
    if (tickets == null) return;
    for (final peer in peers) {
      try {
        await tickets.recordPendingRevocation(owner, peer, since: since);
      } on Object catch (e, stackTrace) {
        _logTicketFailure(
          'Could not record the DM push ticket check owed by '
          '${pubkeyForLogs(peer)} after removing their conversation',
          e,
          stackTrace,
          site:
              DmRepositoryReportableSites.pushTicketRevocationUnexpectedFailure,
        );
        throw Exception('Could not record the DM push ticket revocation check');
      }
    }
  }

  /// Revokes the push tickets of the peers whose conversations were just
  /// removed, unless they still qualify, for instance because the account
  /// follows them, and clears the check the removal recorded. Best-effort: a
  /// failure never undoes the removal, and leaves that check for
  /// [DmPushTickets.recheckDeferredRevocations].
  Future<void> _revokeTicketsOfRemoved(
    String owner,
    List<String> peers,
  ) async {
    final tickets = _pushTickets;
    if (tickets == null) return;
    for (final peer in peers) {
      try {
        await tickets.revokeUnlessQualified(owner, peer);
      } on Object catch (e, stackTrace) {
        _logTicketFailure(
          'Could not revoke the DM push ticket of ${pubkeyForLogs(peer)} '
          'after removing their conversation',
          e,
          stackTrace,
          site:
              DmRepositoryReportableSites.pushTicketRevocationUnexpectedFailure,
        );
      }
    }
  }

  /// Count the total number of messages in a conversation.
  ///
  /// Returns `0` when no owner is known. Ownerless reads fail closed because
  /// the DAO's legacy null-owner contract otherwise widens them to every row.
  Future<int> countMessagesInConversation(String conversationId) async {
    final owner = _ownerPubkey;
    if (owner == null) return 0;
    return _directMessagesDao.countMessages(conversationId, ownerPubkey: owner);
  }

  // -------------------------------------------------------------------------
  // Query - Messages
  // -------------------------------------------------------------------------

  /// Watch messages in a conversation (reactive stream).
  ///
  /// Emits a single empty list when no owner is known. Ownerless reads fail
  /// closed because the DAO's legacy null-owner contract otherwise widens them
  /// to every row.
  /// It emits rather than staying silent so a consumer combining this with
  /// another stream still ticks; `ConversationBloc` holds its own loading
  /// state over that window rather than rendering an empty thread.
  Stream<List<DmMessage>> watchMessages(String conversationId) {
    final owner = _ownerPubkey;
    if (owner == null) {
      return Stream<List<DmMessage>>.value(const []);
    }
    return _directMessagesDao
        .watchMessagesForConversation(conversationId, ownerPubkey: owner)
        .map((rows) => rows.map(_messageFromRow).toList());
  }

  /// Owner-scoped application history, independent of opened conversations.
  Stream<List<DmMessage>> watchSoundRequestMessages() {
    final owner = _ownerPubkey;
    if (owner == null) return Stream.value(const []);
    return _directMessagesDao
        .watchApplicationMessages(ownerPubkey: owner, marker: 'divine')
        .map((rows) => rows.map(_messageFromRow).toList());
  }

  /// Owner-scoped one-to-one history of collaborative recording rooms, in
  /// both directions, oldest first. Fold it with [foldCollabRooms].
  Stream<List<DmMessage>> watchCollabRoomMessages() {
    final owner = _ownerPubkey;
    if (owner == null) return Stream.value(const []);
    return _directMessagesDao
        .watchApplicationMessages(ownerPubkey: owner, marker: collabRoomTagName)
        .map((rows) => rows.map(_messageFromRow).toList());
  }

  /// Watch the durable `outgoing_dms` queue rows for [conversationId],
  /// scoped to the active owner. Empty stream when no row is queued or
  /// when no [OutgoingDmsDao] is wired (legacy test fixtures).
  ///
  /// Pair with [watchMessages] in the conversation bloc to render in-flight,
  /// partial-delivery, and recipient-failed bubbles alongside the
  /// persisted timeline. [sendMessage] enqueues a row before any signer
  /// round-trip, so the first tick of this stream lands within
  /// microseconds of dispatch — replacing the in-memory
  /// `pendingOptimistic` slice introduced for #4193.
  Stream<List<OutgoingDm>> watchOutgoing(String conversationId) {
    final dao = _outgoingDmsDao;
    final owner = _ownerPubkey;
    // Signed-out / not-yet-ready states leave the queue invisible to
    // the bloc — there is no owner to scope the rows to. The next
    // auth flip recreates the bloc (BlocProvider keyed on repo
    // identity) and the subscription starts fresh.
    if (dao == null || owner == null) {
      return Stream<List<OutgoingDm>>.value(const []);
    }
    return dao.watchForConversation(
      conversationId: conversationId,
      ownerPubkey: owner,
    );
  }

  /// One-shot read of the durable `outgoing_dms` queue rows for
  /// [conversationId], scoped to the active owner — the non-reactive companion
  /// to [watchOutgoing]. Returns `[]` when no row is queued or when no
  /// [OutgoingDmsDao] / owner is wired.
  ///
  /// The conversation bloc calls this right after a send resolves so a failed
  /// (or partial) bubble repaints immediately, without depending on a
  /// `watchOutgoing` tick that the bloc's stream subscription can miss when the
  /// row transitions while the send event handler is still in flight.
  Future<List<OutgoingDm>> getOutgoing(String conversationId) async {
    final dao = _outgoingDmsDao;
    final owner = _ownerPubkey;
    if (dao == null || owner == null) return const [];
    return dao.getForConversation(
      conversationId: conversationId,
      ownerPubkey: owner,
    );
  }

  /// Get messages in a conversation.
  ///
  /// Returns `[]` when no owner is known. Ownerless reads fail closed because
  /// the DAO's legacy null-owner contract otherwise widens them to every row.
  Future<List<DmMessage>> getMessages(
    String conversationId, {
    int? limit,
  }) async {
    final owner = _ownerPubkey;
    if (owner == null) return const [];
    final rows = await _directMessagesDao.getMessagesForConversation(
      conversationId,
      limit: limit,
      ownerPubkey: owner,
    );
    return rows.map(_messageFromRow).toList();
  }

  /// Starts post-auth maintenance for the current owner unless it has
  /// already run for them, and returns the future the owner-scoped reads
  /// gate on.
  ///
  /// Keyed on the OWNER, not on credentials. Every step is local database
  /// work scoped by `ownerPubkey` and none of it needs a signer, while the
  /// reads it repairs are deliberately served for a signer-less identity
  /// (see [isInitialized]). Scheduling it only from [setCredentials] left
  /// those reads ungated between `identityKnown` and `nostrReady` — and
  /// permanently un-repaired for an identity whose signer never became
  /// ready, so replied-to conversations stayed under Message requests
  /// (#8703, the state #2834's backfill exists to correct).
  ///
  /// Returns a completed future when no owner is known; the callers below
  /// already return early in that case, so nothing is gated on nothing.
  Future<void> _ensurePostAuthMaintenance() {
    final owner = _ownerPubkey;
    if (owner == null || _disposed) return Future<void>.value();
    final existing = _postAuthMaintenance;
    if (existing != null && _maintenanceOwner == owner) return existing;
    // Sequential inside, so each step operates on the previous one's result.
    final started = _runPostAuthMaintenance();
    _maintenanceOwner = owner;
    _postAuthMaintenance = started;
    unawaited(started);
    return started;
  }

  Future<void> _awaitInitialConversationMaintenance() async {
    await _ensurePostAuthMaintenance();
  }

  Stream<List<DmConversation>> _watchConversationRows(
    String owner,
    Stream<List<ConversationRow>> Function() watchRows,
  ) {
    final maintenance = _ensurePostAuthMaintenance();
    final queue = _outgoingDmsDao;
    return Stream.fromFuture(maintenance)
        .asyncExpand(
          (_) => queue == null
              ? watchRows().map(
                  (rows) => (rows: rows, unsent: const <String, OutgoingDm>{}),
                )
              : Rx.combineLatest2(
                  watchRows(),
                  queue
                      .watchAllForOwner(owner)
                      .map(_newestUnsentSends)
                      .onErrorReturnWith(_noUnsentSendsWhenUnreadable)
                      .distinct(_sameUnsentSends),
                  (rows, unsent) => (rows: rows, unsent: unsent),
                ),
        )
        .asyncMap(
          (snapshot) => _withUnsentSends(snapshot.rows, snapshot.unsent, owner),
        );
  }

  /// Shows each conversation's newest unsent message as its last message
  /// from the moment it is queued, rather than once a relay accepts it.
  ///
  /// The thread shows a queued send at once, from [watchOutgoing], but the
  /// stored preview is written only when the send is persisted, after the
  /// recipient's relays answer. Every inbox row trailed its thread by that
  /// round trip, about a second.
  ///
  /// Derived from the queue rather than stored, so nothing has to be undone:
  /// a send the sender cancels or the send policy discards leaves the queue,
  /// and its preview goes with it. A send that failed, was refused by the
  /// policy with its row kept, or was stopped as a record is not shown either
  /// (see [_newestUnsentSends]): the tile has no delivery state, so it would
  /// read as delivered.
  ///
  /// The row reads as it will once the send is persisted: the user has sent
  /// in it, so it is no longer a message request, and a dismissal is lifted.
  /// Read state stays as stored, so a send that fails does not hide an unread
  /// message from the badge.
  Future<List<DmConversation>> _withUnsentSends(
    List<ConversationRow> rows,
    Map<String, OutgoingDm> unsent,
    String owner,
  ) async {
    final conversations = await _withPreviewMetadata(rows, owner);
    if (unsent.isEmpty) return conversations;
    final raised = <String>{};
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final send = unsent[row.id];
      if (send == null) continue;
      // Sent in, so no longer a request, whichever message the row shows.
      conversations[i] = conversations[i].copyWith(
        currentUserHasSent: true,
        isDismissed: false,
      );
      final shownSince = row.lastMessageTimestamp;
      if (shownSince != null && send.createdAt < shownSince) continue;
      final tags = _rumorTagsOf(send);
      // The queued message's own name, or none: the stored preview's name
      // belongs to the message this one replaces.
      final sentSubject = dmSubjectOfTags(tags);
      conversations[i] = conversations[i].copyWith(
        lastMessageContent: send.content,
        lastMessageIsVideoShare:
            send.replyToId == null && DmSharedVideoCitation.parse(tags) != null,
        lastMessageSubject: sentSubject,
        clearLastMessageSubject: sentSubject == null,
        lastMessageTimestamp: max(
          send.createdAt,
          row.lastMessageTimestamp ?? send.createdAt,
        ),
        lastMessageSenderPubkey: owner,
      );
      raised.add(row.id);
    }
    return _raisedToTheirPlace(conversations, raised);
  }

  /// The newest text message still on its way to its recipient, per
  /// conversation.
  ///
  /// Only `pending` is shown: a send in flight, or one no relay has answered
  /// yet. `failed` reads "Failed to send" in the thread, whether or not the
  /// retry sweep tries it again, and a send that ran out of retries stays
  /// `failed` until a manual Resend: shown here, it would read as delivered.
  /// `sent` is already the stored preview.
  /// `blocked` is a send the policy refused, kept only as the sender's copy,
  /// and `cancelled` a delivery the sender stopped. Only text messages are
  /// queued.
  static Map<String, OutgoingDm> _newestUnsentSends(List<OutgoingDm> queued) {
    final newest = <String, OutgoingDm>{};
    for (final send in queued) {
      if (!DmPushTickets.isPendingTextSend(send)) continue;
      final current = newest[send.conversationId];
      // Rows arrive in queue order, and `queued_at` keeps whole seconds, so of
      // two sends in the same second the later row wins.
      if (current == null || send.createdAt >= current.createdAt) {
        newest[send.conversationId] = send;
      }
    }
    return newest;
  }

  /// Whether [a] and [b] show the same send in every conversation. Retry
  /// bookkeeping (attempt time, retry count) rewrites a pending row without
  /// changing what the inbox shows, so it does not re-read the conversations.
  static bool _sameUnsentSends(
    Map<String, OutgoingDm> a,
    Map<String, OutgoingDm> b,
  ) =>
      a.length == b.length &&
      a.entries.every((entry) => b[entry.key]?.id == entry.value.id);

  /// No queued sends to show, for a queue that cannot be read.
  ///
  /// The conversation streams then show the stored previews, as before queued
  /// sends were shown. Otherwise one unreadable row, such as a status a newer
  /// build wrote, fails every conversation stream and empties the Messages
  /// list, where it used to fail only its own thread.
  static Map<String, OutgoingDm> _noUnsentSendsWhenUnreadable(
    Object error,
    StackTrace stackTrace,
  ) {
    Log.error(
      'Inbox shows stored previews only: the outgoing queue could not be read',
      category: LogCategory.system,
      error: error,
      stackTrace: stackTrace,
    );
    return const {};
  }

  /// The tags of [send]'s rumor, or none when the stored rumor is unreadable.
  static List<List<String>> _rumorTagsOf(OutgoingDm send) {
    final Object? rumor;
    try {
      rumor = jsonDecode(send.rumorEventJson);
    } on FormatException {
      return const [];
    }
    final tags = rumor is Map<String, dynamic> ? rumor['tags'] : null;
    if (tags is! List) return const [];
    return [
      for (final tag in tags)
        if (tag is List) tag.whereType<String>().toList(),
    ];
  }

  /// Moves each conversation in [raised] up to where its new last message
  /// sorts, leaving the order of the rest as the store returned it: newest
  /// last message first.
  static List<DmConversation> _raisedToTheirPlace(
    List<DmConversation> conversations,
    Set<String> raised,
  ) {
    if (raised.isEmpty) return conversations;
    final ordered = [
      for (final conversation in conversations)
        if (!raised.contains(conversation.id)) conversation,
    ];
    // In reverse, so raised rows that tie keep their order among themselves.
    for (final conversation in conversations.reversed) {
      if (!raised.contains(conversation.id)) continue;
      final at = conversation.lastMessageTimestamp!;
      final index = ordered.indexWhere(
        (other) => (other.lastMessageTimestamp ?? -1) <= at,
      );
      ordered.insert(index == -1 ? ordered.length : index, conversation);
    }
    return ordered;
  }

  bool _hasVideoCitation(String? tagsJson) =>
      tagsJson != null &&
      DmSharedVideoCitation.parse(_parseTagsJson(tagsJson)) != null;

  /// Each row as a conversation with the preview message's subject and
  /// whether that message shares a video.
  Future<List<DmConversation>> _withPreviewMetadata(
    List<ConversationRow> rows,
    String owner,
  ) async {
    final withPreview = rows.where(
      (r) =>
          r.lastMessageTimestamp != null &&
          r.lastMessageContent != null &&
          r.lastMessageSenderPubkey != null,
    );
    if (withPreview.isEmpty) return rows.map(_conversationFromRow).toList();
    final metadata = await _conversationsDao.latestPreviewMetadata(
      withPreview.map((r) => r.id),
      ownerPubkey: owner,
    );
    return rows.map((row) {
      final snapshot = metadata[row.id];
      final preview =
          snapshot != null &&
              snapshot.messageId == row.lastMessageId &&
              snapshot.timestamp == row.lastMessageTimestamp &&
              snapshot.content == row.lastMessageContent &&
              snapshot.sender == row.lastMessageSenderPubkey
          ? snapshot
          : null;
      return _conversationFromRow(
        row,
        lastMessageIsVideoShare: _hasVideoCitation(preview?.citationTagsJson),
        lastMessageSubject: normalizedDmSubject(preview?.subject),
      );
    }).toList();
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  /// Runs post-auth cleanup and migration tasks sequentially so each step
  /// operates on the final state of the previous one.
  Future<void> _runPostAuthMaintenance() async {
    await _backfillCurrentUserHasSent();
    await _backfillConversationPreviews();
    await _purgeReactionsStrandedByRemoval();
    await _recoverGroupConversations();
    // After recovery, so the recipients it records come from the conversations
    // recovery has just restored. The retry sweep is not ordered after it.
    await _backfillQueuedReactionRecipients();
  }

  /// Rebuilds group conversations a startup dedup pass destroyed (#8407).
  ///
  /// Until #8401 a per-launch pass bucketed conversations by their
  /// alphabetically-first peer and merged any bucket with more than one entry,
  /// reading nothing about `isGroup`. A group `[me, A, B]` and a 1:1 `[me, A]`
  /// share the key `A`, so the group's messages were re-parented onto the 1:1
  /// and the group row was deleted. That destroyed the participant list, and
  /// it keeps destroying the room's future: nothing recreates a group row, so
  /// replies reach only the surviving peer and every other member's next
  /// message forks into its own 1:1.
  ///
  /// The membership survived on the messages. `reassignConversation` wrote a
  /// single column, so each re-parented row still carries the rumor's `p`
  /// tags, and NIP-17 defines the room as `pubkey` + `p` tags.
  ///
  /// Additive by construction: this only ever inserts a conversation row and
  /// moves messages, never deletes a row. A destructive per-launch pass is
  /// what caused the damage.
  Future<void> _recoverGroupConversations() async {
    final owner = _ownerPubkey;
    if (owner == null) return;
    final syncState = _syncState;
    // The pass is naturally idempotent — once the rows are moved, the 1:1 no
    // longer holds foreign-participant messages — so the marker is a cost
    // guard, not a correctness one. `_watchConversationRows` gates the
    // conversation-list stream on this maintenance future, and a full scan on
    // every launch would delay inbox render. With no sync state (most
    // fixtures) just run: idempotency makes that safe.
    if (syncState != null &&
        syncState.groupRecoveryVersion(owner) >=
            DmSyncState.currentGroupRecoveryVersion) {
      return;
    }
    try {
      final conversations = await _conversationsDao.getAllConversations(
        ownerPubkey: owner,
      );
      final restoredRoomIds = <String>{};
      final failedConversationIds = <String>{};
      var recoveryFailed = false;
      for (final conversation in conversations) {
        final restored = await _tryRecoverGroupsFrom(conversation, owner);
        if (restored == null) {
          recoveryFailed = true;
          failedConversationIds.add(conversation.id);
        } else {
          restoredRoomIds.addAll(restored);
        }
      }
      // A message received after the destructive pass could fork into another
      // 1:1 with only one sender, so that bucket cannot attest itself. Once an
      // exact room has been restored above, its existence supplies the missing
      // evidence. Sweep the remaining 1:1s again and reunite those forks.
      if (restoredRoomIds.isNotEmpty) {
        for (final conversation in conversations) {
          if (failedConversationIds.contains(conversation.id)) continue;
          final restored = await _tryRecoverGroupsFrom(
            conversation,
            owner,
            alreadyRestoredRoomIds: restoredRoomIds,
          );
          if (restored == null) recoveryFailed = true;
        }
      }
      if (!recoveryFailed) {
        await syncState?.setGroupRecoveryVersion(
          owner,
          DmSyncState.currentGroupRecoveryVersion,
        );
      }
      if (restoredRoomIds.isNotEmpty) {
        Log.info(
          'Restored ${restoredRoomIds.length} group conversation(s) erased by '
          'the startup dedup pass',
          category: LogCategory.system,
        );
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to recover group conversations: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<Set<String>?> _tryRecoverGroupsFrom(
    ConversationRow conversation,
    String owner, {
    Set<String> alreadyRestoredRoomIds = const <String>{},
  }) async {
    try {
      return await _recoverGroupsFrom(
        conversation,
        owner,
        alreadyRestoredRoomIds: alreadyRestoredRoomIds,
      );
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to recover groups from one conversation: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Restores every attested room hiding inside [conversation].
  ///
  /// [alreadyRestoredRoomIds] permits a second sweep to reunite single-sender
  /// forks with a room that the first sweep positively attested.
  Future<Set<String>> _recoverGroupsFrom(
    ConversationRow conversation,
    String owner, {
    Set<String> alreadyRestoredRoomIds = const <String>{},
  }) async {
    if (conversation.isGroup) return const <String>{};
    final Object? decoded;
    try {
      decoded = jsonDecode(conversation.participantPubkeys);
    } on FormatException {
      return const <String>{};
    }
    if (decoded is! List || decoded.any((value) => value is! String)) {
      return const <String>{};
    }
    final declared = decoded.cast<String>().toSet();
    if (declared.length != 2) return const <String>{};

    // Raw read: the rendering read filters `is_deleted`, and a room whose
    // surviving rows are soft-deleted would look like an ordinary 1:1.
    final rows = await _directMessagesDao
        .getAllMessagesForConversationIncludingDeleted(
          conversation.id,
          ownerPubkey: owner,
        );
    if (rows.isEmpty) return const <String>{};

    final facts = <RecoveryMessageFacts>[];
    for (final row in rows) {
      // Read the raw column, not `DmMessage.tags`: `_parseTagsJson` maps null,
      // empty and malformed alike to `const []`, and a legacy row can be null
      // because `tags_json` arrived through ADD COLUMN, which does not
      // backfill.
      final participants = reconstructParticipants(
        row.tagsJson,
        row.senderPubkey,
      );
      if (participants.isEmpty) continue;
      facts.add(
        RecoveryMessageFacts(
          id: row.id,
          senderPubkey: row.senderPubkey,
          participants: participants,
          replyToId: row.replyToId,
          subject: row.subject,
          createdAt: row.createdAt,
        ),
      );
    }
    if (facts.isEmpty) return const <String>{};

    final roomsByMessageId = {for (final f in facts) f.id: f.participants};
    final declaredKey = canonicalParticipantKey(declared);
    final restoredRoomIds = <String>{};

    for (final entry in bucketByRoom(facts).entries) {
      if (entry.key == declaredKey) continue;
      final bucket = entry.value;
      final room = bucket.first.participants;
      // Only a strictly wider room is damage; anything else is a shape this
      // pass does not understand and must not touch.
      if (!declared.every(room.contains) || room.length <= declared.length) {
        continue;
      }
      final restoredId = computeConversationId(room.toList());
      if (!isAttestedGroup(
        bucket,
        roomsByMessageId,
        requireMultipleSenders: !alreadyRestoredRoomIds.contains(restoredId),
      )) {
        continue;
      }
      if (await _restoreGroupConversation(
        conversation: conversation,
        room: room,
        bucket: bucket,
        owner: owner,
      )) {
        restoredRoomIds.add(restoredId);
      }
    }
    return restoredRoomIds;
  }

  /// Recreates one room and moves its messages. Returns whether it ran.
  Future<bool> _restoreGroupConversation({
    required ConversationRow conversation,
    required Set<String> room,
    required List<RecoveryMessageFacts> bucket,
    required String owner,
  }) async {
    final participants = room.toList()..sort();
    final restoredId = computeConversationId(participants);
    if (restoredId == conversation.id) return false;

    // Never resurrect a room the user deliberately removed (#7811).
    final removedAt = await _removedConversationsDao?.removedAtFor(
      conversationId: restoredId,
      ownerPubkey: owner,
    );
    if (removedAt != null) return false;

    final newest = bucket.reduce((a, b) => b.createdAt >= a.createdAt ? b : a);
    final oldest = bucket.reduce((a, b) => b.createdAt < a.createdAt ? b : a);
    final messageIds = [for (final m in bucket) m.id];

    await _conversationsDao.runInTransaction(() async {
      await _conversationsDao.upsertConversation(
        id: restoredId,
        participantPubkeys: jsonEncode(participants),
        isGroup: true,
        // The surviving 1:1 predates or postdates this room independently.
        // The oldest recovered room message is the closest surviving creation
        // boundary for the deleted group row.
        createdAt: oldest.createdAt,
        lastMessageTimestamp: newest.createdAt,
        lastMessageSenderPubkey: newest.senderPubkey,
        // NIP-17: the newest subject in the room is the room's subject.
        subject: newestSubject(bucket),
        // Inherited, not derived. `currentUserHasSent: false` plus an
        // unfollowed peer routes a conversation into Message Requests, so
        // deriving these from the moved messages would let a repair hide
        // content the user could already see in the damaged thread.
        isRead: conversation.isRead,
        currentUserHasSent: conversation.currentUserHasSent,
        ownerPubkey: owner,
        // Group rooms are NIP-17. The surviving 1:1 may instead be NIP-04.
        dmProtocol: 'nip17',
      );
      await _directMessagesDao.reassignMessages(
        messageIds: messageIds,
        toConversationId: restoredId,
        ownerPubkey: owner,
      );
      // Reactions record the conversation their target belongs to and render
      // off that pair, so they move with the messages or the chips vanish.
      await _reactionsRepository?.reassignForMovedMessages(
        targetMessageIds: messageIds,
        toConversationId: restoredId,
        ownerPubkey: owner,
      );
    });

    await _refreshConversationPreview(restoredId);
    await _refreshConversationPreview(conversation.id);
    return true;
  }

  /// Drops reaction rows left behind by a conversation removal on a build that
  /// predates the removal-time cleanup (#7857).
  ///
  /// Those rows are an outgoing queue, not a render cache, so the retry sweep
  /// keeps re-driving them and can publish a gift wrap into a conversation the
  /// user removed. The sweep's attempt budget is in memory, so it resets on
  /// every cold start and they never age out.
  ///
  /// The read side is guarded independently — the retry queries exclude
  /// tombstoned rows — so a sweep that fires before this finishes still cannot
  /// publish one. This reclaims the rows.
  ///
  /// Idempotent — a no-op once the account has none left.
  Future<void> _purgeReactionsStrandedByRemoval() async {
    final owner = _ownerPubkey;
    if (owner == null) return;
    try {
      final purged = await _reactionsRepository?.purgeStrandedByRemoval(
        ownerPubkey: owner,
      );
      if (purged != null && purged > 0) {
        Log.info(
          'Purged $purged DM reaction rows stranded by a removed conversation',
          category: LogCategory.system,
        );
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to purge reactions stranded by removed conversations: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Records who each queued DM reaction and removal is for (#7880).
  ///
  /// The reasoning is on [DmReactionsRepository.backfillQueuedRecipients].
  Future<void> _backfillQueuedReactionRecipients() async {
    final owner = _ownerPubkey;
    if (owner == null) return;
    try {
      await _reactionsRepository?.backfillQueuedRecipients(ownerPubkey: owner);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to record the recipients of queued DM reactions: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Backfills `currentUserHasSent` for conversations where the column
  /// was added with DEFAULT 0 but the user has actually sent messages.
  ///
  /// Fixes #2834 — without this, all pre-existing conversations appear
  /// as message requests instead of in the Messages tab.
  ///
  /// Idempotent — safe to call on every init. Becomes a no-op once all
  /// conversations are correctly flagged.
  Future<void> _backfillCurrentUserHasSent() async {
    try {
      final updated = await _conversationsDao.backfillCurrentUserHasSent(
        _userPubkey,
      );
      if (updated > 0) {
        Log.info(
          'Backfilled currentUserHasSent for $updated conversations',
          category: LogCategory.system,
        );
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to backfill currentUserHasSent: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Backfills denormalized latest-message preview columns in conversations.
  ///
  /// Fixes stale previews created before the write-path timestamp guard landed,
  /// after which conversation rows become the source of truth again.
  Future<void> _backfillConversationPreviews() async {
    try {
      final updated = await _conversationsDao.backfillLatestMessagePreviews(
        ownerPubkey: _ownerPubkey,
      );
      if (updated > 0) {
        Log.info(
          'Backfilled latest message previews for $updated conversations',
          category: LogCategory.system,
        );
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to backfill latest message previews: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Compute a deterministic conversation ID from sorted participant pubkeys.
  static String computeConversationId(List<String> participants) {
    final sorted = List<String>.from(participants)..sort();
    final joined = sorted.join(':');
    return sha256.convert(utf8.encode(joined)).toString();
  }

  /// The current user's public key.
  ///
  /// Returns an empty string if no storage owner is known. This is independent
  /// of signer/client readiness; use [isInitialized] for publish capability.
  String get userPubkey => _userPubkey;

  /// Emits the user's pubkey each time credentials are attached (see
  /// [setCredentials]). Seed a listener with the current [userPubkey] via
  /// `userPubkeyStream.startWith(repo.userPubkey)` so it has a value before the
  /// first credential change. Drives re-classification of identity-scoped
  /// streams on cold-start auth. See #5374.
  Stream<String> get userPubkeyStream => _userPubkeyController.stream;

  /// Emits the time (unix seconds) of each typing signal accepted from
  /// [peerPubkey] while the 1:1 chat with them is open, using the rumor's
  /// `created_at` capped at the local clock like stored messages. Emits `null`
  /// when the typing window closes (eligibility drops or the app is hidden or
  /// paused) to clear an active indicator.
  ///
  /// Listen while the chat is on screen and cancel when it closes. The
  /// kind-21059 read is open only while the chat is accepted, the peer is
  /// neither hidden nor official, the account is not restricted and shares
  /// typing, and the app is not hidden/paused; a signal is never stored,
  /// ledgered or notified.
  ///
  /// The preference, restriction and official answers are sampled when the
  /// conversation, audience, activity or session emits, so re-listen when the
  /// preference, restriction, repository or account changes.
  ///
  /// A relay read that is refused or fails is logged and never reaches the
  /// listener. An error from the session, conversation, activity or audience
  /// stream does.
  Stream<int?> watchTypingSignals({required String peerPubkey}) =>
      _typingReceiver.watch(peerPubkey: peerPubkey);

  /// Watches whether the newest message [peerPubkey] sent in the 1:1 chat
  /// with the current user carries the typing marker.
  ///
  /// Kind-4 rows count so a NIP-04 copy stored without tags, which drops its
  /// NIP-17 twin, only turns a yes into a no. A row the peer later deleted
  /// still counts: what they last wrote decides. False with no owner, no such
  /// message, or tags that do not decode.
  Stream<bool> watchPeerSharesTyping(String peerPubkey) {
    final owner = _ownerPubkey;
    if (owner == null) return Stream.value(false);
    return _directMessagesDao
        .watchNewestMessageFromSender(
          conversationId: computeConversationId([owner, peerPubkey]),
          senderPubkey: peerPubkey,
          ownerPubkey: owner,
          kinds: const {
            EventKind.directMessage,
            EventKind.privateDirectMessage,
            EventKind.fileMessage,
          },
        )
        .map((row) {
          final tagsJson = row?.tagsJson;
          if (tagsJson == null) return false;
          try {
            return dmSignalsListTyping(jsonDecode(tagsJson));
          } on FormatException {
            return false;
          }
        })
        .distinct();
  }

  /// Sends one typing signal to [peerPubkey], the other person in an open
  /// 1:1 chat, when every gate allows it, and says what happened.
  ///
  /// At most one signal goes to a person per [dmTypingSendInterval], and only
  /// to their kind-10050 relays on the typing allowlist: never to the relay
  /// pool, never a copy for this account, and no queue row, ledger row,
  /// cached event or alert. A message to them stops a signal still in flight
  /// as it starts going out. Once the recipient publish settles with a relay
  /// acceptance, the next call may signal while this account's own copy is
  /// still publishing. That signal is dated after the message.
  ///
  /// A refusal that takes no slot (`notEligible` from the chat's own check,
  /// `peerDoesNotShare`, `noQualifyingRelay`) is repeated for
  /// [dmTypingSendInterval] without checking again, until the person's relay
  /// accepts a message to them. A `notEligible` from a missing session, a send
  /// to oneself, the app not being in the foreground or the account's own
  /// sharing or restriction is never repeated. The person's inbox lookup
  /// stays cached across message acceptance, so `noQualifyingRelay` can return
  /// until that lookup expires ([dmTypingInboxMemory]).
  ///
  /// [canContinue] lets the composer stop the signal when its chat closes.
  ///
  /// A refusing send policy or a failing signer is an outcome; an error
  /// reading the chat's eligibility or the person's stored messages
  /// propagates.
  Future<DmTypingSendOutcome> sendTypingSignal({
    required String peerPubkey,
    bool Function()? canContinue,
  }) => _typingSender.send(peerPubkey, canContinue: canContinue);

  late final DmTypingSender _typingSender = DmTypingSender(
    nostrClient: _nostrClient,
    isEnabled: _isTypingSendEnabled,
    policy: _typingPolicy,
    session: () {
      final owner = _ownerPubkey;
      final signer = _signer;
      if (_disposed || owner == null || signer == null) return null;
      return (owner: owner, generation: _resetGeneration, signer: signer);
    },
    isCurrent: (session) =>
        !_ingestSessionEnded(session.owner, session.generation),
    watchEligibility: (peer) =>
        _typingReceiver.watchEligibility(peerPubkey: peer),
    watchPeerSharesTyping: watchPeerSharesTyping,
    inboxRelays: _typingInbox,
    isPermitted: (peer) async {
      final service = _messageService;
      return service != null && await service.preSendRefusal(peer) == null;
    },
    isHidden: (peer, owner) => _dmHiddenState(peer, owner: owner) != false,
    now: _typingNow,
    monotonicClock: _typingMonotonicClock,
  );

  /// Looks for [peer]'s inbox only on the relays that may carry their typing
  /// signal. Querying the rest of the pool would reveal the peer and timing
  /// of a keystroke to unrelated relays.
  Future<DmTypingInbox> _typingInbox(String peer) async {
    final targets = {
      for (final url in _typingRelayAllowlist)
        if (normalizeRelayUrl(url) case final String normalized)
          if (_nostrClient.isRelayAllowed(normalized)) normalized,
    };
    if (targets.isEmpty) return (relays: null, unreadable: false);
    try {
      final read = await _nostrClient
          .queryEventsDetailed(
            [
              nostr_filter.Filter(
                authors: [peer],
                kinds: const [EventKind.dmRelaysList],
                limit: 1,
              ),
            ],
            useCache: false,
            tempRelays: targets.toList(),
            relayTypes: const [RelayType.temp],
            requireAllRelaysSettled: true,
          )
          .timeout(inboxResolutionBudget);
      final lists = [
        for (final event in read.events)
          if (event.kind == EventKind.dmRelaysList && event.pubkey == peer)
            event,
      ]..sort(_compareInboxLists);
      if (lists.isEmpty) {
        return (relays: null, unreadable: read.timedOut || read.noRelays);
      }
      return (
        relays: targets
            .intersection(
              _advertisedInboxRelays(
                lists.first,
              ).map(normalizeRelayUrl).whereType<String>().toSet(),
            )
            .toList(),
        unreadable: false,
      );
    } on Object catch (error) {
      Log.warning(
        'Failed to resolve a typing inbox (${error.runtimeType})',
        category: LogCategory.system,
      );
      return (relays: null, unreadable: true);
    }
  }

  late final DmTypingReceiver _typingReceiver = DmTypingReceiver(
    nostrClient: _nostrClient,
    policy: _typingPolicy,
    watchSession: () => userPubkeyStream.startWith(_userPubkey).map((_) {
      final signer = _signer;
      if (signer == null || _userPubkey.isEmpty) return null;
      return (owner: _userPubkey, signer: signer);
    }),
    watchHasSent: (owner, peer) => _conversationsDao
        .watchConversation(
          computeConversationId([owner, peer]),
          ownerPubkey: owner,
        )
        .map((row) => row?.currentUserHasSent ?? false),
    watchAudience: (owner) =>
        _watchWrapAudience?.call(owner) ?? Stream<DmWrapAudience?>.value(null),
    inboxRelays: _ownInboxRelays,
    verifyPart: () async => (await _ensureVerifyIsolate())?.verifyPart,
    watchActive: _watchTypingActive,
  );

  void _assertInitialized() {
    if (!isInitialized) {
      throw StateError(
        'DmRepository has not been initialized. '
        'Call initialize() before sending messages.',
      );
    }
  }

  /// Whether [rumor] is a note [ownerPubkey] addressed to themselves: it has a
  /// `p` tag, and [participants], its author and `p` tags, name nobody else.
  ///
  /// Compared case-insensitively, so a `p` tag spelling the owner in upper
  /// case is still a note to self rather than a second participant.
  static bool _isNoteToSelf(
    Event rumor,
    List<String> participants,
    String ownerPubkey,
  ) =>
      rumor.tags.any((tag) => tag.length >= 2 && tag[0] == 'p') &&
      participants.every((pubkey) => pubkeysEqual(pubkey, ownerPubkey));

  List<String> _extractParticipants(Event rumorEvent) {
    final pubkeys = <String>{rumorEvent.pubkey};
    for (final tag in rumorEvent.tags) {
      if (tag.length >= 2 && tag[0] == 'p') {
        pubkeys.add(tag[1]);
      }
    }
    return pubkeys.toList()..sort();
  }

  /// [participants] in lower case, de-duplicated and sorted.
  ///
  /// Hex is case-insensitive. Keyed on the spelling a client chose, the same
  /// people written in another letter case would open a second conversation.
  static List<String> _inLowerCase(List<String> participants) => {
    for (final pubkey in participants) pubkey.toLowerCase(),
  }.toList()..sort();

  /// Resolves the participant list for conversation routing.
  ///
  /// NIP-17 defines a room as the set of `pubkey` + `p` tags, so a rumor
  /// naming more than two participants resolves to that set: always for a
  /// rumor the user authored, whose self-addressed copy may be the only record
  /// of the room on this install (#8271), and for a peer's rumor unless one of
  /// these keeps it in the canonical 1:1 with the sender:
  ///
  /// * it names more than [maxRoomParticipants], sender included.
  /// * a p tag is not a pubkey. Nobody can be addressed by it, so a room
  ///   holding it could never be replied to.
  /// * its p tags omit the current user, so it is not a room we are in.
  /// * receiving rooms is switched off ([receivesPeerRooms]).
  ///
  /// A mention is filed under the conversation it answers instead: a reply
  /// ([replyToId]) to a stored message in a strictly smaller conversation that
  /// the rumor fully contains, the NIP-10 reply-mention shape that made
  /// clients widen 1:1s (#2740). Only someone in that conversation can add to
  /// it, so a mention from anyone else stays in the 1:1 with its sender. One
  /// stored before the message it answers is a room until that message
  /// arrives; see [_dissolveRoomOfMentions].
  ///
  /// A room this install already holds wins before any is asked. A client
  /// that widens a 1:1 with extra p tags and no reply looks exactly like a
  /// room and is filed as one (#7338). Waiting for a row to exist made a
  /// room's first message collapse into a 1:1 with its speaker, so where it
  /// landed depended on who spoke first.
  ///
  /// A room the user left and has not written in since (#10150) resolves to
  /// itself where its message would otherwise fall back to the one-to-one with
  /// its sender, above the cap or while receiving rooms is off, and the
  /// receive path keeps it out. A mention is still filed where it belongs.
  Future<List<String>> _resolveConversationParticipants(
    List<String> extractedParticipants,
    String senderPubkey, {
    String? replyToId,
  }) async {
    // Checked first: the 1:1 fallbacks below pair the user with the sender,
    // which for our own rumor is [self, self] and gets discarded.
    if (_userPubkey == senderPubkey) {
      return _inLowerCase(extractedParticipants);
    }

    final canonical1to1 = [_userPubkey, senderPubkey]..sort();

    // Standard 1:1 message — no ambiguity.
    if (extractedParticipants.length <= 2) return canonical1to1;

    final fullId = computeConversationId(extractedParticipants);
    final existingFull = await _conversationsDao.getConversation(
      fullId,
      ownerPubkey: _ownerPubkey,
    );
    if (existingFull != null) return extractedParticipants;

    final room = _inLowerCase(extractedParticipants);

    if (extractedParticipants.length > maxRoomParticipants) {
      return await _isLeftRoom(room) ? room : canonical1to1;
    }

    if (!extractedParticipants.every(NostrHexUtils.isValidPubkey)) {
      return canonical1to1;
    }

    final namesCurrentUser = room.any(
      (pubkey) => pubkeysEqual(pubkey, _userPubkey),
    );
    if (!namesCurrentUser) return canonical1to1;

    if (replyToId != null) {
      final answered = await _smallerConversationAnsweredBy(
        replyToId,
        room.toSet(),
      );
      if (answered != null) {
        return _homeOfMention(answered, senderPubkey).participants;
      }
    }
    return _receivesPeerRooms() || await _isLeftRoom(room)
        ? room
        : canonical1to1;
  }

  /// Whether the user left [room] and has not written in it since (#10150).
  Future<bool> _isLeftRoom(List<String> room) =>
      _isLeftConversation(computeConversationId(room));

  /// [_isLeftRoom] for the conversation with id [conversationId].
  Future<bool> _isLeftConversation(String conversationId) async {
    final owner = _ownerPubkey;
    if (owner == null) return false;
    final tombstone = await _removedConversationsDao?.tombstoneFor(
      conversationId: conversationId,
      ownerPubkey: owner,
    );
    return tombstone != null && tombstone.rejoinedAt == null;
  }

  /// Where a mention from [senderPubkey] of the conversation [answered]
  /// belongs: in it when they are one of its members, otherwise in the
  /// one-to-one with them.
  _Conversation _homeOfMention(_Conversation answered, String senderPubkey) {
    final senderIsMember = answered.participants.any(
      (pubkey) => pubkeysEqual(pubkey, senderPubkey),
    );
    if (senderIsMember) return answered;
    final oneToOne = [_userPubkey, senderPubkey]..sort();
    return (id: computeConversationId(oneToOne), participants: oneToOne);
  }

  /// The conversation holding the stored message [replyToId], when [room]
  /// strictly widens it, which makes a reply naming [room] a mention. Null
  /// when the reply is not one.
  Future<_Conversation?> _smallerConversationAnsweredBy(
    String replyToId,
    Set<String> room,
  ) async {
    final parent = await _directMessagesDao.getMessageById(
      replyToId,
      ownerPubkey: _ownerPubkey,
    );
    if (parent == null) return null;
    final parentConversation = await _conversationsDao.getConversation(
      parent.conversationId,
      ownerPubkey: _ownerPubkey,
    );
    if (parentConversation == null) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(parentConversation.participantPubkeys);
    } on FormatException {
      return null;
    }
    if (decoded is! List || decoded.any((value) => value is! String)) {
      return null;
    }
    final answered = decoded.cast<String>();
    if (!isMentionOfWiderRoom(answered.toSet(), room)) return null;
    return (id: parentConversation.id, participants: answered);
  }

  /// Makes [_roomsAwaitingReplyTarget] hold what [ownerPubkey] has stored.
  ///
  /// Await before storing a message: read afterwards, the replies waiting for
  /// that very message would no longer count as waiting.
  Future<void> _roomsAwaitingReady(String ownerPubkey) {
    if (_roomsAwaitingOwner != ownerPubkey) {
      _roomsAwaitingOwner = ownerPubkey;
      _roomsAwaitingReplyTarget.clear();
      _roomsAwaitingLoad = _loadRoomsAwaitingReplyTargets(ownerPubkey);
    }
    return _roomsAwaitingLoad;
  }

  Future<void> _loadRoomsAwaitingReplyTargets(String ownerPubkey) async {
    final Map<String, Set<String>> stored;
    try {
      stored = await _directMessagesDao.groupRepliesMissingTheirTarget(
        ownerPubkey: ownerPubkey,
      );
    } on Object catch (e, stackTrace) {
      // Only the replies stored on an earlier launch go unwatched; the ones
      // this launch stores are still noted as they arrive.
      Log.warning(
        'Could not read the replies waiting for their parent for '
        '${pubkeyForLogs(ownerPubkey)}: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return;
    }
    if (_roomsAwaitingOwner != ownerPubkey) return;
    for (final entry in stored.entries) {
      _roomsAwaitingReplyTarget
          .putIfAbsent(entry.key, () => <String>{})
          .addAll(entry.value);
    }
  }

  /// Moves every message of [roomId] under the conversation it answers and
  /// drops the room, when the room holds nothing but replies that mention it.
  ///
  /// A reply that tags someone extra is filed under the conversation it
  /// answers ([_resolveConversationParticipants]). Stored before that
  /// conversation's message, it looked like the first message of a room and
  /// opened one. Read oldest first, with each message placed where it would
  /// have gone had it arrived in order, a room is only taken apart when none
  /// of its messages would have opened it. The user's own message, one queued
  /// for the room, or anything that is not such a reply all mean someone used
  /// it as a room, and it stays exactly as it is (#8401 is what folding a real
  /// room into a smaller conversation costs).
  ///
  /// Call inside the transaction that stored the awaited message. Returns the
  /// conversations that received messages, whose previews need a refresh once
  /// the transaction has committed.
  Future<Set<String>> _dissolveRoomOfMentions(
    String roomId,
    String ownerPubkey,
  ) async {
    final room = await _conversationsDao.getConversation(
      roomId,
      ownerPubkey: ownerPubkey,
    );
    if (room == null || !room.isGroup) return const {};
    final queued = await _outgoingDmsDao?.getForConversation(
      conversationId: roomId,
      ownerPubkey: ownerPubkey,
    );
    if (queued != null && queued.isNotEmpty) return const {};

    final rows =
        await _directMessagesDao.getAllMessagesForConversationIncludingDeleted(
            roomId,
            ownerPubkey: ownerPubkey,
          )
          ..sort((a, b) {
            final byTime = a.createdAt.compareTo(b.createdAt);
            return byTime != 0 ? byTime : a.id.compareTo(b.id);
          });
    // Decided from the rows alone, before any parent is looked up: a real
    // room is turned away here however many messages it holds.
    final everyRowIsAPeerReply = rows.every(
      (row) =>
          row.replyToId != null && !pubkeysEqual(row.senderPubkey, ownerPubkey),
    );
    if (rows.isEmpty || !everyRowIsAPeerReply) return const {};

    // A reply is placed only once the parent it answers inside this room has
    // been: sorting by time cannot promise that, since a reply and its parent
    // can share a second and ids are hashes. Each pass places at least one
    // row, or the room stays.
    final inRoom = {for (final row in rows) row.id};
    final homes = <String, _Conversation>{};
    var unplaced = rows;
    while (unplaced.isNotEmpty) {
      final waiting = <DirectMessageRow>[];
      for (final row in unplaced) {
        if (inRoom.contains(row.replyToId) &&
            !homes.containsKey(row.replyToId)) {
          waiting.add(row);
          continue;
        }
        final home = await _homeOfRoomReply(row, homes, ownerPubkey);
        if (home == null) return const {};
        homes[row.id] = home;
      }
      if (waiting.length == unplaced.length) return const {};
      unplaced = waiting;
    }

    final movedTo = <String>{};
    for (final home in {
      for (final home in homes.values) home.id: home,
    }.values) {
      final moving = [
        for (final row in rows)
          if (homes[row.id]!.id == home.id) row,
      ];
      final existing = await _conversationsDao.getConversation(
        home.id,
        ownerPubkey: ownerPubkey,
      );
      final newest = moving.last;
      await _conversationsDao.upsertConversation(
        id: home.id,
        participantPubkeys: jsonEncode(home.participants),
        isGroup: home.participants.length > 2,
        createdAt: existing?.createdAt ?? moving.first.createdAt,
        lastMessageId: newest.id,
        lastMessageContent: newest.messageKind == EventKind.fileMessage
            ? _filePreviewToken(newest.fileType)
            : newest.content,
        lastMessageTimestamp: newest.createdAt,
        lastMessageSenderPubkey: newest.senderPubkey,
        // Unread wins: what the user had not seen, in the room or here, is
        // still unread. Applied only when the newest reply moved becomes the
        // latest message here, as for any message that arrives late.
        isRead: room.isRead && (existing?.isRead ?? true),
        currentUserHasSent: existing?.currentUserHasSent ?? false,
        ownerPubkey: ownerPubkey,
        dmProtocol: 'nip17',
      );
      final messageIds = [for (final row in moving) row.id];
      await _directMessagesDao.reassignMessages(
        messageIds: messageIds,
        toConversationId: home.id,
        ownerPubkey: ownerPubkey,
      );
      await _reactionsRepository?.reassignForMovedMessages(
        targetMessageIds: messageIds,
        toConversationId: home.id,
        ownerPubkey: ownerPubkey,
      );
      movedTo.add(home.id);
    }
    await _conversationsDao.deleteConversation(
      roomId,
      ownerPubkey: ownerPubkey,
    );
    Log.info(
      'Moved ${rows.length} reply mention(s) out of room $roomId into the '
      'conversation(s) they answer (${movedTo.join(', ')}) and dropped the '
      'room: every message in it answered a smaller conversation',
      category: LogCategory.system,
    );
    return movedTo;
  }

  /// Where [row], a reply in a room being taken apart, would have been filed
  /// had it arrived after the message it answers, given the [homes] already
  /// found for the room's other messages. Null when it would have opened the
  /// room anyway, or when moving it would bring back a removed message.
  Future<_Conversation?> _homeOfRoomReply(
    DirectMessageRow row,
    Map<String, _Conversation> homes,
    String ownerPubkey,
  ) async {
    final replyToId = row.replyToId!;
    final named = {
      for (final pubkey in reconstructParticipants(
        row.tagsJson,
        row.senderPubkey,
      ))
        pubkey.toLowerCase(),
    };
    // A parent that is itself moving is answered where it is going.
    final parentHome = homes[replyToId];
    final answered = parentHome == null
        ? await _smallerConversationAnsweredBy(replyToId, named)
        : isMentionOfWiderRoom(parentHome.participants.toSet(), named)
        ? parentHome
        : null;
    if (answered == null) return null;
    final home = _homeOfMention(answered, row.senderPubkey);
    // The receive path drops a message stamped at or before the removal of
    // its conversation; moving one in would bring it back.
    final removedAt = await _removedConversationsDao?.removedAtFor(
      conversationId: home.id,
      ownerPubkey: ownerPubkey,
    );
    if (removedAt != null && row.createdAt <= removedAt) return null;
    return home;
  }

  /// Extracts Kind 15 file metadata from event tags.
  DmFileMetadata? _extractFileMetadata(Event rumorEvent) {
    final metadata = _fileMetadataFromTags(rumorEvent.tags);
    if (metadata == null) {
      Log.warning(
        'Kind 15 event missing required file metadata tags',
        category: LogCategory.system,
      );
    }
    return metadata;
  }

  /// Reads a kind 15 message's file details from [tags], or null when a
  /// detail no file can be opened without is missing.
  ///
  /// Other apps write these tags differently, so the type may come from `m`
  /// when `file-type` is absent, and the encrypted file's hash (`x`) may be
  /// missing. An editing project is only ever sent by Divine, always with
  /// its hash, so one without it is refused.
  static DmFileMetadata? _fileMetadataFromTags(List<List<String>> tags) {
    String? fileType;
    String? mediaType;
    String? encryptionAlgorithm;
    String? decryptionKey;
    String? decryptionNonce;
    String? fileHash;
    String? originalFileHash;
    int? fileSize;
    String? dimensions;
    String? blurhash;
    String? thumbnailUrl;

    for (final tag in tags) {
      if (tag.length < 2) continue;
      switch (tag[0]) {
        case 'file-type':
          fileType = tag[1];
        case 'm':
          mediaType = tag[1];
        case 'encryption-algorithm':
          encryptionAlgorithm = tag[1];
        case 'decryption-key':
          decryptionKey = tag[1];
        case 'decryption-nonce':
          decryptionNonce = tag[1];
        case 'x':
          fileHash = tag[1];
        case 'ox':
          originalFileHash = tag[1];
        case 'size':
          fileSize = int.tryParse(tag[1]);
        case 'dim':
          dimensions = tag[1];
        case 'blurhash':
          blurhash = tag[1];
        case 'thumb':
          thumbnailUrl = tag[1];
      }
    }

    // An empty file-type names nothing, so it does not hide the type in m.
    final type = fileType == null || fileType.isEmpty
        ? mediaType ?? fileType
        : fileType;
    if (type == null ||
        encryptionAlgorithm == null ||
        decryptionKey == null ||
        decryptionNonce == null) {
      return null;
    }
    if (fileHash == null && type == DmFileMetadata.editableDraftMimeType) {
      return null;
    }

    return DmFileMetadata(
      fileType: type,
      encryptionAlgorithm: encryptionAlgorithm,
      decryptionKey: decryptionKey,
      decryptionNonce: decryptionNonce,
      fileHash: fileHash,
      originalFileHash: originalFileHash,
      fileSize: fileSize,
      dimensions: dimensions,
      blurhash: blurhash,
      thumbnailUrl: thumbnailUrl,
    );
  }

  /// What a conversation's preview holds for a file message of [mimeType]:
  /// a token the inbox turns into words in the reader's language.
  static String _filePreviewToken(String? mimeType) =>
      DmFilePreview.forMimeType(mimeType).token;

  DmConversation _conversationFromRow(
    ConversationRow row, {
    bool lastMessageIsVideoShare = false,
    String? lastMessageSubject,
  }) {
    final pubkeys = (jsonDecode(row.participantPubkeys) as List<dynamic>)
        .cast<String>();
    return DmConversation(
      id: row.id,
      participantPubkeys: pubkeys,
      isGroup: row.isGroup,
      createdAt: row.createdAt,
      lastMessageContent: row.lastMessageContent,
      lastMessageIsVideoShare: lastMessageIsVideoShare,
      lastMessageSubject: lastMessageSubject,
      lastMessageTimestamp: row.lastMessageTimestamp,
      lastMessageSenderPubkey: row.lastMessageSenderPubkey,
      subject: row.subject,
      isRead: row.isRead,
      isDismissed: row.isDismissed,
      currentUserHasSent: row.currentUserHasSent,
      dmProtocol: row.dmProtocol,
    );
  }

  DmMessage _messageFromRow(DirectMessageRow row) {
    final tags = _parseTagsJson(row.tagsJson);
    final fileType = row.fileType;
    final DmFileMetadata? fileMetadata;
    if (row.messageKind != EventKind.fileMessage) {
      fileMetadata = null;
    } else if (fileType != null &&
        fileType.isNotEmpty &&
        row.decryptionKey != null &&
        row.decryptionNonce != null) {
      fileMetadata = DmFileMetadata(
        fileType: fileType,
        encryptionAlgorithm: row.encryptionAlgorithm ?? 'aes-gcm',
        decryptionKey: row.decryptionKey!,
        decryptionNonce: row.decryptionNonce!,
        fileHash: row.fileHash,
        originalFileHash: row.originalFileHash,
        fileSize: row.fileSize,
        dimensions: row.dimensions,
        blurhash: row.blurhash,
        thumbnailUrl: row.thumbnailUrl,
      );
    } else {
      // Older rows can have missing file columns or an empty file-type.
      // Recover the file details from the original tags in either case.
      fileMetadata = _fileMetadataFromTags(tags);
    }

    return DmMessage(
      id: row.id,
      conversationId: row.conversationId,
      senderPubkey: row.senderPubkey,
      content: row.content,
      createdAt: row.createdAt,
      giftWrapId: row.giftWrapId,
      messageKind: row.messageKind,
      replyToId: row.replyToId,
      subject: row.subject,
      tags: tags,
      fileMetadata: fileMetadata,
      sharedVideoRef: DmSharedVideoCitation.parse(tags),
      sendBatchId: row.sendBatchId,
      retractionStatus: switch (row.deletionPublishStatus) {
        DirectMessagesDao.deletionPending => DmRetractionStatus.pending,
        DirectMessagesDao.deletionBlocked ||
        DirectMessagesDao.deletionUnconfirmed => DmRetractionStatus.failed,
        _ => DmRetractionStatus.none,
      },
    );
  }

  List<List<String>> _parseTagsJson(String? tagsJson) {
    if (tagsJson == null || tagsJson.isEmpty) return const [];
    try {
      final decoded = jsonDecode(tagsJson);
      if (decoded is! List) return const [];
      final tags = <List<String>>[];
      for (final tag in decoded) {
        if (tag is! List) continue;
        tags.add(tag.whereType<String>().toList());
      }
      return tags;
    } on FormatException {
      return const [];
    }
  }

  /// Validates that [pubkey] is a 64-character hex string.
  ///
  /// Throws [ArgumentError] if the pubkey is invalid.
  static void validatePubkey(String pubkey) {
    if (!NostrHexUtils.isValidPubkey(pubkey)) {
      throw ArgumentError.value(
        pubkey,
        'pubkey',
        'must be a 64-character hex string',
      );
    }
  }

  /// Whether [pubkey] addresses the signed-in user.
  ///
  /// Compared case-insensitively because [validatePubkey] accepts upper-case
  /// hex (`[0-9a-fA-F]{64}`), so an exact `==` would let `A1B2…` through as a
  /// different person from `a1b2…`.
  bool _isSelf(String pubkey) => pubkeysEqual(pubkey, _userPubkey);

  Never _dummyRelay(String url) {
    throw UnimplementedError('Relay not needed for decryption');
  }
}

/// The live DM subscription's progress through relays' stored events.
///
/// Wire stamps and rumor timestamps of events that arrive while stored
/// events are still coming, or while earlier held-back events are still
/// being handled, are held here instead of being saved. They are saved
/// together once the pool has reported the end of stored events, that many
/// events have arrived, and every held-back event has been handled. Relays
/// whose stored batch may have stopped at their result cap are held here
/// too, until they are recorded as catch-up debt ahead of that save.
class _LiveCatchUp {
  _LiveCatchUp(
    this.owner,
    this.generation, {
    required this.since,
    required this.inboxRelays,
  });

  /// The account the subscription belongs to.
  final String owner;

  /// The repository's reset generation when the subscription opened, so a
  /// save queued before a teardown or account switch is dropped.
  final int generation;

  /// The `since:` the subscription asked from, or null for a first open,
  /// whose older history the history drain reads.
  final int? since;

  /// The account's own inbox relays the subscription was sent to, as
  /// normalized URLs.
  final Set<String> inboxRelays;

  /// Relay url -> the oldest stamp it sent in a stored batch that may have
  /// stopped at its result cap, or null when nothing bounds what it may have
  /// withheld; reported and not yet recorded as catch-up debt. See #10192.
  final Map<String, int?> _cappedRelays = {};

  /// Relay url -> the highest top recorded as catch-up debt for it in the
  /// current stored phase, or null when that top was unbounded. A top whose
  /// record failed counts too: that relay stays in [_cappedRelays], which
  /// covers every report this skips.
  final Map<String, int?> _recordedThisPhase = {};

  /// Whether relays reported as possibly capped wait to be recorded.
  bool get hasCappedRelays => _cappedRelays.isNotEmpty;

  /// Holds [relays] whose stored batch may have stopped at their result cap,
  /// or that refused the deletions REQ before sending one, which is recorded
  /// with no bound. A first open holds none: the history drain reads below
  /// its window.
  ///
  /// A relay the hold limit already recorded is reported again when its
  /// phase ends, for the same batch; a part of the window already recorded
  /// in this phase is not held again, or the walk would read it twice. The
  /// deletions REQ reports into the same phase, which is safe because the
  /// walk reads deletions beside the DMs.
  void markCapped(Map<String, int?> relays) {
    if (since == null) return;
    relays.forEach((url, oldest) {
      if (_recordedThisPhase.containsKey(url)) {
        final recorded = _recordedThisPhase[url];
        if (recorded == null || (oldest != null && oldest <= recorded)) return;
      }
      if (!_cappedRelays.containsKey(url)) {
        _cappedRelays[url] = oldest;
        return;
      }
      // The higher stamp bounds what either report withheld, as the pool
      // reports it for two batches in one phase.
      final previous = _cappedRelays[url];
      _cappedRelays[url] = previous == null || oldest == null
          ? null
          : max(previous, oldest);
    });
  }

  /// The relays held as possibly capped, counted as recorded in this phase.
  /// They stay held until [settleCappedRelays] is told they were recorded.
  Map<String, int?> cappedRelaysToRecord() {
    _cappedRelays.forEach((url, oldest) {
      if (!_recordedThisPhase.containsKey(url)) {
        _recordedThisPhase[url] = oldest;
        return;
      }
      final recorded = _recordedThisPhase[url];
      _recordedThisPhase[url] = recorded == null || oldest == null
          ? null
          : max(recorded, oldest);
    });
    return Map<String, int?>.of(_cappedRelays);
  }

  /// Stops holding [recorded], from [cappedRelaysToRecord], now that it is
  /// recorded. A relay reported again meanwhile with a higher stamp, or none,
  /// stays held for the next save to record.
  void settleCappedRelays(Map<String, int?> recorded) {
    recorded.forEach((url, oldest) {
      if (_cappedRelays.containsKey(url) && _cappedRelays[url] == oldest) {
        _cappedRelays.remove(url);
      }
    });
  }

  /// Whether arriving events may belong to a stored batch. True from the
  /// subscription's start, and again from a reconnect's replay.
  bool _storedOpen = true;

  /// Events received from the subscription so far.
  int _received = 0;

  /// How many events the pool had handed over when it reported the end of
  /// stored events, or null until it does.
  int? _endsAfter;

  /// Held-back events whose handling has not finished.
  int _handling = 0;

  int? _heldWire;

  Timer? _holdLimit;

  /// Whether the hold limit passed: stamps are saved as events are handled,
  /// unless relays wait to be recorded, until a reconnect reopens the stored
  /// events.
  bool _released = false;

  /// Whether a stored batch, or the handling of its events, is under way.
  bool get holdsBatch => !_released && (_storedOpen || _handling > 0);

  /// Whether the next arriving event's stamp must be held back: while a
  /// batch is under way, or while relays wait to be recorded.
  bool get holdsStamps => holdsBatch || hasCappedRelays;

  int? _oldestHeldRumor;

  int? _newestHeldRumor;

  bool get _holdsAny => _heldWire != null || _newestHeldRumor != null;

  /// Whether a held stamp can be saved now.
  bool get readyToSave =>
      _holdsAny && (_released || (!_storedOpen && _handling == 0));

  void beginHandling() => _handling++;

  void endHandling() => _handling--;

  /// Saves whatever is held, through [onExpired], if the hold has not ended
  /// within [limit].
  void startHoldLimit(Duration limit, void Function() onExpired) {
    _holdLimit?.cancel();
    _released = false;
    _holdLimit = Timer(limit, () {
      _released = true;
      onExpired();
    });
  }

  void cancelHoldLimit() {
    _holdLimit?.cancel();
    _holdLimit = null;
  }

  void arrived() {
    _received++;
    _closeIfArrived();
  }

  /// The pool reported the end of stored events after handing over
  /// [delivered] events.
  void endAfter(int delivered) {
    _endsAfter = delivered;
    _closeIfArrived();
  }

  /// A reconnect is replaying stored events: hold stamps again, and wait for
  /// that replay's end rather than an earlier one.
  void reopen() {
    _storedOpen = true;
    _endsAfter = null;
    _recordedThisPhase.clear();
  }

  void _closeIfArrived() {
    final endsAfter = _endsAfter;
    if (endsAfter == null || _received < endsAfter) return;
    _storedOpen = false;
    _endsAfter = null;
  }

  void holdWire(int createdAt) {
    final held = _heldWire;
    if (held == null || createdAt > held) _heldWire = createdAt;
  }

  void holdRumor(int createdAt) {
    final oldest = _oldestHeldRumor;
    if (oldest == null || createdAt < oldest) _oldestHeldRumor = createdAt;
    final newest = _newestHeldRumor;
    if (newest == null || createdAt > newest) _newestHeldRumor = createdAt;
  }

  /// Hands over everything held and holds nothing afterwards.
  ({int? wire, int? oldestRumor, int? newestRumor}) takeHeld() {
    final held = (
      wire: _heldWire,
      oldestRumor: _oldestHeldRumor,
      newestRumor: _newestHeldRumor,
    );
    _heldWire = null;
    _oldestHeldRumor = null;
    _newestHeldRumor = null;
    return held;
  }
}
