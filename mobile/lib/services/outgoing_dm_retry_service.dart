// ABOUTME: Service that auto-sweeps the outgoing_dms queue for partial-
// ABOUTME: delivery, hard-failed, and soft-unconfirmed rows and re-drives each
// ABOUTME: via DmRepository. Triggered by app-foreground + connectivity events.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:meta/meta.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/outgoing_dm_retry_service_reportable_sites.dart';
import 'package:unified_logger/unified_logger.dart';

/// Backoff configuration for [OutgoingDmRetryService].
///
/// Defaults match `PendingActionRetryConfig` (5 retries, 2s → 5min,
/// 2× backoff) — same precedent epic #3912 cites.
class OutgoingDmRetryConfig {
  const OutgoingDmRetryConfig({
    this.maxRetries = 5,
    this.initialDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(minutes: 5),
    this.backoffMultiplier = 2.0,
    this.retriesOnceRanOut = 1,
  });

  final int maxRetries;
  final Duration initialDelay;
  final Duration maxDelay;
  final double backoffMultiplier;

  /// Attempts a delete-for-everyone gets in a session once its retries ran
  /// out, in this session or an earlier one
  /// ([DmMessageDeletionRetryTarget.retriesRanOut]). Fewer than [maxRetries],
  /// so one that is never confirmed costs a single attempt per launch rather
  /// than a full set (#10012). Mirrors `DmReactionRetryConfig`.
  final int retriesOnceRanOut;

  /// Minimum required gap between attempts for a row whose previous
  /// attempt count is [retryCount]. Clamped at [maxDelay].
  Duration backoffFor(int retryCount) {
    if (retryCount <= 0) return Duration.zero;
    var ms = initialDelay.inMilliseconds.toDouble();
    for (var i = 0; i < retryCount; i++) {
      ms *= backoffMultiplier;
      if (ms >= maxDelay.inMilliseconds) return maxDelay;
    }
    return Duration(milliseconds: ms.round());
  }
}

/// What became of a held group member the sweep asked the repository to
/// stop (#10012).
enum _HeldMemberStop {
  /// Stopped: its bubble reads "Not sent to everyone".
  stopped,

  /// Left as it was by the repository, or stopping it threw unexpectedly.
  kept,

  /// The repository is not ready: leave the row and end the arm.
  notReady,

  /// The row went missing or belongs to another account: leave it.
  skipped,
}

/// Whether [row] is a hidden DM push ticket handoff. Its rumor carries the
/// ticket, a secret an error raised while recovering it could quote.
bool _isTicketHandoff(OutgoingDm row) => DmPushTickets.isHandoffQueueRow(row);

/// [error] as a log line may show it: only its type for a ticket handoff.
String _errorForLog(OutgoingDm row, Object error) =>
    _isTicketHandoff(row) ? '${error.runtimeType}' : '$error';

/// [error] as a log entry may carry it: nothing for a ticket handoff.
Object? _errorObjectForLog(OutgoingDm row, Object error) =>
    _isTicketHandoff(row) ? null : error;

/// [error] as a crash report may carry it: only its type for a ticket
/// handoff.
Object _errorForReport(OutgoingDm row, Object error) => _isTicketHandoff(row)
    ? StateError('DM push ticket handoff recovery failed: ${error.runtimeType}')
    : error;

/// Sweeps the durable `outgoing_dms` queue for rows whose recipient
/// gift wrap landed but whose self-wrap did not, and re-publishes the
/// missing self-wrap via [DmRepository.recoverSelfWrap].
///
/// **Triggers:** [appForegroundStream] transitions to `true` (the provider
/// seeds the stream with the current foreground state on subscription, so the
/// cold-start sweep fires automatically); when wired, [retryTriggerStream]
/// — connectivity/relay-reconnection events — so a send queued while offline
/// re-drives the instant the network returns; a self-scheduled follow-up
/// timer ([_followUpSweepGap]) whenever a pass leaves retryable work behind,
/// so rows converge during an uninterrupted foreground session too; and
/// [DmRepository.retryableOutgoingWork] nudges whenever a send or recovery
/// leaves a retryable row behind, which BOOTSTRAPS that follow-up timer —
/// without it a soft-unconfirmed send after a cold start sat pending until
/// the next foreground flip or connectivity change.
///
/// **Re-entrancy:** a sweep already in progress short-circuits the
/// next trigger; the deferred work is picked up on the next trigger.
///
/// **Per-row backoff:** rows whose `lastAttemptAt + backoff(retryCount)`
/// is in the future are skipped this pass. A failed attempt is charged to
/// the budget by the [DmRepository] recovery call that ran it, never by
/// this sweep, so a Resend and a sweep pass spend it the same way (#8628).
/// The sweep charges only a dispatch that threw unexpectedly, which never
/// reached that charge. Transient repo-not-ready states are not charged. A
/// send that reached no relay is not a real failure either: it is not
/// charged, and it waits for a relay to connect rather than the follow-up
/// timer (#8516).
///
/// **Scope:** four sweep arms run on each trigger, then the
/// delete-for-everyone pass ([_sweepMessageDeletions]):
///
/// 1. `recipient: sent / self: failed` → [DmRepository.recoverSelfWrap]
///    (the canonical partial-delivery recovery from #4124).
/// 2. `recipient: failed` → [DmRepository.recoverFullSend] (replays both
///    wraps, or for a row held on an unreadable inbox only what that inbox
///    now allows (#10012); rumor.id is stable across retries so NIP-17
///    receiver dedup drops the duplicate copy if the original publish
///    actually landed).
/// 3. Either wrap still `pending` and the row queuedAt is older than the
///    interrupted-send threshold → [DmRepository.recoverFullSend]. This
///    catches both app-killed mid-send rows (epic #3912's "outgoing DM
///    survives the app being killed mid-send") and soft-unconfirmed sends
///    (recipient frame written, no NIP-20 OK yet), both surfaced by
///    [OutgoingDmsDao.getStillPendingForOwner]. The min-age guard avoids
///    racing with a `sendMessage` still in flight in the same process;
///    idempotency at the receiver makes the race safe even if it fires false.
///    A pending row that has burned the retry budget (`retry_count >=
///    maxRetries`) is terminalized to `failed` here, since
///    `getStillPendingForOwner` — unlike the failed arm's
///    `getRetryableForOwner` — has no retry-count cap of its own. A group
///    member held on an unreadable inbox is stopped instead, when the message
///    is stored for the others ([DmRepository.stopHeldMemberDelivery]), so
///    its bubble reads "Not sent to everyone" (#10012).
/// 4. A held group member already `failed` with its budget spent, which the
///    failed arm no longer selects, is stopped the same way.
class OutgoingDmRetryService {
  OutgoingDmRetryService({
    required DmRepository dmRepository,
    required OutgoingDmsDao outgoingDmsDao,
    required String userPubkey,
    required Stream<bool> appForegroundStream,
    CrashReporter? crashReporting,
    Stream<void>? retryTriggerStream,
    OfflineProbe? isOffline,
    OutgoingDmRetryConfig retryConfig = const OutgoingDmRetryConfig(),
    DateTime Function() now = DateTime.now,
    String? environment,
  }) : _dmRepository = dmRepository,
       _dao = outgoingDmsDao,
       _userPubkey = userPubkey,
       _appForegroundStream = appForegroundStream,
       _retryTriggerStream = retryTriggerStream,
       _isOffline = isOffline,
       _retryConfig = retryConfig,
       _now = now,
       _environment = environment,
       _crashReporting = crashReporting ?? const SilentCrashReporter();

