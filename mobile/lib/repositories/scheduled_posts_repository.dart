// ABOUTME: Owns the scheduled-post outbox for one account (#3538): the local
// ABOUTME: rows, their hand-off to the relay's hold queue, and the state sync.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:db_client/db_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/schedule_api_client.dart';
import 'package:openvine/utils/proofmode_publishing_helpers.dart';
import 'package:unified_logger/unified_logger.dart';

/// Timing knobs for the outbox. Defaults match the relay: a janitor sweeps
/// the hold queue every five minutes and the relay tolerates 60 s of clock
/// drift, so the app only steps in six minutes after the publish time.
class ScheduledPostRetryConfig {
  const ScheduledPostRetryConfig({
    this.initialDelay = const Duration(seconds: 30),
    this.maxDelay = const Duration(hours: 1),
    this.backoffMultiplier = 2.0,
    this.unavailableDelay = const Duration(minutes: 15),
    this.fallbackGrace = const Duration(minutes: 6),
    this.directPublishLead = const Duration(minutes: 2),
  });

  /// Backoff for a submission the relay did not answer, and for a broadcast
  /// from this device no relay confirmed.
  final Duration initialDelay;
  final Duration maxDelay;
  final double backoffMultiplier;

  /// Retry pace while the endpoint itself is not served (gateway 404 / 503).
  final Duration unavailableDelay;

  /// How long after the publish time the app waits for the relay before it
  /// broadcasts a held event itself.
  final Duration fallbackGrace;

  /// A post due sooner than this is published directly instead of handed to
  /// the relay, whose intake refuses anything inside its 60 s drift window.
  final Duration directPublishLead;
}

enum ScheduledPostSubmitOutcome { submitted, retryLater, rejected }

/// What became of one submission attempt.
class ScheduledPostSubmitResult {
  const ScheduledPostSubmitResult._(this.outcome, {this.kind, this.message});

  const ScheduledPostSubmitResult.submitted()
    : this._(ScheduledPostSubmitOutcome.submitted);

  const ScheduledPostSubmitResult.retryLater(String reason)
    : this._(ScheduledPostSubmitOutcome.retryLater, message: reason);

  const ScheduledPostSubmitResult.rejected({
    required ScheduleRejectionKind kind,
    required String message,
  }) : this._(
         ScheduledPostSubmitOutcome.rejected,
         kind: kind,
         message: message,
       );

  final ScheduledPostSubmitOutcome outcome;
  final ScheduleRejectionKind? kind;
  final String? message;
}

enum ScheduledPostCancelOutcome {
  /// The relay no longer holds the post (cancelled now, or never held it).
  cancelled,

  /// The relay already published it; there is no un-publish.
  alreadyPublished,

  /// The relay could not be reached or its answer was lost, so the DELETE
  /// may or may not have landed. The local row was left as it was.
  unavailable,

  /// No verdict that settles the post: a transient error, a conflict the
  /// relay's list cannot explain, an account change, or a row that went
  /// live and was retired meanwhile. The local row was left as it was.
  failure,
}

/// Rows whose state the relay changed during a sync.
class ScheduledPostSyncResult {
  const ScheduledPostSyncResult({
    required this.succeeded,
    this.published = const [],
    this.cancelled = const [],
    this.failed = const [],
    this.serverOnly = const [],
  });

  /// Whether the relay answered at all.
  final bool succeeded;

  /// Ordered by publish time.
  final List<ScheduledPost> published;
  final List<ScheduledPost> cancelled;
  final List<ScheduledPost> failed;

  /// Pending posts the relay holds that this device has no row for —
  /// scheduled from another device. They can only be cancelled from here.
  final List<ScheduledPostServerEntry> serverOnly;
}

/// The scheduled-post outbox of one account.
///
/// Every row is the one durable copy of a pre-signed, future-dated event.
/// The repository decides when a row needs the relay again ([isSubmitDue]),
/// when the app should broadcast it itself ([dueForClientPublish]), and when
/// the next such moment is ([nextWakeIn]); the coordinator only schedules.
/// Reads are scoped to [ownerPubkey], so an account switch swaps the whole
/// repository rather than filtering one.
class ScheduledPostsRepository {
  ScheduledPostsRepository({
    required ScheduledPostsDao dao,
    required ScheduleApiClient client,
    required this.ownerPubkey,
    ScheduledPostRetryConfig config = const ScheduledPostRetryConfig(),
    DateTime Function() now = DateTime.now,
  }) : _dao = dao,
       _client = client,
       _config = config,
       _now = now;

