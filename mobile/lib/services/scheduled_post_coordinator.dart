// ABOUTME: Drives the scheduled-post outbox for one account (#3538): hands
// ABOUTME: posts to the relay, mirrors its verdicts, publishes what the relay
// ABOUTME: did not, and runs the confirmed-publish side effects.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:meta/meta.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/repositories/scheduled_posts_repository.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/schedule_api_client.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart';
import 'package:openvine/services/video_publish/scheduled_event_restamper.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/utils/async_utils.dart';
import 'package:openvine/utils/collaborator_tags.dart';
import 'package:openvine/utils/proofmode_publishing_helpers.dart';
import 'package:unified_logger/unified_logger.dart';

/// Signs an unsigned event body. Bound to `AuthService.createAndSignEvent`.
typedef ScheduledEventSigner = Future<Event?> Function({
  required int kind,
  required String content,
  List<List<String>>? tags,
  int? createdAt,
  bool allowUserInteraction,
});

/// Broadcasts an already-signed event. Bound to
/// `VideoEventPublisher.broadcastScheduledEvent`, which keeps a post the relay
/// already published, under this id or an earlier one, from being sent twice.
typedef ScheduledEventBroadcaster = Future<EventPublishOutcome> Function(
  Event event, {
  bool isRetry,
});

/// Side effects of a confirmed publish. Bound to
/// `VideoEventPublisher.recordScheduledPublish`.
typedef ScheduledPublishRecorder = Future<void> Function(
  Event event, {
  String? uploadId,
});

/// Adds a scheduled [event] that went live to the series it was signed into,
/// if any. Bound to `PublishedSeriesEpisode.appendScheduled`.
///
/// Must be safe to repeat for the same event: it runs before the outbox row
/// is claimed, so a crash in between runs it again on the next sweep, as does
/// [SeriesEpisodeOutcome.retryLater].
typedef ScheduledSeriesEpisodeAppender = Future<SeriesEpisodeOutcome> Function(
  Event event,
);

/// Shared by the old and new ids while a sweep re-dates a local post.
/// Waiters still need the surviving id if the broadcast fails.
final class _DueBroadcast {
  _DueBroadcast(this.eventId, {required this.mayBeHeld});

  String eventId;
  final bool mayBeHeld;
  // Even a scheduled row has an asynchronous read before dispatch.
  // After dispatch a withdrawal may need to race the relay's publication.
  bool dispatched = false;
  bool get canWithdrawNow => mayBeHeld && dispatched;
  final done = Completer<bool>();
  Future<bool> get published => done.future;
}

/// Outcome of a user action on a scheduled post.
enum ScheduledPostActionOutcome {
  /// The action took effect.
  done,

  /// The relay had already published the post; it is live now.
  alreadyPublished,

  /// The relay gave no verdict: it could not be reached, or its answer was
  /// lost and a DELETE may have landed. The row is unchanged, and a cancel's
  /// withdrawal is retried by later sweeps.
  unavailable,

  /// The action did not take effect: signing failed, the account changed,
  /// the row is gone or was withdrawn meanwhile, or the relay's answer could
  /// not settle it.
  failed,
}

/// One account's scheduled posts, from hand-off to publish.
///
/// Lifecycle mirrors `ReportRetryService`: a sweep runs on foreground, on
/// reconnect, after every outbox write, and from one held timer armed to the
/// next moment a row needs attention. A sweep (1) finishes rows an earlier
/// sweep settled but never followed up, (2) hands pending rows to the
/// relay — or publishes them directly when their time is too close for the
/// relay to accept — (3) mirrors the relay's queue state, (4) publishes held
/// posts the relay is late on, and (5) runs the confirmed-publish side
/// effects for anything that went live. It does not submit, broadcast or
/// park a row a user action is working on; a post the relay reports live
/// is still finalized, once.
///
/// Owner-scoped: every step re-checks that the signed-in account still owns
/// the outbox, so an account switch mid-sweep publishes nothing for the
/// previous account.
class ScheduledPostCoordinator {
  ScheduledPostCoordinator({
    required ScheduledPostsRepository repository,
    required ScheduledEventBroadcaster broadcast,
    required ScheduledPublishRecorder recordPublish,
    required ScheduledEventSigner sign,
    required DraftStorageService draftService,
    required Stream<bool> appForegroundStream,
    required String Function() currentPubkey,
    CollaboratorInviteService? collaboratorInviteService,
    ScheduledSeriesEpisodeAppender? appendToSeries,
    Stream<void>? retryTriggerStream,
    Stream<void>? outboxChangedStream,
    Duration syncInterval = const Duration(minutes: 5),
    Duration minTimerDelay = const Duration(seconds: 5),
    Duration maxTimerDelay = const Duration(hours: 1),
    DateTime Function() now = DateTime.now,
  }) : _repository = repository,
       _broadcast = broadcast,
       _recordPublish = recordPublish,
       _sign = sign,
       _draftService = draftService,
       _appForegroundStream = appForegroundStream,
       _currentPubkey = currentPubkey,
       _inviteService = collaboratorInviteService,
       _appendToSeries = appendToSeries,
       _retryTriggerStream = retryTriggerStream,
       _outboxChangedStream = outboxChangedStream,
       _syncInterval = syncInterval,
       _minTimerDelay = minTimerDelay,
       _maxTimerDelay = maxTimerDelay,
       _now = now;

  final ScheduledPostsRepository _repository;
  final ScheduledEventBroadcaster _broadcast;
  final ScheduledPublishRecorder _recordPublish;
  final ScheduledEventSigner _sign;
  final DraftStorageService _draftService;
  final Stream<bool> _appForegroundStream;
  final String Function() _currentPubkey;
  final CollaboratorInviteService? _inviteService;
  final ScheduledSeriesEpisodeAppender? _appendToSeries;
  final Stream<void>? _retryTriggerStream;
  final Stream<void>? _outboxChangedStream;
  final Duration _syncInterval;
  final Duration _minTimerDelay;

  /// Web's `setTimeout` overflows past ~24.8 days and fires at once; a post
  /// 90 days out is re-armed from a shorter timer instead.
  final Duration _maxTimerDelay;
  final DateTime Function() _now;