  final DmRepository _dmRepository;

  /// The app environment this service runs in. Only queue rows from it, or
  /// rows queued before environments were recorded, are retried, so a DM
  /// held across an environment switch is never sent on the other
  /// environment's relays (#10148). Null retries every row.
  final String? _environment;
  final OutgoingDmsDao _dao;
  final String _userPubkey;
  final Stream<bool> _appForegroundStream;

  /// Fires a sweep on each event, independent of foreground transitions.
  /// Wired to connectivity/relay-reconnection and to a relay connecting, so a
  /// message queued while no relay could be reached is re-driven as soon as
  /// one can take it — without waiting for the user to background and
  /// re-foreground the app.
  final Stream<void>? _retryTriggerStream;

  /// Connectivity probe (same contract as `NIP17MessageService`'s). When it
  /// reports offline no publish is dispatched and no row's retry budget is
  /// charged — every dispatch would deterministically hit the send path's
  /// own offline fail-fast, and five backgrounded/foregrounded cycles in
  /// airplane mode would otherwise exhaust a row into a terminal red bubble
  /// before the network ever came back. The pass instead surfaces aged
  /// `pending` rows as failed ([_surfaceOfflinePendingRows]) so they stop
  /// rendering as delivered, except a row whose wrap a relay may already
  /// hold, and the connectivity trigger stream re-fires the sweep the moment
  /// the network returns.
  final OfflineProbe? _isOffline;

  final OutgoingDmRetryConfig _retryConfig;
  final DateTime Function() _now;
  final CrashReporter _crashReporting;

  /// Minimum age of a still-`pending` row before the interrupted-send arm
  /// may re-drive it. Must exceed the worst-case legitimately-in-flight
  /// send. A foreground/connectivity trigger fired while a live send holds
  /// its recovery key joins that send ([DmRepository.recoverFullSend]), so
  /// this sweep waits on it instead of retrying other rows. Once a send has
  /// hit the publish backstop it has released the key while its abandoned
  /// publish may still be running, and a re-drive then is a concurrent
  /// duplicate publish of the same rumor. Receiver dedup makes that safe but
  /// wasteful; the old value (the 2s `initialDelay`) made it the common case.
  ///
  /// Derived from the two bounds on the original send rather than restated
  /// (#6586): its inbox resolution ([DmSendBudget.inboxResolution]), which
  /// runs before the publish is wrapped, then the publish backstop
  /// ([DmBatchSendBudget.messagePublishTimeout]).
  ///
  /// There is no margin on top. A send that keeps its stage bounds ends
  /// inside resolution plus [DmBatchSendBudget.chainWorstCase], short of this
  /// guard by the backstop's own headroom. That holds because
  /// `NostrClient.publishEventAwaitOk` spends its `timeout` on the reconnect
  /// in front of the send (#8451). What no constant covers is a send
  /// abandoned because a stage broke its own bound: `Future.timeout` does not
  /// cancel it, and a guard can only outlive an await that has a bound.
  static final Duration _interruptedMinAge =
      DmBatchSendBudget.messagePublishTimeout + DmSendBudget.inboxResolution;

  /// The interrupted-send guard, for tests that need to age a row across it.
  ///
  /// Exposed so tests derive their timings from the guard instead of restating
  /// a literal — a hardcoded age silently stops testing the boundary the
  /// moment the budget moves, which is how #6586 stayed invisible.
  @visibleForTesting
  static Duration get interruptedMinAge => _interruptedMinAge;

  /// Gap between a sweep that left retryable work behind and the follow-up
  /// sweep it schedules. Without an in-session heartbeat, a soft-unconfirmed
  /// row created while the app stays foregrounded on stable connectivity was
  /// never re-driven until the next background/foreground flip.
  static const Duration _followUpSweepGap = Duration(seconds: 30);

  StreamSubscription<bool>? _foregroundSubscription;
  StreamSubscription<void>? _retryTriggerSubscription;
  StreamSubscription<void>? _retryableWorkSubscription;
  Timer? _followUpTimer;
  bool _isInitialized = false;
  bool _isSweeping = false;

  /// Number of consecutive sweep passes whose top-level `try` threw. Only the
  /// first fault of a streak is reported to Crashlytics: a persistently-
  /// throwing DAO (non-self-healing SQLite corruption/lock) would otherwise
  /// re-report [OutgoingDmRetryServiceReportableSites.sweepTopLevel] every
  /// [_followUpSweepGap] for the whole foreground session. The first non-
  /// throwing pass resets it to 0 (in `sweep`'s `finally`), so a fresh streak
  /// reports again. Local `Log.error` still fires every pass — this gates only
  /// the crash-report escalation.
  int _consecutiveTopLevelFaults = 0;

  /// A repository nudge arrived while a sweep was running. Consumed in the
  /// sweep's `finally` (after `_isSweeping` clears) so a row that landed
  /// mid-pass — invisible to that pass's own counters — still arms the
  /// follow-up timer instead of stranding until the next external trigger.
  bool _nudgedDuringSweep = false;