  final ScheduledPostsDao _dao;
  final ScheduleApiClient _client;
  final ScheduledPostRetryConfig _config;
  final DateTime Function() _now;
  final String ownerPubkey;

  final _changes = StreamController<void>.broadcast();

  /// Set by [dispose]. An account switch disposes this repository and closes
  /// its client while a sync for the outgoing account can be in flight.
  bool _isDisposed = false;

  static const _logName = 'ScheduledPostsRepository';

  ScheduledPostRetryConfig get config => _config;

  /// Fires after every local write, so a coordinator can re-arm its timer.
  Stream<void> get changes => _changes.stream;

  void dispose() {
    _isDisposed = true;
    // Broadcast controller with no pending adds: close() completes as soon
    // as its listeners are done, and the caller is tearing the repository
    // down rather than waiting on it.
    unawaited(_changes.close());
  }

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  /// The signed event a row holds.
  static Event decodeEvent(ScheduledPost post) => Event.fromJson(
    jsonDecode(post.signedEventJson) as Map<String, dynamic>,
  );

  Future<ScheduledPost?> getById(String eventId) => _dao.getById(eventId);

  Future<ScheduledPost?> getByDraftId(String draftId) =>
      _dao.getByDraftId(draftId);

  Future<List<ScheduledPost>> list() => _dao.listForOwner(ownerPubkey);

  Stream<List<ScheduledPost>> watch() => _dao.watchForOwner(ownerPubkey);

  Future<List<ScheduledPost>> pending() => _dao.pendingForOwner(ownerPubkey);

  /// Stores the signed [event] as a post awaiting hand-off to the relay.
  Future<ScheduledPost> enqueue({
    required Event event,
    required String draftId,
    String? uploadId,
    int? expireAfterSecs,
  }) async {
    final post = ScheduledPost(
      eventId: event.id,
      ownerPubkey: ownerPubkey,
      draftId: draftId,
      uploadId: uploadId,
      kind: event.kind,
      signedEventJson: jsonEncode(event.toJson()),
      publishAt: event.createdAt,
      expireAfterSecs: expireAfterSecs,
      createdAt: _now(),
    );
    if (hasPgpProof(event.tags)) {
      // An ignored insert must not make a restored ID look new.
      final inserted = await _dao.transaction(() async {
        if (await _dao.getById(event.id) != null) return false;
        await _dao.enqueue(post);
        return true;
      });
      if (inserted) _knownLocalIds.add(event.id);
    } else {
      await _dao.enqueue(post);
    }
    _notify();
    return post;
  }

  /// Atomically trades a local row for a freshly signed event. Signing can
  /// take long enough for another action to move, retire or submit the row.
  /// In that case neither ID is ours to send.
  Future<ScheduledPost?> replaceLocal(ScheduledPost source, Event event) async {
    if (source.ownerPubkey != ownerPubkey ||
        event.pubkey != ownerPubkey ||
        event.kind != source.kind ||
        (source.status != ScheduledPostStatus.pendingSubmit &&
            source.status != ScheduledPostStatus.failed) ||
        mayBeHeldByRelay(source)) {
      return null;
    }
    final replacement = await _dao.transaction(() async {
      final current = await _dao.getById(source.eventId);
      if (current == null ||
          current != source ||
          current.ownerPubkey != ownerPubkey ||
          current.draftId != source.draftId ||
          _handOffs.containsKey(source.eventId) ||
          await _dao.getById(event.id) != null) {
        return null;
      }
      final next = ScheduledPost(
        eventId: event.id,
        ownerPubkey: ownerPubkey,
        draftId: current.draftId,
        uploadId: current.uploadId,
        kind: event.kind,
        signedEventJson: jsonEncode(event.toJson()),
        publishAt: event.createdAt,
        expireAfterSecs: current.expireAfterSecs,
        createdAt: current.createdAt,
      );
      await _dao.enqueue(next);
      // The DAO ignores conflicting inserts. Never retire the original
      // without a stored replacement.
      if (await _dao.getById(next.eventId) == null) return null;
      await _dao.deleteById(current.eventId);
      return next;
    });
    if (replacement != null) {
      _knownLocalIds.remove(source.eventId);
      _notify();
    }
    return replacement;
  }

