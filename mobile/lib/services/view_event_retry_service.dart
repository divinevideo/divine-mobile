// ABOUTME: Service that auto-sweeps durable pending view events.
// ABOUTME: Publishes queued kind 22236 views until relay delivery succeeds.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:meta/meta.dart';
import 'package:models/models.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/services/view_event_publisher.dart';
import 'package:openvine/utils/playback_loops.dart';

/// Backoff configuration for [ViewEventRetryService].
class ViewEventRetryConfig {
  const ViewEventRetryConfig({
    this.maxEventsPerSweep = 25,
    this.initialDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(minutes: 5),
    this.backoffMultiplier = 2.0,
  });

  final int maxEventsPerSweep;
  final Duration initialDelay;
  final Duration maxDelay;
  final double backoffMultiplier;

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

/// Sweeps the durable `pending_view_events` queue for relay publish retries.
class ViewEventRetryService {
  ViewEventRetryService({
    required ViewEventPublisher viewEventPublisher,
    required PendingViewEventsDao pendingViewEventsDao,
    required String userPubkey,
    required Stream<bool> appForegroundStream,
    ViewEventRetryConfig retryConfig = const ViewEventRetryConfig(),
    DateTime Function() now = DateTime.now,
  }) : _viewEventPublisher = viewEventPublisher,
       _dao = pendingViewEventsDao,
       _userPubkey = userPubkey,
       _appForegroundStream = appForegroundStream,
       _retryConfig = retryConfig,
       _now = now;

  final ViewEventPublisher _viewEventPublisher;
  final PendingViewEventsDao _dao;
  final String _userPubkey;
  final Stream<bool> _appForegroundStream;

  final ViewEventRetryConfig _retryConfig;
  final DateTime Function() _now;

  StreamSubscription<bool>? _foregroundSubscription;
  bool _isInitialized = false;
  bool _isSweeping = false;

  /// Whether the consent owner, `AnalyticsService`, currently permits
  /// publishing. Pushed in through [setPublishingEnabled] rather than read
  /// back from the owner, which already depends on this service for its
  /// immediate flush — a read in the other direction is a Riverpod dependency
  /// cycle. Starts disabled so an independently activated retry service cannot
  /// publish before the owner has loaded and pushed the stored decision.
  bool _publishingEnabled = false;

  /// Set synchronously by [dispose]. An account switch disposes the outgoing
  /// container — and its signer — while a sweep it started is still awaiting
  /// the database, so the sweep re-checks this before it publishes and leaves
  /// the row for the account's next session (#10290).
  bool _isDisposed = false;

  /// Also requires the publisher to sign as this queue's owner, so a row can
  /// never go out under another account's key whatever order an account
  /// change tears things down in.
  bool get _mayPublish =>
      _publishingEnabled &&
      !_isDisposed &&
      _viewEventPublisher.signerPubkey == _userPubkey;

  bool get isInitialized => _isInitialized;

  /// Applies the analytics consent decision to every later publish attempt.
  ///
  /// Takes effect mid-sweep too: the sweep re-checks before each irreversible
  /// publish, so a withdrawal during a pass stops the remaining rows.
  void setPublishingEnabled(bool enabled) => _publishingEnabled = enabled;

  @visibleForTesting
  bool get isSweeping => _isSweeping;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;

    await _dao.resetPublishingToPending(_userPubkey);
    _foregroundSubscription = _appForegroundStream.listen((foreground) {
      if (foreground) {
        unawaited(sweep());
      }
    });
  }

  Future<void> dispose() async {
    _isDisposed = true;
    await _foregroundSubscription?.cancel();
    _foregroundSubscription = null;
    _isInitialized = false;
  }