  /// The retry trigger fired while a sweep was running. A relay that
  /// connected mid-pass may be what an earlier row in that pass was waiting
  /// for, so one more pass runs as soon as this one ends (#8516).
  bool _triggeredDuringSweep = false;

  /// Per-rumor attempt count and last-attempt time for the message-deletion
  /// pass. Session-scoped: entries are pruned each sweep as rows settle.
  final Map<String, int> _deletionAttempts = {};
  final Map<String, DateTime> _deletionLastAttempt = {};

  /// Deletions whose retries have run out, in this session or an earlier one
  /// ([DmMessageDeletionRetryTarget.retriesRanOut]). They get
  /// [OutgoingDmRetryConfig.retriesOnceRanOut] for the rest of the session,
  /// whatever status a Try again leaves them in (#10012).
  final Set<String> _deletionRanOut = {};

  bool get isInitialized => _isInitialized;

  @visibleForTesting
  bool get isSweeping => _isSweeping;

  /// Subscribe to foreground transitions. Idempotent: calling twice is
  /// a no-op so the eager-init read in `main.dart` and any test setup
  /// can coexist safely.
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;

    _foregroundSubscription = _appForegroundStream.listen((foreground) {
      if (foreground) {
        unawaited(sweep());
      }
    });

    _retryTriggerSubscription = _retryTriggerStream?.listen(
      (_) => _onRetryTrigger(),
    );

    // The send path nudges when it leaves a retryable row behind (soft
    // unconfirmed, hard failure, partial delivery). Without this the 30s
    // follow-up heartbeat never bootstraps: it is armed only at the end of
    // a sweep, and nothing swept when a send finished soft-unconfirmed —
    // the row sat pending (a delivered-looking bubble) until the next
    // background/foreground flip or connectivity change. Arm-only-if-idle:
    // a burst of sends must not keep postponing an armed deadline. The
    // emission can fire from inside a repository transaction, so this
    // handler only arms a timer — never touches the database.
    _retryableWorkSubscription = _dmRepository.retryableOutgoingWork.listen((
      _,
    ) {
      if (_isSweeping) {
        _nudgedDuringSweep = true;
        return;
      }
      _armFollowUpIfIdle();
    });