  StreamSubscription<bool>? _foregroundSubscription;
  StreamSubscription<void>? _retrySubscription;
  StreamSubscription<void>? _outboxSubscription;
  Timer? _timer;
  Duration? _armedDelay;
  bool _isInitialized = false;
  bool _isSweeping = false;
  bool _foreground = true;
  bool _disposed = false;
  bool _sweepAgain = false;
  bool _forceNext = false;
  DateTime? _lastSyncAt;

  /// When the list was last asked for, answered or not. The periodic sync is
  /// paced from this, so a list that keeps failing is not re-asked on every
  /// timer tick.
  DateTime? _lastSyncAttemptAt;

  /// Rows a user action is working on. A sweep does not submit, broadcast
  /// or park them, so the two never send the same row twice. A relay sync
  /// can still finalize one; [_finalizing] keeps that to once.
  final Set<String> _acting = <String>{};

  // A sync can see the withdrawal of a row a user action is holding. Its
  // follow-up waits until the action ends; _whileHolding then finishes it,
  // unless the action already retired the row.
  final _deferredWithdrawals = <String>{};

  /// Live posts whose series append is still to be retried. Their rows are no
  /// longer pending, so they are what keeps the timer armed for them.
  final Set<String> _awaitingSeries = <String>{};
  List<ScheduledPostServerEntry> _serverOnly = const [];
  final _serverOnlyChanges = StreamController<void>.broadcast();

  static const _logName = 'ScheduledPostCoordinator';

  bool get isInitialized => _isInitialized;

  @visibleForTesting
  bool get isSweeping => _isSweeping;

  @visibleForTesting
  bool get hasTimer => _timer != null;

  @visibleForTesting
  Duration? get armedDelay => _armedDelay;

  String get ownerPubkey => _repository.ownerPubkey;

  /// Posts the relay holds for this account that were scheduled from another
  /// device, as of the last sync. They can only be withdrawn from here.
  List<ScheduledPostServerEntry> get serverOnlyPosts => _serverOnly;

  /// Fires when [serverOnlyPosts] changes.
  Stream<void> get serverOnlyChanges => _serverOnlyChanges.stream;

  bool get _ownsOutbox => _currentPubkey() == ownerPubkey;

  Future<void> initialize() async {
    if (_isInitialized || _disposed) return;
    _isInitialized = true;
    // Coming back or reconnecting is when an unconfirmed broadcast most
    // likely goes through, so neither waits out its backoff.
    _foregroundSubscription = _appForegroundStream.listen((foreground) {
      // The provider replays the current state on subscribe; only a change
      // is a return, and the sweep below already covers startup.
      if (foreground == _foreground) return;
      _foreground = foreground;
      if (foreground) {
        _repository.resetClientPublishBackoff();
        unawaited(sweep(force: true));
      } else {
        _timer?.cancel();
        _timer = null;
      }
    });
    _retrySubscription = _retryTriggerStream?.listen((_) {
      if (!_foreground) return;
      _repository.resetClientPublishBackoff();
      unawaited(sweep(force: true));
    });
    _outboxSubscription = _outboxChangedStream?.listen(
      (_) => unawaited(sweep()),
    );
    unawaited(sweep(force: true));
  }

  Future<void> dispose() async {
    _disposed = true;
    _isInitialized = false;
    _timer?.cancel();
    _timer = null;
    await _foregroundSubscription?.cancel();
    await _retrySubscription?.cancel();
    await _outboxSubscription?.cancel();
    await _serverOnlyChanges.close();
  }