  /// Hands a pending row to the relay and records the answer. A retry of
  /// a possibly held legacy failure uses the same ID directly, so another
  /// refusal can leave it failed without first arming automatic publication.
  ///
  /// One request per event at a time. Enqueueing notifies the coordinator,
  /// whose sweep reaches for the same row the publish path is already
  /// submitting — without this both POST it, and the relay answers the second
  /// with a 409 it never needed to see.
  Future<ScheduledPostSubmitResult> submit(
    String eventId, {
    bool retryFailed = false,
  }) async {
    if (_handOffs.containsKey(eventId)) {
      return const ScheduledPostSubmitResult.retryLater('already_submitting');
    }
    final settled = Completer<void>();
    _handOffs[eventId] = settled;
    try {
      return await _submit(eventId, retryFailed: retryFailed);
    } finally {
      _handOffs.remove(eventId);
      settled.complete();
    }
  }

  /// Hand-offs in flight, each completed once it settles, so a cancel can
  /// wait out the one it races.
  final Map<String, Completer<void>> _handOffs = {};

  Future<ScheduledPostSubmitResult> _submit(
    String eventId, {
    required bool retryFailed,
  }) async {
    final post = await _dao.getById(eventId);
    final expected = retryFailed
        ? ScheduledPostStatus.failed
        : ScheduledPostStatus.pendingSubmit;
    if (post == null || post.status != expected) {
      return const ScheduledPostSubmitResult.retryLater('not_pending');
    }

    final previouslyUncertain = mayBeHeldByRelay(post);
    final wasLocal = _knownLocalIds.remove(eventId);
    final result = await _client.schedule(decodeEvent(post));
    if (wasLocal &&
        result is ScheduleSubmitTransientFailure &&
        result.definitelyNotQueued) {
      _knownLocalIds.add(eventId);
    }
    final (status, reason, outcome) = switch (result) {
      ScheduleSubmitAccepted() => (
        ScheduledPostStatus.scheduled,
        null,
        const ScheduledPostSubmitResult.submitted(),
      ),
      // Such a rejection settles this request alone. It cannot rule out a
      // previous POST whose acknowledgement was lost.
      ScheduleSubmitRejected(:final message, provesNotHeld: false)
          when previouslyUncertain && !retryFailed =>
        (
          ScheduledPostStatus.pendingSubmit,
          'unconfirmed submission',
          ScheduledPostSubmitResult.retryLater(message),
        ),
      ScheduleSubmitRejected(:final kind, :final message) => (
        ScheduledPostStatus.failed,
        message,
        ScheduledPostSubmitResult.rejected(kind: kind, message: message),
      ),
      ScheduleSubmitTransientFailure(
        :final reason,
        :final unavailable,
        :final definitelyNotQueued,
      ) =>
        (
          ScheduledPostStatus.pendingSubmit,
          '${unavailable ? _unavailablePrefix : ''}'
              '${definitelyNotQueued && !previouslyUncertain ? _notQueued : reason}',
          ScheduledPostSubmitResult.retryLater(reason),
        ),
    };
    final applied = await _updateActive(
      eventId,
      status: status,
      expected: expected,
      attemptedAt: _now(),
      failureReason: reason,
    );
    // A stale rejection must not send the caller down its delete path.
    return applied
        ? outcome
        : const ScheduledPostSubmitResult.retryLater('not_pending');
  }

  /// Whether a `pendingSubmit` row's backoff has elapsed at [now].
  bool isSubmitDue(ScheduledPost post, DateTime now) {
    if (post.status != ScheduledPostStatus.pendingSubmit) return false;
    final lastAttempt = post.lastAttemptAt;
    if (lastAttempt == null) return true;
    return !now.isBefore(lastAttempt.add(_backoffFor(post)));
  }

  /// Marks the stored reason of a submission the client judged unserved
  /// (gateway 404, 503), which retries at the slower unavailable pace.
  static const _unavailablePrefix = 'unavailable: ';

  Duration _backoffFor(ScheduledPost post) {
    if (post.attempts == 0) return Duration.zero;
    if (post.failureReason?.startsWith(_unavailablePrefix) ?? false) {
      return _config.unavailableDelay;
    }
    return _delayAfter(post.attempts);
  }