    Log.info(
      'initialized for ${pubkeyForLogs(_userPubkey)}',
      name: 'OutgoingDmRetryService',
      category: LogCategory.system,
    );
  }

  /// Cancel the trigger subscriptions and mark the service un-init.
  /// Idempotent.
  Future<void> dispose() async {
    // Synchronous teardown first: no new sweep may fire while the
    // subscription cancels below are awaited.
    _isInitialized = false;
    _followUpTimer?.cancel();
    _followUpTimer = null;
    _nudgedDuringSweep = false;
    _triggeredDuringSweep = false;
    _consecutiveTopLevelFaults = 0;
    await _foregroundSubscription?.cancel();
    _foregroundSubscription = null;
    await _retryTriggerSubscription?.cancel();
    _retryTriggerSubscription = null;
    await _retryableWorkSubscription?.cancel();
    _retryableWorkSubscription = null;
  }

  /// One pass over the retryable queue. Public so tests can drive it
  /// directly without constructing a foreground stream.
  @visibleForTesting
  Future<void> sweep() async {
    if (_isSweeping) {
      Log.debug(
        'sweep already in progress, skipping',
        name: 'OutgoingDmRetryService',
        category: LogCategory.system,
      );
      return;
    }
    _isSweeping = true;
    var sweepThrew = false;

    try {
      // Offline gate: dispatching while offline deterministically fails
      // every row via the send path's own offline fail-fast and burns the
      // retry budget for attempts that never had a chance. Instead of
      // publishing, surface aged unconfirmed rows as failed (see
      // [_surfaceOfflinePendingRows]) and skip the rest of the pass; the
      // connectivity trigger re-fires it the moment the network is back.
      // Probe errors fall through to sweeping (assume online).
      if (await _isOfflineSafely()) {
        // Rows younger than the min-age guard are skipped by the surfacing
        // pass — schedule the follow-up so they are re-examined while the
        // device stays offline, instead of looking delivered for the whole
        // offline session.
        _scheduleFollowUp(workRemains: await _surfaceOfflinePendingRows());
        return;
      }

      final retryable = await _dao.getRetryableForOwner(
        ownerPubkey: _userPubkey,
        maxRetries: _retryConfig.maxRetries,
        environment: _environment,
      );

      var processedSelfWrap = 0;
      var failedSelfWrap = 0;
      var blockedSelfWrap = 0;
      var notSentSelfWrap = 0;
      var processedFullSend = 0;
      var failedFullSend = 0;
      var blockedFullSend = 0;
      var notSentFullSend = 0;
      var skippedBackoff = 0;
      var abortedNotReady = false;

      // Rows this loop actually dispatched (or owned when the dispatch
      // threw). The interrupted arm below skips these — but ONLY these: a
      // row that matches neither arm (e.g. recipient=pending/self=failed)
      // must stay visible to the interrupted arm, or it is stranded forever
      // as a permanently sent-looking pending bubble.
      final dispatchedIds = <String>{};
      final dispatchedBatchIds = <String>{};

      for (final candidate in retryable) {
        if (abortedNotReady) break;

        // The offline pass can mark a still-queued group failed. The first
        // full recovery on reconnect can join that send and settle its
        // siblings, so use their current status and backoff (#8627).
        final batchId = candidate.sendBatchId;
        final row = batchId != null && dispatchedBatchIds.contains(batchId)
            ? await _refreshSweepCandidate(candidate)
            : candidate;
        if (row == null ||
            row.retryCount >= _retryConfig.maxRetries ||
            (row.recipientWrapStatus != OutgoingWrapStatus.failed &&
                row.selfWrapStatus != OutgoingWrapStatus.failed)) {
          continue;
        }

        // Per-row backoff check before any dispatch.
        final lastAttempt = row.lastAttemptAt;
        if (lastAttempt != null) {
          final gap = _now().difference(lastAttempt);
          final required = _retryConfig.backoffFor(row.retryCount);
          if (gap < required) {
            skippedBackoff++;
            continue;
          }
        }

        if ((row.recipientWrapStatus == OutgoingWrapStatus.sent ||
                row.recipientWrapStatus == OutgoingWrapStatus.withheld) &&
            row.selfWrapStatus == OutgoingWrapStatus.failed) {
          // State A: recipient delivered, self-wrap missing. The
          // canonical case #4124 is closing. A recipient the sender hid
          // from DMs is never sent to again, so only their own copy is
          // owed (#8353).
          dispatchedIds.add(row.id);
          try {
            final result = await _dmRepository.recoverSelfWrap(rumorId: row.id);
            if (result.success) {
              // recoverSelfWrap deleted the row on success, or retained a
              // withheld row as withheld/sent behind its "Not sent" bubble.
              processedSelfWrap++;
            } else if (result.blocked) {
              // Terminal: recoverSelfWrap refused the row for good. It is
              // never retried, and the pass does not count it as a failure.
              blockedSelfWrap++;
            } else if (result.reachedNoRelay) {
              // Same as the failed-send arm: not charged, and a relay
              // connecting wakes the sweep for it (#8516).
              notSentSelfWrap++;
            } else {
              // Publish failed, and recoverSelfWrap charged the attempt itself
              // (#8628); or the session ended before it could publish, which
              // nothing charges.
              failedSelfWrap++;
            }
          } on Object catch (e, stackTrace) {
            // recoverSelfWrap's contract documents StateError (repo or
            // DAO not initialized) and ArgumentError (row missing /
            // foreign owner) as part of the public surface. Catching
            // them — alongside any unexpected throw from the underlying
            // publish — is the correct behavior here, not a code smell.
            if (e is StateError) {
              // No attempt was made because the repo wasn't ready.
              // Don't bump retry; abort this pass and let the next
              // foreground transition retry once auth is ready.
              Log.warning(
                'repo not ready during sweep; aborting pass: ${_errorForLog(row, e)}',
                name: 'OutgoingDmRetryService',
                category: LogCategory.system,
              );
              abortedNotReady = true;
            } else if (e is ArgumentError) {
              // Row went missing or wrong owner between
              // getRetryableForOwner and dispatch. Terminal for this
              // row — don't bump retry.
              Log.warning(
                'skipping row ${row.id}: ${_errorForLog(row, e)}',
                name: 'OutgoingDmRetryService',
                category: LogCategory.system,
              );
            } else {
              // Unexpected throw before publish completed. Bump retry
              // so backoff applies and the row eventually exits the
              // filter.
              await _dao.incrementRetry(row.id);
              Log.error(
                'recoverSelfWrap threw for ${row.id}: ${_errorForLog(row, e)}',
                name: 'OutgoingDmRetryService',
                category: LogCategory.system,
                error: _errorObjectForLog(row, e),
                stackTrace: stackTrace,
              );
              unawaited(
                _crashReporting.recordError(
                  _errorForReport(row, e),
                  stackTrace,
                  reason: OutgoingDmRetryServiceReportableSites
                      .perRowUnexpectedThrow,
                ),
              );
            }
          }
        } else if (row.recipientWrapStatus == OutgoingWrapStatus.failed) {
          // State B: recipient publish itself failed. Replay the
          // full send. NIP-17 receiver-side dedup keys on the rumor
          // id (preserved across retries via `rumor_event_json`), so
          // re-publishing is safe even when the original publish
          // actually landed but the local persist failed.
          dispatchedIds.add(row.id);
          if (batchId != null) dispatchedBatchIds.add(batchId);
          try {
            final result = await _dmRepository.recoverFullSend(
              rumorId: row.id,
            );
            if (result.success) {
              // recoverFullSend's success path either deletes the row
              // (full delivery) or promotes it to
              // `recipient: sent / self: failed` (partial). Either
              // way the row exits the recipient-failed filter.
              processedFullSend++;
            } else if (result.blocked) {
              // Terminal, not transient: recoverFullSend settled the row for
              // a #176 policy block. Every retry would be refused again, so
              // count it as terminal rather than a failure.
              blockedFullSend++;
            } else if (result.retryablePending) {
              // Soft-unconfirmed, charged by recoverFullSend itself; or a
              // self-wrap replay it delegated that the session ended before it
              // could publish, which nothing charges (#8628).
              failedFullSend++;
            } else if (result.reachedNoRelay) {
              // Nothing reached a relay: not charged, and a relay connecting
              // wakes the sweep for it, not the follow-up heartbeat (#8516).
              notSentFullSend++;
            } else {
              // Publish failed again. recoverFullSend re-marked both wraps
              // failed and charged the attempt itself — including a row
              // another caller promoted to self-wrap-only in the meantime,
              // which it replays through recoverSelfWrap (#8628).
              failedFullSend++;
            }
          } on Object catch (e, stackTrace) {
            // Same error policy as the recoverSelfWrap dispatch
            // above. recoverFullSend's contract documents StateError
            // (repo or DAO not initialized) and ArgumentError (row
            // missing / foreign owner) as part of its public surface.
            if (e is StateError) {
              Log.warning(
                'repo not ready during sweep; aborting pass: ${_errorForLog(row, e)}',
                name: 'OutgoingDmRetryService',
                category: LogCategory.system,
              );
              abortedNotReady = true;
            } else if (e is ArgumentError) {
              Log.warning(
                'skipping row ${row.id}: ${_errorForLog(row, e)}',
                name: 'OutgoingDmRetryService',
                category: LogCategory.system,
              );
            } else {
              await _dao.incrementRetry(row.id);
              Log.error(
                'recoverFullSend threw for ${row.id}: ${_errorForLog(row, e)}',
                name: 'OutgoingDmRetryService',
                category: LogCategory.system,
                error: _errorObjectForLog(row, e),
                stackTrace: stackTrace,
              );
            }
          }
        }
      }

      // Interrupted-send arm: pending rows older than the min-age guard
      // are app-killed mid-send. The user perceives the bubble as
      // never-delivered; the relay may or may not have accepted the
      // original wire copy. recoverFullSend re-wraps the SAME rumor
      // (preserving rumor.id), so NIP-17 receiver dedup collapses
      // duplicates if both wire copies eventually land.
      var processedInterrupted = 0;
      var failedInterrupted = 0;
      var blockedInterrupted = 0;
      var notSentInterrupted = 0;
      var exhaustedInterrupted = 0;
      var stoppedHeld = 0;
      var skippedInterruptedTooYoung = 0;
      if (!abortedNotReady) {
        final pending = await _dao.getStillPendingForOwner(
          _userPubkey,
          environment: _environment,
        );
        var refreshRemaining = false;
        for (final candidate in pending) {
          // Skip rows already dispatched above (a recipient=failed +
          // self=pending row appears in both filters; the failed arm owns
          // that dispatch). Rows the arms did NOT match — e.g.
          // recipient=pending / self=failed — fall through to this arm.
          if (dispatchedIds.contains(candidate.id)) continue;

          // A dispatch that joined a group send can return after every
          // sibling has settled. Re-read each remaining candidate by id to
          // apply its current backoff without rescanning the queue (#8627).
          final row = refreshRemaining
              ? await _refreshSweepCandidate(candidate)
              : candidate;
          if (row == null ||
              (row.recipientWrapStatus != OutgoingWrapStatus.pending &&
                  row.selfWrapStatus != OutgoingWrapStatus.pending)) {
            continue;
          }

          // Exhausted guard: a pending row that has burned the retry budget
          // is terminally unconfirmable — a soft-unconfirmed send whose OK
          // never arrived, or an app-killed row that can never reach a relay.
          // Flip it to `failed` so it stops re-driving, renders as a red
          // failed bubble, and becomes a manual-retry candidate. The failed
          // arm's `getRetryableForOwner` already caps at `retry_count <
          // maxRetries`; `getStillPendingForOwner` does not, so without this
          // an unconfirmable pending row would re-drive forever.
          if (row.retryCount >= _retryConfig.maxRetries) {
            final stop = await _markInterruptedExhausted(row);
            if (stop == _HeldMemberStop.notReady) {
              abortedNotReady = true;
              break;
            }
            if (stop == _HeldMemberStop.stopped) {
              stoppedHeld++;
            } else if (stop == _HeldMemberStop.kept) {
              exhaustedInterrupted++;
            }
            continue;
          }

          // Min-age guard: if the row was recently enqueued, the
          // originating sendMessage call may still be in flight in this
          // process (inbox resolution + the derived publish backstop). Wait
          // out that window before treating the row as interrupted: a
          // trigger fired mid-send joins that send and holds this sweep
          // until it ends, or, once a timed-out send has released its key,
          // publishes the same rumor a second time. Idempotent receiver
          // dedup makes a false negative safe — it means a one-cycle delay,
          // not data loss.
          final age = _now().difference(row.queuedAt);
          if (age < _interruptedMinAge) {
            skippedInterruptedTooYoung++;
            continue;
          }

          // Per-row backoff: same gate as the other arms.
          final lastAttempt = row.lastAttemptAt;
          if (lastAttempt != null) {
            final gap = _now().difference(lastAttempt);
            final required = _retryConfig.backoffFor(row.retryCount);
            if (gap < required) {
              skippedBackoff++;
              continue;
            }
          }

          refreshRemaining = true;
          try {
            final result = await _dmRepository.recoverFullSend(
              rumorId: row.id,
            );
            if (result.success) {
              processedInterrupted++;
            } else if (result.blocked) {
              // Terminal, same as the failed-send arm: recoverFullSend
              // settled or dropped the row, so don't re-arm it.
              blockedInterrupted++;
            } else if (result.retryablePending) {
              // Soft-unconfirmed, charged by recoverFullSend itself (#8628).
              failedInterrupted++;
            } else if (result.reachedNoRelay) {
              // Same as the failed-send arm: not charged (#8516).
              notSentInterrupted++;
            } else {
              // Charged by recoverFullSend, as in the failed-send arm.
              failedInterrupted++;
            }
          } on Object catch (e, stackTrace) {
            if (e is StateError) {
              Log.warning(
                'repo not ready during interrupted-send sweep; aborting: ${_errorForLog(row, e)}',
                name: 'OutgoingDmRetryService',
                category: LogCategory.system,
              );
              abortedNotReady = true;
              break;
            } else if (e is ArgumentError) {
              Log.warning(
                'skipping interrupted row ${row.id}: ${_errorForLog(row, e)}',
                name: 'OutgoingDmRetryService',
                category: LogCategory.system,
              );
            } else {
              await _dao.incrementRetry(row.id);
              Log.error(
                'recoverFullSend threw for interrupted ${row.id}: ${_errorForLog(row, e)}',
                name: 'OutgoingDmRetryService',
                category: LogCategory.system,
                error: _errorObjectForLog(row, e),
                stackTrace: stackTrace,
              );
              unawaited(
                _crashReporting.recordError(
                  _errorForReport(row, e),
                  stackTrace,
                  reason: OutgoingDmRetryServiceReportableSites
                      .perRowUnexpectedThrow,
                ),
              );
            }
          }
        }
      }

      if (!abortedNotReady) {
        final failedHeld = await _stopExhaustedHeldMembers();
        stoppedHeld += failedHeld.stopped;
        abortedNotReady = failedHeld.notReady;
      }

      final deletions = await _sweepMessageDeletions();

      Log.info(
        'sweep complete: '
        'self-wrap-recovered=$processedSelfWrap '
        'self-wrap-failed=$failedSelfWrap '
        'self-wrap-blocked=$blockedSelfWrap '
        'self-wrap-not-sent=$notSentSelfWrap '
        'full-send-recovered=$processedFullSend '
        'full-send-failed=$failedFullSend '
        'full-send-blocked=$blockedFullSend '
        'full-send-not-sent=$notSentFullSend '
        'interrupted-recovered=$processedInterrupted '
        'interrupted-failed=$failedInterrupted '
        'interrupted-blocked=$blockedInterrupted '
        'interrupted-not-sent=$notSentInterrupted '
        'interrupted-exhausted=$exhaustedInterrupted '
        'held-stopped=$stoppedHeld '
        'skipped-backoff=$skippedBackoff '
        'skipped-interrupted-too-young=$skippedInterruptedTooYoung '
        'aborted-not-ready=$abortedNotReady '
        'deletions(sent=${deletions.sent} blocked=${deletions.blocked} '
        'unconfirmed=${deletions.unconfirmed} '
        'ran-out=${deletions.ranOut} '
        'skipped-backoff=${deletions.skippedBackoff} '
        'skipped-exhausted=${deletions.skippedExhausted})',
        name: 'OutgoingDmRetryService',
        category: LogCategory.system,
      );

      // Everything that neither delivered nor terminalized this pass is
      // still driveable work: failed re-attempts, rows skipped by backoff
      // or the min-age guard, and an aborted not-ready pass (rows
      // untouched). Derived from the pass's own counters so no extra DAO
      // round-trip is spent on the decision.
      _scheduleFollowUp(
        workRemains:
            abortedNotReady ||
            failedSelfWrap > 0 ||
            failedFullSend > 0 ||
            failedInterrupted > 0 ||
            skippedBackoff > 0 ||
            skippedInterruptedTooYoung > 0 ||
            // The attempt that ran out leaves nothing for this session.
            deletions.unconfirmed > deletions.ranOut ||
            deletions.skippedBackoff > 0,
      );
    } on Object catch (e, stackTrace) {
      sweepThrew = true;
      _consecutiveTopLevelFaults++;
      Log.error(
        'sweep failed: $e',
        name: 'OutgoingDmRetryService',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      // Escalate to Crashlytics only on the first fault of a consecutive-
      // throw streak. A persistently-throwing DAO re-enters this catch every
      // _followUpSweepGap (the re-arm below keeps the heartbeat alive), and
      // its reads run before any per-row work advances a retry counter, so
      // nothing drains the queue to break the loop. Reporting each pass would
      // re-fire the same stack every 30s all session; the first non-throwing
      // pass resets the streak so a genuinely new fault reports again.
      if (_consecutiveTopLevelFaults == 1) {
        unawaited(
          _crashReporting.recordError(
            e,
            stackTrace,
            reason: OutgoingDmRetryServiceReportableSites.sweepTopLevel,
          ),
        );
      }
      // A throwing pass never reached the try-path _scheduleFollowUp, so
      // without re-arming here a transient DAO error (e.g. a busy database)
      // would silence the 30s heartbeat until an external trigger — exactly
      // the steady-foreground, stable-network session the heartbeat exists
      // for. Queue state is unknown after a throw, so assume work remains;
      // the next successful pass's own workRemains:false self-cancels the
      // timer once the queue drains.
      _scheduleFollowUp(workRemains: true);
    } finally {
      // Any pass that did not throw (including an early offline-gate return)
      // ends the fault streak, so the next throw reports afresh. `finally`
      // runs after early returns too, which is why the reset lives here.
      if (!sweepThrew) _consecutiveTopLevelFaults = 0;
      _isSweeping = false;
      // A nudge that arrived mid-pass may describe a row this pass never
      // saw. Consume it AFTER _isSweeping clears — checking earlier would
      // reopen a strand window between _scheduleFollowUp and the flag
      // check.
      if (_nudgedDuringSweep) {
        _nudgedDuringSweep = false;
        _armFollowUpIfIdle();
      }
      if (_triggeredDuringSweep) {
        _triggeredDuringSweep = false;
        if (_isInitialized) unawaited(sweep());
      }
    }
  }

  /// Re-reads [candidate] by id, or null when the row is gone or no longer
  /// belongs to the account and environment it was selected for.
  Future<OutgoingDm?> _refreshSweepCandidate(OutgoingDm candidate) async {
    final row = await _dao.getById(candidate.id);
    if (row == null ||
        row.ownerPubkey != candidate.ownerPubkey ||
        row.environment != candidate.environment) {
      return null;
    }
    return row;
  }

  void _onRetryTrigger() {
    if (_isSweeping) {
      _triggeredDuringSweep = true;
      return;
    }
    unawaited(sweep());
  }

  /// One pass over the delete-for-everyone requests that no relay has
  /// confirmed, re-driving each through [DmRepository.retryMessageDeletion].
  ///
  /// Attempt and backoff bookkeeping is in memory rather than on the row: a
  /// `direct_messages` row carries no retry columns, and the sweep only needs
  /// to avoid hammering within a session. Each session's budget is
  /// [OutgoingDmRetryConfig.maxRetries]. What survives a restart is the
  /// row's status: when the budget runs out the row is marked unconfirmed
  /// ([DmRepository.markMessageDeletionUnconfirmed]), which shows the sender
  /// a warning with Try again instead of a spinner, and every later session
  /// gives it [OutgoingDmRetryConfig.retriesOnceRanOut], as an automatic
  /// attempt that keeps the warning (#10012).
  /// `DmReactionRetryService` tracks its own deletions the same way.
  Future<
    ({
      int sent,
      int blocked,
      int unconfirmed,
      int ranOut,
      int skippedBackoff,
      int skippedExhausted,
    })
  >
  _sweepMessageDeletions() async {
    final targets = await _dmRepository.retryableMessageDeletions();
    final liveIds = {for (final t in targets) t.rumorId};
    _deletionAttempts.removeWhere((id, _) => !liveIds.contains(id));
    _deletionLastAttempt.removeWhere((id, _) => !liveIds.contains(id));
    _deletionRanOut.removeWhere((id) => !liveIds.contains(id));

    var sent = 0;
    var blocked = 0;
    var unconfirmed = 0;
    var ranOut = 0;
    var skippedBackoff = 0;
    var skippedExhausted = 0;

    for (final target in targets) {
      final attempts = _deletionAttempts[target.rumorId] ?? 0;
      if (target.retriesRanOut) _deletionRanOut.add(target.rumorId);
      final allowance = _deletionRanOut.contains(target.rumorId)
          ? _retryConfig.retriesOnceRanOut
          : _retryConfig.maxRetries;
      if (attempts >= allowance) {
        skippedExhausted++;
        // Still pending with this session's budget spent, so nothing has
        // recorded yet that its retries ran out: the mark after its last
        // attempt threw, that attempt threw itself, or a Try again's own
        // write-back did not land.
        if (!target.retriesRanOut) await _markDeletionRanOut(target.rumorId);
        continue;
      }
      final lastAttempt = _deletionLastAttempt[target.rumorId];
      if (lastAttempt != null &&
          _now().difference(lastAttempt) < _retryConfig.backoffFor(attempts)) {
        skippedBackoff++;
        continue;
      }

      _deletionAttempts[target.rumorId] = attempts + 1;
      _deletionLastAttempt[target.rumorId] = _now();

      final DmMessageDeletionOutcome outcome;
      try {
        outcome = await _dmRepository.retryMessageDeletion(
          rumorId: target.rumorId,
          automatic: true,
        );
      } on Object catch (e, stackTrace) {
        unconfirmed++;
        Log.error(
          'retryMessageDeletion threw for ${target.rumorId}: $e',
          name: 'OutgoingDmRetryService',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        unawaited(
          _crashReporting.recordError(
            e,
            stackTrace,
            reason: OutgoingDmRetryServiceReportableSites.perRowUnexpectedThrow,
          ),
        );
        continue;
      }

      switch (outcome) {
        case DmMessageDeletionOutcome.sent:
          sent++;
        case DmMessageDeletionOutcome.blocked:
          blocked++;
        case DmMessageDeletionOutcome.unconfirmed:
          unconfirmed++;
          if (attempts + 1 >= allowance) {
            _deletionRanOut.add(target.rumorId);
            // An automatic attempt leaves one already unconfirmed as it is.
            if (!target.retriesRanOut) {
              await _markDeletionRanOut(target.rumorId);
            }
            ranOut++;
          }
        case DmMessageDeletionOutcome.unavailable:
          // Nothing was attempted, so refund the budget this row just spent
          // rather than exhausting it on a state the sweep cannot influence.
          _deletionAttempts[target.rumorId] = attempts;
      }
    }

    return (
      sent: sent,
      blocked: blocked,
      unconfirmed: unconfirmed,
      ranOut: ranOut,
      skippedBackoff: skippedBackoff,
      skippedExhausted: skippedExhausted,
    );
  }

  /// This session will not attempt the deletion of [rumorId] again. Record
  /// that, so its bubble shows a warning with Try again instead of a spinner.
  ///
  /// Never throws: a throw would end the pass before the deletions after it
  /// were driven.
  Future<void> _markDeletionRanOut(String rumorId) async {
    try {
      await _dmRepository.markMessageDeletionUnconfirmed(rumorId: rumorId);
    } on Object catch (e, stackTrace) {
      Log.error(
        'could not mark deletion $rumorId unconfirmed: $e',
        name: 'OutgoingDmRetryService',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      unawaited(
        _crashReporting.recordError(
          e,
          stackTrace,
          reason: OutgoingDmRetryServiceReportableSites
              .markMessageDeletionUnconfirmed,
        ),
      );
    }
  }

  /// Runs the injected connectivity probe, defaulting to online on any error
  /// (and when no probe is wired) so a flaky probe never starves the sweep.
  Future<bool> _isOfflineSafely() async {
    final probe = _isOffline;
    if (probe == null) return false;
    try {
      return await probe();
    } on Object catch (e) {
      Log.warning(
        'offline probe failed; assuming online: $e',
        name: 'OutgoingDmRetryService',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Schedule a follow-up sweep while retryable work remains, so rows
  /// converge during an uninterrupted foreground session instead of waiting
  /// for the next background/foreground flip or connectivity change. The
  /// timer self-cancels once a pass leaves nothing to drive (every row
  /// delivered, cancelled, or terminalized at the retry cap).
  void _scheduleFollowUp({required bool workRemains}) {
    _followUpTimer?.cancel();
    _followUpTimer = null;
    if (!workRemains || !_isInitialized) return;
    _followUpTimer = Timer(_followUpSweepGap, () {
      _followUpTimer = null;
      if (!_isInitialized) return;
      unawaited(sweep());
    });
  }

  /// Arm the follow-up timer only when none is armed. Used by the
  /// repository's retryable-work nudge: unlike [_scheduleFollowUp] (which
  /// resets the deadline at the end of a sweep), a nudge must never postpone
  /// an already-armed deadline, or a steady stream of sends would starve the
  /// sweep indefinitely.
  void _armFollowUpIfIdle() {
    if (!_isInitialized || _followUpTimer != null) return;
    _followUpTimer = Timer(_followUpSweepGap, () {
      _followUpTimer = null;
      if (!_isInitialized) return;
      unawaited(sweep());
    });
  }

  /// Terminalize a pending row that has exhausted its retry budget so it
  /// leaves the pending set, stops re-driving, and stays out of
  /// `getRetryableForOwner` (which caps at `retry_count < maxRetries`).
  ///
  /// When the recipient wrap already landed (`sent`), the message WAS
  /// delivered — only the invisible self-wrap sync is outstanding. Flip
  /// ONLY the self wrap to `failed` (the row then reads as sent/failed,
  /// which renders delivered-looking via the existing State A surface).
  /// Flipping the recipient wrap too would misrender a delivered message
  /// as a red "Not delivered" bubble and let Resend republish it — the
  /// same reason [_surfaceOfflinePendingRows] leaves already-`sent`
  /// recipient wraps untouched. Rows whose recipient wrap is still
  /// pending/failed terminalize both wraps.
  ///
  /// A group member a fallback-pool relay holds a wrap of (#10012) is first
  /// offered to [DmRepository.stopHeldMemberDelivery]: when the message is
  /// stored for the members who have it, the member is stopped instead, and
  /// the bubble reads "Not sent to everyone". A row the repository keeps is
  /// terminalized as below, and so, after a report, is one whose stop threw
  /// unexpectedly. One it is not ready for, or that went missing, is left as
  /// it is.
  ///
  /// Swallows DAO errors — a failed mark just means the row is
  /// re-evaluated next sweep and terminalized then.
  Future<_HeldMemberStop> _markInterruptedExhausted(OutgoingDm row) async {
    if (row.recipientWrapStatus == OutgoingWrapStatus.pending &&
        row.recipientWrapEventId != null) {
      final stop = await _stopHeldMember(row);
      if (stop != _HeldMemberStop.kept) return stop;
    }
    if (row.recipientWrapStatus == OutgoingWrapStatus.sent) {
      try {
        await _dao.markSelfWrapStatus(
          id: row.id,
          status: OutgoingWrapStatus.failed,
          lastError: 'Exhausted retries without self-wrap confirmation',
        );
      } on Object catch (e) {
        Log.warning(
          'failed to terminalize self wrap for exhausted row ${row.id}: $e',
          name: 'OutgoingDmRetryService',
          category: LogCategory.system,
        );
      }
      return _HeldMemberStop.kept;
    }
    await _terminalizeRow(
      row.id,
      error: 'Exhausted retries without recipient confirmation',
    );
    return _HeldMemberStop.kept;
  }

  /// Stops the held group members already failed with their retry budget
  /// spent, which the failed arm no longer re-drives: rows exhausted before
  /// held members were stopped, or after a Resend whose retries ran out
  /// (#10012). Returns how many were stopped, and whether the repository was
  /// not ready, which ends the arm as it does the others.
  Future<({int stopped, bool notReady})> _stopExhaustedHeldMembers() async {
    final rows = await _dao.getExhaustedHeldForOwner(
      ownerPubkey: _userPubkey,
      maxRetries: _retryConfig.maxRetries,
      environment: _environment,
    );
    var stopped = 0;
    for (final row in rows) {
      final stop = await _stopHeldMember(row);
      if (stop == _HeldMemberStop.notReady) {
        return (stopped: stopped, notReady: true);
      }
      if (stop == _HeldMemberStop.stopped) stopped++;
    }
    return (stopped: stopped, notReady: false);
  }

  /// [DmRepository.stopHeldMemberDelivery] for [row], with the error policy
  /// of the other arms. Never throws. A 1:1 row is kept without asking: it
  /// keeps "Failed to send". A [StateError] means the repository is not ready
  /// and an [ArgumentError] that the row went missing or is not ours: both
  /// are logged and left alone, unreported. Anything else is logged and
  /// reported, and reads as kept, so the row gets the status it would have
  /// had (#10012).
  Future<_HeldMemberStop> _stopHeldMember(OutgoingDm row) async {
    final rowId = row.id;
    // The conversation of a 1:1 row is the pair of its owner and recipient.
    final pair = [row.ownerPubkey, row.recipientPubkey];
    if (row.conversationId == DmRepository.computeConversationId(pair)) {
      return _HeldMemberStop.kept;
    }
    try {
      return await _dmRepository.stopHeldMemberDelivery(
            rumorId: rowId,
            maxRetries: _retryConfig.maxRetries,
          )
          ? _HeldMemberStop.stopped
          : _HeldMemberStop.kept;
    } on Object catch (e, stackTrace) {
      // StateError and ArgumentError are part of stopHeldMemberDelivery's
      // documented contract, as for the recovery calls of the other arms.
      if (e is StateError) {
        Log.warning(
          'repo not ready to stop held member $rowId; aborting: $e',
          name: 'OutgoingDmRetryService',
          category: LogCategory.system,
        );
        return _HeldMemberStop.notReady;
      }
      if (e is ArgumentError) {
        Log.warning(
          'skipping held member $rowId: $e',
          name: 'OutgoingDmRetryService',
          category: LogCategory.system,
        );
        return _HeldMemberStop.skipped;
      }
      Log.error(
        'could not stop held member delivery $rowId: $e',
        name: 'OutgoingDmRetryService',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      unawaited(
        _crashReporting.recordError(
          e,
          stackTrace,
          reason: OutgoingDmRetryServiceReportableSites.stopHeldMemberDelivery,
        ),
      );
      return _HeldMemberStop.kept;
    }
  }

  /// Offline pass: no publish can succeed, so instead of leaving the queue
  /// untouched, surface the rows the user would otherwise misread as
  /// delivered. A still-`pending` recipient wrap renders as a plain sent
  /// bubble — no indicator, no tap affordance — so while the device is
  /// offline an unconfirmed send is indistinguishable from a delivered one
  /// and unreachable from the UI (#6046 "resend swallows the failed
  /// message"). Flip aged pending rows to `failed` (red "Not delivered",
  /// tappable, re-driven by the reconnect sweep) WITHOUT charging the retry
  /// budget — no publish attempt was made. The min-age guard keeps a
  /// legitimately in-flight `sendMessage` row out of this pass; its own
  /// offline fail-fast marks it failed within the publish window anyway.
  /// Rows whose recipient wrap already landed are left alone — the message
  /// was delivered; only the invisible self-wrap sync is outstanding. So are
  /// rows that still keep a wrap an attempt wrote to a relay that never
  /// answered: the relay may hold it, and the retry once the network returns
  /// sends it again and settles the row either way (#8441).
  ///
  /// Returns whether unfinished work remains: pending rows still younger
  /// than the min-age guard (they need a later pass to flip), or a failed
  /// fetch (state unknown — retry later). Drives the offline follow-up
  /// scheduling in [sweep].
  Future<bool> _surfaceOfflinePendingRows() async {
    var flipped = 0;
    var youngRemaining = 0;
    var awaitingAnswer = 0;
    try {
      final pending = await _dao.getStillPendingForOwner(
        _userPubkey,
        environment: _environment,
      );
      for (final row in pending) {
        if (row.recipientWrapStatus != OutgoingWrapStatus.pending) continue;
        // An attempt wrote this row's wrap to a relay that never answered,
        // and a relay can store a wrap without its OK reaching us. It stays
        // pending until a retry hears an answer once the network is back
        // (#8441).
        if (row.unconfirmedRecipientWrapJson != null) {
          awaitingAnswer++;
          continue;
        }
        final age = _now().difference(row.queuedAt);
        if (age < _interruptedMinAge) {
          youngRemaining++;
          continue;
        }
        await _terminalizeRow(
          row.id,
          error: outgoingDmOfflineError,
        );
        flipped++;
      }
    } on Object catch (e) {
      Log.warning(
        'offline pending-row surfacing failed: $e',
        name: 'OutgoingDmRetryService',
        category: LogCategory.system,
      );
      return true;
    }
    Log.debug(
      'device offline, skipping sweep pass '
      '(unconfirmed rows surfaced as failed: $flipped, '
      'still too young: $youngRemaining, '
      'awaiting a relay answer: $awaitingAnswer)',
      name: 'OutgoingDmRetryService',
      category: LogCategory.system,
    );
    return youngRemaining > 0;
  }

  /// Mark both wraps of [rumorId] `failed` with [error]. Swallows DAO
  /// errors — a failed mark just means the row is re-evaluated on a later
  /// pass and terminalized then.
  Future<void> _terminalizeRow(String rumorId, {required String error}) async {
    try {
      await _dao.markRecipientWrapStatus(
        id: rumorId,
        status: OutgoingWrapStatus.failed,
        lastError: error,
      );
      await _dao.markSelfWrapStatus(
        id: rumorId,
        status: OutgoingWrapStatus.failed,
        lastError: error,
      );
    } on Object catch (e) {
      Log.warning(
        'failed to terminalize row $rumorId: $e',
        name: 'OutgoingDmRetryService',
        category: LogCategory.system,
      );
    }
  }
}