  /// Runs one pass over the outbox. [force] also refreshes the relay's view
  /// regardless of how recently it was synced.
  Future<void> sweep({bool force = false}) async {
    if (_disposed || !_foreground) return;
    if (_isSweeping) {
      _sweepAgain = true;
      _forceNext |= force;
      return;
    }
    _isSweeping = true;
    _timer?.cancel();
    _timer = null;
    try {
      if (_ownsOutbox) await _sweepOnce(force: force);
    } on AsyncCancelledException {
      // Disposed mid-publish: teardown, not a failed sweep.
    } catch (e, stackTrace) {
      Log.warning(
        'Scheduled-post sweep failed; rows are retained: $e',
        name: _logName,
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
    } finally {
      _isSweeping = false;
      if (_sweepAgain && !_disposed && _foreground) {
        final forceNext = _forceNext;
        _sweepAgain = false;
        _forceNext = false;
        unawaited(sweep(force: forceNext));
      } else {
        await _scheduleNext();
      }
    }
  }

  Future<void> _sweepOnce({required bool force}) async {
    final now = _now();
    // An action during this sweep already tried its DELETE. Only retry
    // earlier withdrawals, and only if the sync did not settle them.
    final withdrawals = _withdrawing.toList();
    await _finalizeSettled();
    if (_stop) return;
    var pending = await _repository.pending();
    // A forced sweep syncs even with nothing local, so posts scheduled from
    // another device show up.
    // An interrupted handoff can leave the only withdrawal on a failed
    // legacy row. Failed rows are absent from pending().
    if (pending.isEmpty &&
        _serverOnly.isEmpty &&
        withdrawals.isEmpty &&
        !force) {
      return;
    }

    for (final post in pending) {
      if (_stop) return;
      if (post.status != ScheduledPostStatus.pendingSubmit) continue;
      if (_acting.contains(post.eventId)) continue;
      // A lost submission response can leave a relay withdrawal pending
      // even though the row still says pendingSubmit.
      if (_withdrawing.contains(post.eventId)) continue;
      if (_repository.shouldPublishDirectly(post, now)) {
        if (!_repository.isClientPublishBackingOff(post, now)) {
          await _publishDuePost(post);
        }
      } else if (_repository.isSubmitDue(post, now)) {
        await _handOff(post);
      }
    }
    if (_stop) return;

    pending = await _repository.pending();
    if (_stop) return;
    final syncDue =
        _lastSyncAt == null ||
        !now.isBefore(_lastSyncAt!.add(_syncInterval)) ||
        _repository.dueForClientPublish(pending, now).isNotEmpty;
    if (force ||
        (syncDue &&
            (pending.isNotEmpty ||
                _serverOnly.isNotEmpty ||
                withdrawals.isNotEmpty))) {
      _lastSyncAttemptAt = now;
      final sync = await _repository.syncFromServer();
      if (sync.succeeded) {
        _lastSyncAt = now;
        _publishServerOnly(sync.serverOnly);
      }
      if (_stop) return;
      for (final post in sync.published) {
        await _finalizePublished(post.eventId);
      }
      for (final post in sync.cancelled) {
        await _onSyncedWithdrawal(post);
      }
      pending = await _repository.pending();
    }
    if (_stop) return;

    if (withdrawals.isNotEmpty) {
      for (final eventId in withdrawals) {
        if (_stop) return;
        if (!_withdrawing.contains(eventId) || _acting.contains(eventId)) {
          continue;
        }
        await cancel(eventId);
      }
      if (_stop) return;
      // A withdrawal that landed deletes its row, and the list read above
      // still holds it: re-read before deciding what to broadcast.
      pending = await _repository.pending();
    }
    if (_stop) return;
    for (final post in _repository.dueForClientPublish(pending, _now())) {
      if (_stop) return;
      if (_acting.contains(post.eventId)) continue;
      if (_withdrawing.contains(post.eventId)) continue;
      await _publishDuePost(post);
    }
  }

  // A Library action arriving during a local replacement must follow the
  // winning ID. No relay withdrawal is needed for this kind of replacement.
  final _replacements = <String, Completer<String>>{};

  /// Clean an old proof only while the relay cannot hold the original.
  /// A refused signature leaves the original eligible for the same handoff.
  Future<ScheduledPostActionOutcome> _handOff(ScheduledPost post) async {
    final retry = post.status == ScheduledPostStatus.failed;
    final id = post.eventId;
    final possiblyHeld = _repository.mayBeHeldByRelay(post);
    if (retry && possiblyHeld) {
      if (_actionAbandoned) return ScheduledPostActionOutcome.failed;
      return _outcomeOfHandOff(await _repository.submit(id, retryFailed: true));
    }
    if (!possiblyHeld && _hasPgpProof(post)) {
      final signed = await _resign(
        post,
        createdAt: post.publishAt,
        allowUserInteraction: false,
      );
      // Give the creator priority over a sweep paused in the signer.
      if (_actionAbandoned || (!retry && (_stop || _acting.contains(id)))) {
        return ScheduledPostActionOutcome.failed;
      }
      if (signed != null && signed.id != id) {
        final replacement = await _replaceForHandOff(post, signed);
        if (replacement == null ||
            _actionAbandoned ||
            (!retry &&
                (_stop ||
                    _acting.contains(id) ||
                    _acting.contains(replacement.eventId)))) {
          return ScheduledPostActionOutcome.failed;
        }
        return _submitIfInTime(replacement);
      }
    }
    if (retry && !await _repository.requeue(id)) {
      return ScheduledPostActionOutcome.failed;
    }
    if (_actionAbandoned) return ScheduledPostActionOutcome.failed;
    return _submitIfInTime(
      retry ? post.copyWith(status: ScheduledPostStatus.pendingSubmit) : post,
    );
  }

  Future<ScheduledPostActionOutcome> _submitIfInTime(ScheduledPost post) async {
    // Signing or writing the row may have used up the relay's lead time.
    // Leave it pending for the direct-publish sweep, which wakes on writes
    // and also checks for overdue rows at the end of this pass.
    if (_repository.shouldPublishDirectly(post, _now())) {
      return ScheduledPostActionOutcome.done;
    }
    return _outcomeOfHandOff(await _repository.submit(post.eventId));
  }

  Future<ScheduledPost?> _replaceForHandOff(
    ScheduledPost post,
    Event signed,
  ) async {
    final id = post.eventId;
    if (_replacements.containsKey(id)) return null;
    final settled = Completer<String>();
    _replacements[id] = settled;
    var survivingId = id;
    try {
      final replacement = await _repository.replaceLocal(post, signed);
      if (replacement != null) survivingId = replacement.eventId;
      return replacement;
    } finally {
      _replacements.remove(id);
      settled.complete(survivingId);
    }
  }

  static bool _hasPgpProof(ScheduledPost post) =>
      hasPgpProof(ScheduledPostsRepository.decodeEvent(post).tags);

  /// Finishes rows a relay verdict or a publish already settled whose
  /// follow-up never ran: the sweep that wrote them stopped (backgrounded,
  /// disposed, account switched), the app died in between, or a live post
  /// could not join its series yet. Nothing else reads a terminal row again,
  /// and every follow-up that runs before the row is claimed is safe to
  /// repeat; the collaborator invites, which are not, run after.
  Future<void> _finalizeSettled() async {
    for (final post in await _repository.list()) {
      if (_stop) return;
      if (_acting.contains(post.eventId)) continue;
      switch (post.status) {
        case ScheduledPostStatus.published:
          await _finalizePublished(post.eventId);
        case ScheduledPostStatus.cancelled:
          await _finalizeCancelled(post);
        case ScheduledPostStatus.pendingSubmit:
        case ScheduledPostStatus.scheduled:
        case ScheduledPostStatus.failed:
          break;
      }
    }
  }

  bool get _stop => _disposed || !_foreground || !_ownsOutbox;

  /// What stops a user action once it has started. Leaving the foreground
  /// does not: a move that has already withdrawn its post still owes the
  /// replacement, and the app goes inactive under a notification shade.
  bool get _actionAbandoned => _disposed || !_ownsOutbox;

  void _publishServerOnly(List<ScheduledPostServerEntry> entries) {
    final ids = {for (final e in entries) e.eventId};
    final previous = {for (final e in _serverOnly) e.eventId};
    _serverOnly = entries;
    if (ids.length != previous.length || !ids.containsAll(previous)) {
      if (!_serverOnlyChanges.isClosed) _serverOnlyChanges.add(null);
    }
  }

  /// Withdraws a post scheduled from another device.
  Future<ScheduledPostActionOutcome> cancelRemote(String eventId) async {
    if (!_ownsOutbox) return ScheduledPostActionOutcome.failed;
    final outcome = await _repository.cancelRemote(eventId);
    if (outcome == ScheduledPostCancelOutcome.cancelled ||
        outcome == ScheduledPostCancelOutcome.alreadyPublished) {
      _publishServerOnly([
        for (final entry in _serverOnly)
          if (entry.eventId != eventId) entry,
      ]);
    }
    return switch (outcome) {
      ScheduledPostCancelOutcome.cancelled => ScheduledPostActionOutcome.done,
      ScheduledPostCancelOutcome.alreadyPublished =>
        ScheduledPostActionOutcome.alreadyPublished,
      ScheduledPostCancelOutcome.unavailable =>
        ScheduledPostActionOutcome.unavailable,
      ScheduledPostCancelOutcome.failure => ScheduledPostActionOutcome.failed,
    };
  }

  /// Holds a sweep's broadcast across planning and any change of event id.
  /// A Library action may arrive after the sweep checked [_acting]. Keep
  /// its answer available even if success retires the row before it resumes.
  final _broadcasts = <String, _DueBroadcast>{};

  Future<void> _publishDuePost(ScheduledPost post) async {
    final broadcast = _DueBroadcast(
      post.eventId,
      mayBeHeld: _repository.mayBeHeldByRelay(post),
    );
    _broadcasts[post.eventId] = broadcast;
    var published = false;
    try {
      // The snapshot can predate an action that has already finished.
      final current = await _repository.getById(post.eventId);
      if (_stop || current == null || current.status != post.status) return;
      published = await _publishHeldPost(
        current,
        onRedate: (id) {
          broadcast.eventId = id;
          _broadcasts[id] = broadcast;
        },
      );
    } finally {
      _broadcasts.removeWhere((_, result) => result == broadcast);
      broadcast.done.complete(published);
    }
  }

  /// Broadcasts a held [post] from this device. A transient failure leaves
  /// the row for the next sweep; the relay may still publish it meanwhile.
  Future<bool> _publishHeldPost(
    ScheduledPost post, {
    void Function(String)? onRedate,
  }) async {
    var row = post;
    // A row that was never handed off is broadcast from here up to
    // directPublishLead before its time, and it carries created_at ==
    // publishAt. The relay refuses an event more than 60 s ahead of its own
    // clock, so that first attempt is thrown away for nothing. Re-date it to
    // now — there is no relay hold to withdraw, this device owns the only
    // copy, so the new id simply replaces the row.
    //
    // A row the relay already holds is left exactly as it is: its id is what
    // the relay would publish, and broadcasting a differently-dated copy
    // would put the same video out twice.
    if (post.status == ScheduledPostStatus.pendingSubmit) {
      final plan = await _planImmediateBroadcast(post);
      if (_stop || plan == null) return false;
      if (plan.post.status == ScheduledPostStatus.published) return true;
      final ready = plan.redate
          ? await _redateForImmediateBroadcast(plan.post, onRedate)
          : plan.post;
      if (ready == null) return false;
      row = ready;
    }
    if (_stop) return false;
    final broadcast = _broadcasts[row.eventId];
    if (broadcast != null) {
      // A Library action can arrive during the read, relay sync or signing.
      // It holds either ID until this sweep settles. Let it act on the
      // surviving row before sending anything from this device.
      if (_acting.contains(post.eventId) || _acting.contains(row.eventId)) {
        return false;
      }
      broadcast.dispatched = true;
    }
    final event = ScheduledPostsRepository.decodeEvent(row);
    final EventPublishOutcome outcome;
    try {
      _repository.recordClientPublishStarted(row.eventId);
      outcome = await _broadcast(event, isRetry: true);
    } on AccountRestrictedPublishException catch (e) {
      return _failRestricted(row, e.reason);
    }
    if (outcome != EventPublishOutcome.published) {
      _repository.recordClientPublishFailure(row.eventId);
      Log.info(
        'Scheduled event ${row.eventId} not published yet; will retry',
        name: _logName,
        category: LogCategory.video,
      );
      return false;
    }
    if (_disposed) return true;
    if (await _repository.markPublished(row.eventId)) {
      await _finalizePublished(row.eventId);
    }
    return true;
  }

  /// Ends [post] as failed with the [reason] the relay gave for refusing the
  /// account. Returns whether the post turned out to be live instead.
  ///
  /// A failed row is cancelled without a DELETE, so one the relay may still
  /// hold is withdrawn first. Until the relay confirms that, the row stays
  /// withdrawable and is tried again after a backoff.
  Future<bool> _failRestricted(ScheduledPost post, String reason) async {
    final eventId = post.eventId;
    if (_repository.mayBeHeldByRelay(post)) {
      // The relay refuses a post it holds for the same reason, and the next
      // sync reports that. A Library action waiting on this broadcast
      // withdraws the post itself.
      if (post.status == ScheduledPostStatus.scheduled ||
          (_broadcasts.containsKey(eventId) && _acting.contains(eventId))) {
        _repository.recordClientPublishFailure(eventId);
        return false;
      }
      final withdrawn = await _repository.cancelRemote(
        eventId,
        stillOwner: () => _ownsOutbox,
      );
      if (_actionAbandoned) return false;
      switch (withdrawn) {
        case ScheduledPostCancelOutcome.cancelled:
          break;
        case ScheduledPostCancelOutcome.alreadyPublished:
          if (await _repository.markPublished(eventId)) {
            await _finalizePublished(eventId);
          }
          return true;
        case ScheduledPostCancelOutcome.unavailable:
        case ScheduledPostCancelOutcome.failure:
          _repository.recordClientPublishFailure(eventId);
          return false;
      }
    }
    await _repository.markFailed(eventId, reason);
    return false;
  }

  /// A POST the client recorded as a failure may still have been queued.
  /// Re-signing that row mints a second id the relay will also publish.
  static const _relayFutureDrift = Duration(seconds: 60);

  /// Whether [post] may be broadcast, and whether it must be re-dated first.
  ///
  /// A row the relay cannot hold can be re-dated: it was never submitted, or
  /// every attempt is known to have missed the queue. Any other row is
  /// listed first. If the relay holds it, the caller leaves that id alone.
  /// If the list cannot be read, the original id is broadcast only inside
  /// the relay's drift window.
  Future<({ScheduledPost post, bool redate})?> _planImmediateBroadcast(
    ScheduledPost post,
  ) async {
    if (!_repository.mayBeHeldByRelay(post)) {
      return (post: post, redate: true);
    }
    _lastSyncAttemptAt = _now();
    final sync = await _repository.syncFromServer();
    if (_stop) return null;
    if (!sync.succeeded) {
      if (post.publishAtUtc.difference(_now()) > _relayFutureDrift) {
        return null;
      }
      return (post: post, redate: false);
    }
    _lastSyncAt = _now();
    _publishServerOnly(sync.serverOnly);
    for (final published in sync.published) {
      await _finalizePublished(published.eventId);
    }
    if (_stop) return null;
    for (final cancelled in sync.cancelled) {
      await _onSyncedWithdrawal(cancelled);
    }
    if (_stop) return null;
    // Finalization can retire the row. Keep the relay verdict for actions
    // waiting on this sweep even when there is no local copy to read.
    for (final published in sync.published) {
      if (published.eventId == post.eventId) {
        return (post: published, redate: false);
      }
    }
    final fresh = await _repository.getById(post.eventId);
    if (fresh == null || fresh.status != ScheduledPostStatus.pendingSubmit) {
      return null;
    }
    // A successful list that omits the id is not proof the relay missed it.
    // Absence is eventually consistent and capped, so re-dating would mint
    // a second event the relay can still publish.
    if (fresh.publishAtUtc.difference(_now()) > _relayFutureDrift) {
      return null;
    }
    return (post: fresh, redate: false);
  }

  /// Replaces a never-handed-off row with one dated now, so the broadcast
  /// below it is inside the relay's drift window. A row already due keeps its
  /// time, and is replaced only to drop the PGP proof of an earlier app
  /// version. Keep the original if signing fails. A stale snapshot must
  /// stop the broadcast altogether.
  Future<ScheduledPost?> _redateForImmediateBroadcast(
    ScheduledPost post,
    void Function(String)? onRedate,
  ) async {
    final now = _now().toUtc().millisecondsSinceEpoch ~/ 1000;
    final isDue = post.publishAt <= now;
    if (isDue && !_hasPgpProof(post)) return post;
    final signed = await _resign(
      post,
      createdAt: isDue ? post.publishAt : now,
      allowUserInteraction: onRedate == null,
    );
    if (_stop) return null;
    if (signed == null || signed.id == post.eventId) return post;
    final replacement = await _repository.replaceLocal(post, signed);
    if (replacement != null) onRedate?.call(replacement.eventId);
    return replacement;
  }

  // A relay sync and a withdrawal can both learn of the same publication.
  // Only one may claim the row and send the collaborator invites.
  final _finalizing = <String>{};

  Future<void> _finalizePublished(String eventId) async {
    if (!_finalizing.add(eventId)) return;
    try {
      // Re-read: the other path may already have retired the row or marked
      // it for the series retry alone.
      final current = await _repository.getById(eventId);
      if (_actionAbandoned ||
          current == null ||
          current.status != ScheduledPostStatus.published) {
        return;
      }
      await _finishPublished(current);
    } finally {
      _finalizing.remove(eventId);
    }
  }

  /// The post is live: echo it locally, add it to its series and send the
  /// collaborator invites that waited for it, and retire the draft copy and
  /// the outbox row.
  ///
  /// Leaves the row for its owner's next sweep when the account switched or
  /// the coordinator was disposed before the claim: the series is the
  /// owner's, and only their session can change it.
  Future<void> _finishPublished(ScheduledPost post) async {
    _withdrawing.remove(post.eventId);
    final event = ScheduledPostsRepository.decodeEvent(post);
    if (_repository.isAwaitingSeries(post)) {
      return _retrySeriesAppend(post, event);
    }
    try {
      await _recordPublish(event, uploadId: post.uploadId);
    } catch (e, stackTrace) {
      Log.warning(
        'Local echo of scheduled event ${post.eventId} failed: $e',
        name: _logName,
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
    }
    await _deleteDraft(post.draftId);
    if (_actionAbandoned) return;
    // Before the claim: adding an episode its series already holds changes
    // nothing, and a crash after the claim would lose it for good.
    final series = await _addToSeries(post, event);
    if (_actionAbandoned) return;
    // Claim the row before the one follow-up that is not safe to repeat.
    // _finalizeSettled re-runs every published row each sweep, so an invite
    // sent before the claim goes out again whenever the app dies in
    // between — as duplicate DMs to a collaborator, with nothing to dedupe
    // them. Losing them to a crash after the claim is what an immediate
    // publish already does.
    switch (series) {
      case SeriesEpisodeOutcome.settled:
        await _repository.delete(post.eventId);
      case SeriesEpisodeOutcome.retryLater:
        await _repository.markAwaitingSeries(post.eventId);
        _awaitingSeries.add(post.eventId);
    }
    await _sendCollaboratorInvites(event);
    Log.info(
      'Scheduled event ${post.eventId} is live',
      name: _logName,
      category: LogCategory.video,
    );
  }

  /// Adds the live [post] to its series, unless an earlier episode has yet to
  /// join the same one: episodes go to the end, so adding this one first would
  /// swap the two for good.
  Future<SeriesEpisodeOutcome> _addToSeries(
    ScheduledPost post,
    Event event,
  ) async {
    final append = _appendToSeries;
    if (append == null) return SeriesEpisodeOutcome.settled;
    if (await _isEarlierEpisodeOutstanding(post, event) || _actionAbandoned) {
      return SeriesEpisodeOutcome.retryLater;
    }
    return append(event);
  }

  /// Whether a post due before [post] still has to join the series of
  /// [event]. Its row stays until it has, also after a restart. One still
  /// pending counts too: the relay may have sent it out already, which only
  /// the next sync tells.
  Future<bool> _isEarlierEpisodeOutstanding(
    ScheduledPost post,
    Event event,
  ) async {
    final series = PublishedSeriesEpisode.seriesOf(event);
    if (series == null) return false;
    final posts = await _repository.list();
    return posts.any(
      (other) =>
          (other.isPending || other.status == ScheduledPostStatus.published) &&
          other.publishAt < post.publishAt &&
          PublishedSeriesEpisode.seriesOf(
                ScheduledPostsRepository.decodeEvent(other),
              ) ==
              series,
    );
  }

  /// Tries again to add the live [post] to its series, the one follow-up an
  /// earlier pass could not finish, and retires its row once that is settled.
  Future<void> _retrySeriesAppend(ScheduledPost post, Event event) async {
    if (_actionAbandoned) return;
    final series = await _addToSeries(post, event);
    if (_actionAbandoned) return;
    switch (series) {
      case SeriesEpisodeOutcome.settled:
        _awaitingSeries.remove(post.eventId);
        await _repository.delete(post.eventId);
      case SeriesEpisodeOutcome.retryLater:
        _awaitingSeries.add(post.eventId);
    }
  }

  Future<void> _onSyncedWithdrawal(ScheduledPost post) async {
    if (_acting.contains(post.eventId)) {
      _deferredWithdrawals.add(post.eventId);
      return;
    }
    await _finalizeCancelled(post);
  }

  /// The post was withdrawn: its draft copy becomes an ordinary draft again,
  /// unless another row still holds it — a move hands the draft to its
  /// replacement before the old row goes.
  Future<void> _finalizeCancelled(ScheduledPost post) async {
    _withdrawing.remove(post.eventId);
    final stillHeld = (await _repository.list()).any(
      (other) =>
          other.draftId == post.draftId &&
          other.eventId != post.eventId &&
          (other.isPending || other.status == ScheduledPostStatus.failed),
    );
    if (!stillHeld) {
      await _draftService.updatePublishStatus(
        draftId: post.draftId,
        status: PublishStatus.draft,
      );
      // Withdrawn means the creator no longer wants that time. Leaving it on
      // the draft pre-fills Post details with the schedule they just undid.
      await _draftService.updateScheduledAt(draftId: post.draftId);
    }
    await _repository.delete(post.eventId);
  }

  Future<void> _sendCollaboratorInvites(Event event) async {
    final inviteService = _inviteService;
    if (inviteService == null) return;
    final collaborators = <String>{};
    String? dTag;
    String? title;
    String? thumbnailUrl;
    for (final tag in event.tags) {
      if (tag.length < 2) continue;
      switch (tag[0]) {
        case 'p' when tag.length >= 4 && tag[3] == 'collaborator':
          collaborators.add(tag[1]);
        case 'd':
          dTag = tag[1];
        case 'title':
          title = tag[1];
        case 'image':
          thumbnailUrl = tag[1];
      }
    }
    if (collaborators.isEmpty || dTag == null || dTag.isEmpty) return;
    try {
      final result = await inviteService.sendInvites(
        collaboratorPubkeys: collaborators,
        creatorPubkey: event.pubkey,
        videoAddress: '${event.kind}:${event.pubkey}:$dTag',
        title: title,
        thumbnailUrl: thumbnailUrl,
        relayHint: collaboratorInviteRelayHint,
      );
      // Nobody is watching when a scheduled post goes live, so a refused
      // invite has no warning to surface: the log is its only trace.
      if (result.hasFailures) {
        final failed = [
          for (final MapEntry(key: pubkey, value: invite)
              in result.results.entries)
            if (!invite.success && !invite.retryablePending)
              '${pubkeyForLogs(pubkey)}: ${invite.error ?? 'unknown'}',
        ];
        Log.warning(
          'Collaborator invites for scheduled event ${event.id} did not all '
          'go out: ${failed.join('; ')}',
          name: _logName,
          category: LogCategory.video,
        );
      }
    } catch (e, stackTrace) {
      Log.warning(
        'Collaborator invites for scheduled event ${event.id} failed: $e',
        name: _logName,
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _deleteDraft(String draftId) async {
    try {
      await _draftService.deleteDraft(draftId);
    } catch (e, stackTrace) {
      Log.warning(
        'Failed to delete draft $draftId of a published scheduled post: $e',
        name: _logName,
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Runs a user [action] while sweeps leave [eventId] alone. The action
  /// passes any replacement row to `hold` before creating it. A nested
  /// action releases only the rows it took, never its caller's.
  ///
  /// If a sweep is broadcasting the post, the action waits for that
  /// broadcast first, unless it is [cancelling] a post the relay may hold
  /// and the broadcast has gone out. After that wait it returns `failed` if
  /// the account changed, or `alreadyPublished` if the broadcast published
  /// the post, without running the action; otherwise the action gets the id
  /// the broadcast re-dated the post to, if any. A withdrawal a sync saw
  /// while the action ran is finished once it ends.
  Future<ScheduledPostActionOutcome> _whileHolding(
    String eventId,
    Future<ScheduledPostActionOutcome> Function(
      String eventId,
      void Function(String) hold,
    )
    action, {
    bool cancelling = false,
  }) async {
    final held = <String>[];
    void hold(String id) {
      if (_acting.add(id)) held.add(id);
    }

    hold(eventId);
    try {
      // A cancel can still ask the relay whether this post went live.
      // Every replacement must wait before it signs another copy.
      final broadcast = _broadcasts[eventId];
      if (broadcast != null && !(cancelling && broadcast.canWithdrawNow)) {
        final published = await broadcast.published;
        if (_actionAbandoned) return ScheduledPostActionOutcome.failed;
        if (published) return ScheduledPostActionOutcome.alreadyPublished;
      }
      final replacement = _replacements[eventId];
      final effectiveId = replacement == null
          ? broadcast?.eventId ?? eventId
          : await replacement.future;
      if (_actionAbandoned) return ScheduledPostActionOutcome.failed;
      hold(effectiveId);
      return await action(effectiveId, hold);
    } finally {
      try {
        for (final id in held) {
          if (!_deferredWithdrawals.remove(id) || _actionAbandoned) continue;
          // Signing may have stopped before the action could restore the
          // draft. Successful moves and cancels already retired this row.
          final row = await _repository.getById(id);
          if (!_actionAbandoned &&
              row != null &&
              row.status == ScheduledPostStatus.cancelled) {
            await _finalizeCancelled(row);
          }
        }
      } finally {
        held.forEach(_acting.remove);
      }
      // The sweep woken by markPublished may have skipped the held row
      // and disarmed the timer before the series append asked for a retry.
      if (_timer == null && _awaitingSeries.isNotEmpty) {
        await _scheduleNext();
      }
    }
  }

  /// Rows the creator withdrew while the DELETE got no verdict: the relay
  /// could not be reached, or its answer was lost and the DELETE may have
  /// landed.
  ///
  /// The row is left alone and later sweeps retry the DELETE. Meanwhile this
  /// device neither submits nor broadcasts it, and the sweep timer ignores
  /// its hand-off time. In memory only: after a restart the intent is gone,
  /// so a pending row can be submitted again even when the earlier DELETE
  /// had landed, and the fallback can broadcast a post whose DELETE never
  /// reached the relay.
  final Set<String> _withdrawing = <String>{};

  /// Withdraws [eventId] and returns its draft to the Drafts list.
  Future<ScheduledPostActionOutcome> cancel(String eventId) async {
    if (!_ownsOutbox) return ScheduledPostActionOutcome.failed;
    return _whileHolding(eventId, (eventId, _) async {
      final broadcast = _broadcasts[eventId]?.published;
      final post = await _repository.getById(eventId);
      if (post == null) {
        _withdrawing.remove(eventId);
        // A stale menu can outlive a re-date or a successful publication.
        // No row means we cannot confirm a withdrawal to Drafts.
        return broadcast != null && await broadcast
            ? ScheduledPostActionOutcome.alreadyPublished
            : ScheduledPostActionOutcome.failed;
      }
      if (post.status == ScheduledPostStatus.published) {
        return ScheduledPostActionOutcome.alreadyPublished;
      }

      switch (await _repository.cancelOnServer(
        eventId,
        stillOwner: () => _ownsOutbox,
        pendingBroadcast: broadcast,
        requireLocalRow: true,
      )) {
        case ScheduledPostCancelOutcome.cancelled:
          await _finalizeCancelled(post);
          return ScheduledPostActionOutcome.done;
        case ScheduledPostCancelOutcome.alreadyPublished:
          if (broadcast == null || !_awaitingSeries.contains(eventId)) {
            await _finalizePublished(post.eventId);
          }
          return ScheduledPostActionOutcome.alreadyPublished;
        case ScheduledPostCancelOutcome.unavailable:
          // The DELETE may not have landed, or its answer was lost, so the
          // row stays as it is and a later sweep tries the DELETE again.
          // What must not happen meanwhile is this device publishing the
          // post the creator just withdrew: the fallback skips a row while
          // its cancel is pending.
          if (_withdrawing.add(eventId)) await _scheduleNext();
          return ScheduledPostActionOutcome.unavailable;
        case ScheduledPostCancelOutcome.failure:
          return ScheduledPostActionOutcome.failed;
      }
    }, cancelling: true);
  }

  /// Moves [eventId] to [newPublishAt]: a newly signed event replaces the
  /// held one, which is withdrawn from the relay.
  Future<ScheduledPostActionOutcome> reschedule(
    String eventId,
    DateTime newPublishAt,
  ) async {
    if (!_ownsOutbox) return ScheduledPostActionOutcome.failed;
    return _whileHolding(eventId, (eventId, _) async {
      final post = await _repository.getById(eventId);
      if (post == null) return ScheduledPostActionOutcome.failed;
      if (post.status == ScheduledPostStatus.published) {
        return ScheduledPostActionOutcome.alreadyPublished;
      }

      final createdAt = newPublishAt.toUtc().millisecondsSinceEpoch ~/ 1000;
      // A no-op move must not withdraw a held ID just to clean its proof.
      if (post.publishAt == createdAt && _repository.mayBeHeldByRelay(post)) {
        return post.status == ScheduledPostStatus.failed
            ? retry(eventId)
            : ScheduledPostActionOutcome.done;
      }
      final signed = await _resign(post, createdAt: createdAt);
      if (_actionAbandoned || signed == null) {
        return ScheduledPostActionOutcome.failed;
      }
      final stopped = await _checkAfterSigning(eventId);
      if (stopped != null) return stopped;

      // The time it already has, over a body an earlier move restamped,
      // signs the held event again: replacing it would withdraw and delete
      // the only copy. A failed one goes back to the relay as it is.
      if (signed.id == post.eventId) {
        return post.status == ScheduledPostStatus.failed
            ? retry(eventId)
            : ScheduledPostActionOutcome.done;
      }

      final withdrawn = await _withdrawBeforeReplacing(post);
      if (_actionAbandoned) return ScheduledPostActionOutcome.failed;
      if (withdrawn != ScheduledPostActionOutcome.done) return withdrawn;

      // The replacement is only handed off here, and the repository already
      // keeps a waking sweep from submitting it a second time.
      await _repository.enqueue(
        event: signed,
        draftId: post.draftId,
        uploadId: post.uploadId,
        expireAfterSecs: post.expireAfterSecs,
      );
      await _repository.delete(post.eventId);
      // Keep the draft's remembered time on the post's: a later withdrawal
      // hands it back offering the time it actually had, not the first one.
      await _draftService.updateScheduledAt(
        draftId: post.draftId,
        scheduledAt: newPublishAt,
      );
      return _outcomeOfHandOff(await _repository.submit(signed.id));
    });
  }

  /// A refused hand-off leaves the row failed, which the action must not
  /// report as done; one that could not reach the relay is retried later.
  ScheduledPostActionOutcome _outcomeOfHandOff(
    ScheduledPostSubmitResult handOff,
  ) => handOff.outcome == ScheduledPostSubmitOutcome.rejected
      ? ScheduledPostActionOutcome.failed
      : ScheduledPostActionOutcome.done;

  /// Publishes [eventId] right away, as a newly signed event dated now.
  Future<ScheduledPostActionOutcome> publishNow(String eventId) async {
    if (!_ownsOutbox) return ScheduledPostActionOutcome.failed;
    return _whileHolding(eventId, (eventId, hold) async {
      final post = await _repository.getById(eventId);
      if (post == null) return ScheduledPostActionOutcome.failed;
      if (post.status == ScheduledPostStatus.published) {
        return ScheduledPostActionOutcome.alreadyPublished;
      }

      final signed = await _resign(
        post,
        createdAt: _now().toUtc().millisecondsSinceEpoch ~/ 1000,
      );
      if (_actionAbandoned || signed == null) {
        return ScheduledPostActionOutcome.failed;
      }
      final stopped = await _checkAfterSigning(eventId);
      if (stopped != null) return stopped;

      // Already dated now: broadcast the held event rather than replace it
      // with itself, which would delete the only copy before the broadcast.
      if (signed.id == post.eventId) {
        return await _publishHeldPost(post)
            ? ScheduledPostActionOutcome.done
            : ScheduledPostActionOutcome.unavailable;
      }

      final withdrawn = await _withdrawBeforeReplacing(post);
      if (_actionAbandoned) return ScheduledPostActionOutcome.failed;
      if (withdrawn != ScheduledPostActionOutcome.done) return withdrawn;

      hold(signed.id);
      final replacement = await _repository.enqueue(
        event: signed,
        draftId: post.draftId,
        uploadId: post.uploadId,
        expireAfterSecs: post.expireAfterSecs,
      );
      await _repository.delete(post.eventId);
      final published = await _publishHeldPost(replacement);
      return published
          ? ScheduledPostActionOutcome.done
          : ScheduledPostActionOutcome.unavailable;
    });
  }

  /// Gives a failed post another go: back to the relay when its time is
  /// still ahead, otherwise published now.
  Future<ScheduledPostActionOutcome> retry(String eventId) async {
    if (!_ownsOutbox) return ScheduledPostActionOutcome.failed;
    return _whileHolding(eventId, (eventId, _) async {
      final post = await _repository.getById(eventId);
      if (post == null) return ScheduledPostActionOutcome.failed;
      if (post.status != ScheduledPostStatus.failed) {
        return ScheduledPostActionOutcome.done;
      }

      final now = _now();
      if (post.publishAtUtc.isAfter(
        now.add(_repository.config.directPublishLead),
      )) {
        return _handOff(post);
      }
      return publishNow(eventId);
    });
  }

  Future<Event?> _resign(
    ScheduledPost post, {
    required int createdAt,
    bool allowUserInteraction = true,
  }) async {
    final source = ScheduledPostsRepository.decodeEvent(post);
    final body = restampScheduledEvent(
      source,
      createdAt: createdAt,
      expireAfterSecs: post.expireAfterSecs,
    );
    final signed = await _sign(
      kind: source.kind,
      content: body.content,
      tags: body.tags,
      createdAt: createdAt,
      allowUserInteraction: allowUserInteraction,
    );
    if (_actionAbandoned ||
        signed == null ||
        signed.createdAt != createdAt ||
        signed.pubkey != ownerPubkey) {
      Log.error(
        'Could not re-sign scheduled event ${post.eventId} for $createdAt',
        name: _logName,
        category: LogCategory.video,
      );
      return null;
    }
    return signed;
  }

  /// A menu can outlive its row, and even after an action starts a relay
  /// sync can learn of publication while the signer is answering. Leave a
  /// live row to the sweep that is adding it to its series.
  Future<ScheduledPostActionOutcome?> _checkAfterSigning(String eventId) async {
    final current = await _repository.getById(eventId);
    if (_actionAbandoned ||
        current == null ||
        current.status == ScheduledPostStatus.cancelled) {
      return ScheduledPostActionOutcome.failed;
    }
    return current.status == ScheduledPostStatus.published
        ? ScheduledPostActionOutcome.alreadyPublished
        : null;
  }

  /// Withdraws the held event so the relay never publishes both versions.
  Future<ScheduledPostActionOutcome> _withdrawBeforeReplacing(
    ScheduledPost post,
  ) async {
    switch (await _repository.cancelOnServer(
      post.eventId,
      stillOwner: () => _ownsOutbox,
      requireLocalRow: true,
    )) {
      case ScheduledPostCancelOutcome.cancelled:
        _withdrawing.remove(post.eventId);
        return ScheduledPostActionOutcome.done;
      case ScheduledPostCancelOutcome.alreadyPublished:
        await _finalizePublished(post.eventId);
        return ScheduledPostActionOutcome.alreadyPublished;
      case ScheduledPostCancelOutcome.unavailable:
        return ScheduledPostActionOutcome.unavailable;
      case ScheduledPostCancelOutcome.failure:
        return ScheduledPostActionOutcome.failed;
    }
  }

  Future<void> _scheduleNext() async {
    if (!_isInitialized || _disposed || !_foreground || _isSweeping) return;
    Duration? delay;
    var pending = const <ScheduledPost>[];
    try {
      pending = await _repository.pending();
      // A sweep neither submits nor broadcasts a post being withdrawn, so
      // its hand-off time stays due. Its DELETE waits for the sync interval.
      delay = _repository.nextWakeIn([
        for (final post in pending)
          if (!_withdrawing.contains(post.eventId)) post,
      ], _now());
    } catch (e, stackTrace) {
      Log.warning(
        'Could not schedule the next scheduled-post sweep: $e',
        name: _logName,
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      delay = _maxTimerDelay;
    }
    if (!_isInitialized || _disposed || !_foreground || _isSweeping) return;
    if (pending.isNotEmpty || _serverOnly.isNotEmpty) {
      final lastAttempt = _lastSyncAttemptAt;
      final elapsed = lastAttempt == null
          ? _syncInterval
          : _now().difference(lastAttempt);
      final untilSync = _syncInterval - elapsed;
      final syncWait = untilSync.isNegative ? Duration.zero : untilSync;
      if (delay == null || syncWait < delay) delay = syncWait;
    }
    if ((_awaitingSeries.isNotEmpty || _withdrawing.isNotEmpty) &&
        (delay == null || _syncInterval < delay)) {
      delay = _syncInterval;
    }
    if (delay == null) return;
    if (delay < _minTimerDelay) delay = _minTimerDelay;
    if (delay > _maxTimerDelay) delay = _maxTimerDelay;
    _armedDelay = delay;
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(sweep()));
  }
}