  Duration _delayAfter(int failures) {
    final factor = math.pow(_config.backoffMultiplier, failures - 1);
    final millis = _config.initialDelay.inMilliseconds * factor;
    return Duration(
      milliseconds: math.min(millis, _config.maxDelay.inMilliseconds).round(),
    );
  }

  /// Broadcasts from this device that no relay confirmed, by event id. Kept
  /// in memory: a restart earns a post one immediate attempt.
  final _broadcastFailures = <String, ({int count, DateTime retryAt})>{};

  /// A relay can accept a direct broadcast even if its acknowledgement
  /// never comes back. Keep that ID on any subsequent cleanup attempt.
  void recordClientPublishStarted(String eventId) {
    _knownLocalIds.remove(eventId);
  }

  /// Records that a broadcast of [eventId] from this device went unconfirmed.
  /// The next waits out the same backoff a failed hand-off does, so an
  /// unreachable or refusing relay is not retried on every sweep.
  void recordClientPublishFailure(String eventId) {
    final count = (_broadcastFailures[eventId]?.count ?? 0) + 1;
    _broadcastFailures[eventId] = (
      count: count,
      retryAt: _now().add(_delayAfter(count)),
    );
  }

  /// Lets every backed-off broadcast go again at once, as after a reconnect.
  void resetClientPublishBackoff() => _broadcastFailures.clear();

  /// Whether [post]'s last broadcast from here went unconfirmed recently
  /// enough that the next must still wait at [now].
  bool isClientPublishBackingOff(ScheduledPost post, DateTime now) =>
      _broadcastFailures[post.eventId]?.retryAt.isAfter(now) ?? false;

  /// When the app itself should broadcast [post] rather than wait: a held
  /// post the relay has not published [ScheduledPostRetryConfig.fallbackGrace]
  /// after its time, or a never-handed-off post whose time has come — and
  /// not before an unconfirmed broadcast's backoff runs out.
  DateTime clientPublishTime(ScheduledPost post) {
    final publishAt = post.publishAtUtc;
    final due = post.status == ScheduledPostStatus.scheduled
        ? publishAt.add(_config.fallbackGrace)
        : publishAt;
    final retryAt = _broadcastFailures[post.eventId]?.retryAt;
    return retryAt != null && retryAt.isAfter(due) ? retryAt : due;
  }

  /// A `pendingSubmit` post the relay would refuse as "not far enough in the
  /// future" is broadcast directly instead of submitted.
  bool shouldPublishDirectly(ScheduledPost post, DateTime now) =>
      post.status == ScheduledPostStatus.pendingSubmit &&
      !post.publishAtUtc.isAfter(now.add(_config.directPublishLead));

  /// Pending rows the app should broadcast itself at [now].
  List<ScheduledPost> dueForClientPublish(
    List<ScheduledPost> pending,
    DateTime now,
  ) {
    return [
      for (final post in pending)
        if (post.isPending && !clientPublishTime(post).isAfter(now)) post,
    ];
  }

  /// Time until the next moment a pending row needs attention — a submission
  /// retry or a client publish — or null when nothing is pending.
  Duration? nextWakeIn(List<ScheduledPost> pending, DateTime now) {
    DateTime? next;
    for (final post in pending) {
      if (!post.isPending) continue;
      final candidates = <DateTime>[clientPublishTime(post)];
      if (shouldPublishDirectly(post, now)) {
        // Broadcast from here, never handed off: due once a failed
        // broadcast's backoff runs out.
        candidates.add(_broadcastFailures[post.eventId]?.retryAt ?? now);
      } else if (post.status == ScheduledPostStatus.pendingSubmit) {
        final lastAttempt = post.lastAttemptAt;
        candidates.add(
          lastAttempt == null ? now : lastAttempt.add(_backoffFor(post)),
        );
      }
      for (final candidate in candidates) {
        if (next == null || candidate.isBefore(next)) next = candidate;
      }
    }
    if (next == null) return null;
    final wait = next.difference(now);
    return wait.isNegative ? Duration.zero : wait;
  }