  Future<void> sweep() async {
    // These rows are identity-bearing Kind 22236 events. Consent can be
    // withdrawn after they were queued, and withdrawal deletes them — but a
    // foreground sweep can race that deletion, and rows written by a build
    // that predates the switch have never been offered a consent decision at
    // all. Publishing is the irreversible half, so it is what gets gated.
    if (!_mayPublish) return;

    if (_isSweeping) return;
    _isSweeping = true;

    try {
      final retryable = await _dao.getRetryableForUser(
        userPubkey: _userPubkey,
        limit: _retryConfig.maxEventsPerSweep,
      );

      for (final row in retryable) {
        // Checked before a row is claimed, too: a claimed row stays
        // `publishing` until the next initialize, which a same-account
        // rebuild may already have run.
        if (!_mayPublish) return;
        // View = playback start per spec: any watch is valid, no ≥1s gate.
        final lastAttempt = row.lastAttemptAt;
        if (lastAttempt != null) {
          final gap = _now().difference(lastAttempt);
          if (gap < _retryConfig.backoffFor(row.retryCount)) continue;
        }

        final marked = await _dao.markPublishing(row.id);
        if (!marked) continue;

        // Consent may be withdrawn, or this service disposed, while the
        // database awaits above are in flight. Check again after the final
        // await before publication; the publisher call begins synchronously,
        // so no other event-loop turn can change either between this check
        // and that irreversible operation. A row left `publishing` here is
        // reset to pending by the account's next [initialize].
        if (!_mayPublish) return;

        try {
          final video = _toVideoEvent(row);
          // Pre-phase rows (phase IS NULL) are legacy end-of-session events
          // and replay WITHOUT a phase tag: the relay counts views on start
          // events only, so marking them 'end' would erase their view.
          final phase = switch (row.phase) {
            'start' => ViewEventPhase.start,
            'end' => ViewEventPhase.end,
            _ => null,
          };

          final fractionalLoops = phase == ViewEventPhase.start
              ? null
              : _loopCredit(row);
          final success = await _viewEventPublisher.publishViewEvent(
            video: video,
            startSeconds: 0,
            endSeconds: row.watchDurationMs ~/ 1000,
            source: viewTrafficSourceFromTag(row.trafficSource),
            sourceDetail: row.sourceDetail,
            loopCount: fractionalLoops,
            phase: phase,
            // The build that recorded the view, not the one replaying it: a
            // failed row can outlive an app update (#9077). A pre-v14 row has
            // no stored version and is by construction replayed by a later
            // build, so it goes out with no version tag (Funnelcake groups
            // that with pre-version clients) rather than a wrong one.
            appVersion: row.appVersion ?? '',
          );
          if (success) {
            await _dao.deleteById(row.id);
          } else if (video.addressableId == null) {
            // The publisher has now classified the missing address, reporting
            // it when the kind is addressable, and a queued snapshot can never
            // grow one, so a retry would only repeat that.
            await _dao.deleteById(row.id);
          } else {
            await _dao.markFailed(row.id, 'publish returned false');
          }
        } on Object catch (e) {
          await _dao.markFailed(row.id, e.toString());
        }
      }
    } finally {
      _isSweeping = false;
    }
  }

  /// The row's stored credit, sent as is: zero means the segment added no
  /// loops. A row queued before credit was stored holds only a rounded count,
  /// so its loops are derived as they were then: from watch time, or from
  /// that count when no clip length was stored. A non-positive legacy result
  /// returns null so the publisher omits the loops tag instead of sending an
  /// explicit zero.
  double? _loopCredit(PendingViewEvent row) {
    final credited = row.creditedLoops;
    if (credited != null) return credited;

    final durationMs = row.totalDurationMs;
    final derived = (durationMs != null && durationMs > 0)
        ? loopsInPlayback(
            watched: Duration(milliseconds: row.watchDurationMs),
            clipLength: Duration(milliseconds: durationMs),
          )
        : row.loopCount?.toDouble();
    return (derived != null && derived > 0) ? derived : null;
  }

  VideoEvent _toVideoEvent(PendingViewEvent row) {
    return VideoEvent(
      id: row.videoId,
      pubkey: row.videoPubkey,
      createdAt: row.createdAt.millisecondsSinceEpoch ~/ 1000,
      content: '',
      timestamp: row.createdAt,
      vineId: row.videoVineId,
      addressableDTag: row.videoAddressableDTag,
      eventKind: row.videoEventKind,
    );
  }
}