  /// Refreshes local rows from the relay's view of the queue.
  ///
  /// A row missing from the relay's list is left alone: the list is
  /// eventually consistent and capped, so absence is not cancellation.
  Future<ScheduledPostSyncResult> syncFromServer() async {
    final result = await _client.list();
    if (result is! ScheduleListLoaded) {
      final failure = result as ScheduleListFailure;
      if (_isDisposed) {
        Log.debug(
          'Scheduled-post sync ended after dispose: ${failure.reason}',
          name: _logName,
          category: LogCategory.video,
        );
      } else {
        Log.warning(
          'Scheduled-post sync failed: ${failure.reason}',
          name: _logName,
          category: LogCategory.video,
        );
      }
      return const ScheduledPostSyncResult(succeeded: false);
    }

    final local = {for (final p in await list()) p.eventId: p};
    final published = <ScheduledPost>[];
    final cancelled = <ScheduledPost>[];
    final failed = <ScheduledPost>[];
    final serverOnly = <ScheduledPostServerEntry>[];
    var changed = false;

    // In publish order, as the local rows are: episodes of one series that
    // went live while the app was closed join it in the order they went out.
    // Each row is written on its own, so this order also holds for the rows a
    // crash partway leaves published.
    final entries = [...result.entries]
      ..sort((a, b) => a.publishAt.compareTo(b.publishAt));
    for (final entry in entries) {
      final post = local[entry.eventId];
      if (post == null) {
        if (entry.state == ScheduledPostServerState.schedule) {
          serverOnly.add(entry);
        }
        continue;
      }
      if (post.status == ScheduledPostStatus.published ||
          post.status == ScheduledPostStatus.cancelled) {
        continue;
      }
      final status = switch (entry.state) {
        ScheduledPostServerState.schedule =>
          post.status == ScheduledPostStatus.pendingSubmit ||
                  (post.status == ScheduledPostStatus.failed &&
                      mayBeHeldByRelay(post))
              ? ScheduledPostStatus.scheduled
              : null,
        ScheduledPostServerState.published => ScheduledPostStatus.published,
        ScheduledPostServerState.failed =>
          post.status == ScheduledPostStatus.failed &&
                  post.failureReason == entry.failureReason
              ? null
              : ScheduledPostStatus.failed,
        // A failed post is withdrawn only to make sure it stays unpublished.
        // It keeps its reason and its Retry instead of becoming a draft.
        ScheduledPostServerState.cancel =>
          post.status == ScheduledPostStatus.failed
              ? null
              : ScheduledPostStatus.cancelled,
      };
      if (status == null) continue;

      // While this snapshot was being applied, a withdrawal could have
      // claimed this row. Only report transitions the sync actually made.
      final applied = await _dao.transaction(() async {
        final current = await _dao.getById(post.eventId);
        if (current == null ||
            current.status == ScheduledPostStatus.published ||
            current.status == ScheduledPostStatus.cancelled) {
          return false;
        }
        return _dao.updateStatus(
          eventId: post.eventId,
          status: status,
          failureReason: status == ScheduledPostStatus.failed
              ? entry.failureReason
              : null,
          clearFailureReason:
              status == ScheduledPostStatus.published ||
              status == ScheduledPostStatus.scheduled,
        );
      });
      if (!applied) continue;
      changed = true;
      switch (entry.state) {
        case ScheduledPostServerState.schedule:
          break;
        case ScheduledPostServerState.published:
          published.add(post.copyWith(status: status));
        case ScheduledPostServerState.failed:
          failed.add(
            post.copyWith(status: status, failureReason: entry.failureReason),
          );
        case ScheduledPostServerState.cancel:
          cancelled.add(post.copyWith(status: status));
      }
    }

    if (changed) _notify();
    return ScheduledPostSyncResult(
      succeeded: true,
      published: published,
      cancelled: cancelled,
      failed: failed,
      serverOnly: serverOnly,
    );
  }

  // Keep the retry counter independent of acceptance. Only persist this
  // marker if every attempt was known to have missed the queue.
  static const _notQueued = 'schedule request not accepted';

  // Older clients recorded attempts only after the POST completed. Even a
  // zero-attempt row can have been accepted just before a crash. Only clean
  // legacy proofs on IDs known to have remained local in this session.
  final _knownLocalIds = <String>{};

  /// Whether the relay may hold [post]: it is scheduled, or it is pending
  /// and some attempt is not known to have missed the queue. A lost
  /// response, or a refusal after one that does not prove otherwise
  /// ([ScheduleSubmitRejected.provesNotHeld]), cannot rule out an earlier
  /// acceptance.
  bool mayBeHeldByRelay(ScheduledPost post) {
    if (post.status == ScheduledPostStatus.scheduled) return true;
    // Older versions could also persist a refusal after an interrupted
    // first POST as failed. Only a known-local failure can safely change ID.
    if ((post.status == ScheduledPostStatus.pendingSubmit ||
            post.status == ScheduledPostStatus.failed) &&
        !_knownLocalIds.contains(post.eventId) &&
        hasPgpProof(decodeEvent(post).tags)) {
      return true;
    }
    if (post.status != ScheduledPostStatus.pendingSubmit ||
        post.attempts == 0) {
      return false;
    }
    return switch (post.failureReason) {
      _notQueued || '$_unavailablePrefix$_notQueued' => false,
      // Older rows stored only the last reason. A safe final attempt
      // cannot tell us what happened on previous attempts.
      ScheduleSubmitTransientFailure.missingSignature ||
      '${_unavailablePrefix}http_404' => post.attempts > 1,
      _ => true,
    };
  }

  /// Withdraws [eventId] from the relay and marks the row cancelled, or
  /// published when the relay or a racing fallback broadcast already
  /// published it.
  ///
  /// A timed-out submission may have reached the relay, so a row that
  /// [mayBeHeldByRelay] is withdrawn even before a list confirms it. Any
  /// other row is cancelled locally without a round trip.
  /// Set [requireLocalRow] for an action that already saw a row: a missing
  /// ID might have been replaced, so a successful withdrawal is unproven.
  /// [pendingBroadcast] reports whether a racing fallback published it.
  Future<ScheduledPostCancelOutcome> cancelOnServer(
    String eventId, {
    bool Function()? stillOwner,
    Future<bool>? pendingBroadcast,
    bool requireLocalRow = false,
  }) async {
    bool owned() => stillOwner?.call() ?? true;
    // A hand-off still in flight can yet leave the relay holding the post,
    // after this read had cancelled it locally without a round trip.
    await _handOffs[eventId]?.future;
    if (!owned()) return ScheduledPostCancelOutcome.failure;
    final post = await _dao.getById(eventId);
    if (post?.status == ScheduledPostStatus.published) {
      return ScheduledPostCancelOutcome.alreadyPublished;
    }

    final result = post != null && mayBeHeldByRelay(post)
        ? await cancelRemote(eventId, stillOwner: stillOwner)
        : ScheduledPostCancelOutcome.cancelled;
    if (!owned()) return ScheduledPostCancelOutcome.failure;

    // Unless the relay already reported it published, wait for a racing
    // fallback broadcast before retiring the row, the only local copy.
    if (result != ScheduledPostCancelOutcome.alreadyPublished &&
        pendingBroadcast != null &&
        await pendingBroadcast) {
      return ScheduledPostCancelOutcome.alreadyPublished;
    }
    if (post == null) {
      return requireLocalRow
          ? ScheduledPostCancelOutcome.failure
          : ScheduledPostCancelOutcome.cancelled;
    }

    // A sync can find the post live during either the DELETE or the
    // conflict lookup. Never overwrite that verdict or its series marker.
    var changed = false;
    final outcome = await _dao.transaction(() async {
      final current = await _dao.getById(eventId);
      if (!owned()) return ScheduledPostCancelOutcome.failure;
      if (current?.status == ScheduledPostStatus.published) {
        return ScheduledPostCancelOutcome.alreadyPublished;
      }
      // The list can confirm the withdrawal even if DELETE times out.
      // A confirmed publication still takes precedence over cancellation.
      if (current?.status == ScheduledPostStatus.cancelled &&
          result != ScheduledPostCancelOutcome.alreadyPublished) {
        return ScheduledPostCancelOutcome.cancelled;
      }
      // A sweep may already have retired a live row. Its disappearance
      // cannot authorize publishing a replacement.
      if (current == null && result == ScheduledPostCancelOutcome.cancelled) {
        return ScheduledPostCancelOutcome.failure;
      }
      if (current != null &&
          (result == ScheduledPostCancelOutcome.cancelled ||
              result == ScheduledPostCancelOutcome.alreadyPublished)) {
        final live = result == ScheduledPostCancelOutcome.alreadyPublished;
        changed = await _dao.updateStatus(
          eventId: eventId,
          status: live
              ? ScheduledPostStatus.published
              : ScheduledPostStatus.cancelled,
          clearFailureReason: live,
        );
      }
      return result;
    });
    if (changed) _notify();
    return outcome;
  }

  /// Withdraws a post from the relay without changing any local row.
  /// Also used directly for posts scheduled on another device.
  Future<ScheduledPostCancelOutcome> cancelRemote(
    String eventId, {
    bool Function()? stillOwner,
  }) async {
    switch (await _client.cancel(eventId)) {
      case ScheduleCancelled():
      case ScheduleCancelNotFound():
        return ScheduledPostCancelOutcome.cancelled;
      case ScheduleCancelConflict():
        if (stillOwner?.call() == false) {
          return ScheduledPostCancelOutcome.failure;
        }
        return switch (await _serverState(eventId)) {
          ScheduledPostServerState.published =>
            ScheduledPostCancelOutcome.alreadyPublished,
          ScheduledPostServerState.cancel || ScheduledPostServerState.failed =>
            ScheduledPostCancelOutcome.cancelled,
          ScheduledPostServerState.schedule ||
          null => ScheduledPostCancelOutcome.failure,
        };
      case ScheduleCancelTransientFailure(:final unavailable):
        return unavailable
            ? ScheduledPostCancelOutcome.unavailable
            : ScheduledPostCancelOutcome.failure;
    }
  }

  /// What the relay's list says became of [eventId] after a cancel answered
  /// 409, or null when it cannot say: the list failed, still reports the
  /// post as held, or no longer carries it (it is capped).
  Future<ScheduledPostServerState?> _serverState(String eventId) async {
    final result = await _client.list();
    ScheduledPostServerState? state;
    if (result is ScheduleListLoaded) {
      for (final entry in result.entries) {
        if (entry.eventId == eventId) state = entry.state;
      }
    }
    if (state == null || state == ScheduledPostServerState.schedule) {
      Log.warning(
        'Cancel of scheduled event $eventId answered 409 but the relay state '
        'is unconfirmed (${state?.name ?? 'not listed'}); leaving it',
        name: _logName,
        category: LogCategory.video,
      );
    }
    return state;
  }

  /// An in-flight broadcast or hand-off can finish after another path
  /// settled the row. Never overwrite a series retry or notify for a row
  /// that was already retired.
  Future<bool> _updateActive(
    String eventId, {
    required ScheduledPostStatus status,
    ScheduledPostStatus? expected,
    String? failureReason,
    DateTime? attemptedAt,
    bool resetAttempts = false,
  }) async {
    final changed = await _dao.transaction(() async {
      final current = await _dao.getById(eventId);
      if (current == null ||
          current.status == ScheduledPostStatus.published ||
          current.status == ScheduledPostStatus.cancelled ||
          (expected != null && current.status != expected)) {
        return false;
      }
      return _dao.updateStatus(
        eventId: eventId,
        status: status,
        failureReason: failureReason,
        clearFailureReason: failureReason == null,
        attemptedAt: attemptedAt,
        resetAttempts: resetAttempts,
      );
    });
    if (changed) _notify();
    return changed;
  }

  Future<bool> markPublished(String eventId) =>
      _updateActive(eventId, status: ScheduledPostStatus.published);

  /// Kept as the stored reason of a published row that only waits to join its
  /// series.
  static const _awaitingSeriesReason = 'awaiting series';

  /// Keeps the published row of [eventId] for its series alone: every other
  /// follow-up of its publish is done, and must not run again.
  ///
  /// Does not notify: nothing can have changed for a sweep to act on yet.
  Future<void> markAwaitingSeries(String eventId) => _dao.updateStatus(
    eventId: eventId,
    failureReason: _awaitingSeriesReason,
  );

  /// Whether [post] went live and only still has to join its series.
  bool isAwaitingSeries(ScheduledPost post) =>
      post.status == ScheduledPostStatus.published &&
      post.failureReason == _awaitingSeriesReason;

  Future<bool> markFailed(String eventId, String reason) => _updateActive(
    eventId,
    status: ScheduledPostStatus.failed,
    failureReason: reason,
  );

  /// Returns a failed row to the queue for a fresh run of hand-off attempts.
  Future<bool> requeue(String eventId) => _updateActive(
    eventId,
    status: ScheduledPostStatus.pendingSubmit,
    expected: ScheduledPostStatus.failed,
    resetAttempts: true,
  );

  Future<void> delete(String eventId) async {
    await _dao.deleteById(eventId);
    _knownLocalIds.remove(eventId);
    _notify();
  }
}
