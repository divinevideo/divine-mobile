// ABOUTME: Owns a moderation catch-up deadline and recent-id retention floors.
// ABOUTME: Preserves deduplication across overlapping request batches.
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/constants/nostr_event_kinds.dart';

/// Retains recent event ids until catch-up completes or times out.
class ModerationLabelReplayWindow {
  ModerationLabelReplayWindow({
    required Duration tolerance,
    required Duration maxDuration,
    required void Function() onExpired,
  }) : _tolerance = tolerance,
       _maxDuration = maxDuration,
       _onExpired = onExpired;

  final Duration _tolerance;
  final Duration _maxDuration;
  final void Function() _onExpired;
  final _floors = <String, int>{};
  DateTime? _startedAt;
  Timer? _expiryTimer;
  bool _disposed = false;

  bool get isActive => _startedAt != null;

  /// Ordinary moderation replays recent gaps. Active previews require a fresh
  /// live-only request admitting backdated labels, then complete history.
  /// The owner passes its nonempty loaded/admitted author cohort.
  Filter liveFilter(
    Set<String> authors,
    Map<String, int> watermarks, {
    required bool forPreviews,
  }) => Filter(
    authors: authors.toList(),
    kinds: [NostrEventKinds.label],
    since: forPreviews
        ? null
        : authors
              .map((author) => movingFloor(watermarks[author]!))
              .reduce((oldest, value) => value < oldest ? value : oldest),
    limit: forPreviews ? 0 : null,
  );

  /// Snapshots id retention floors without extending an overlapping catch-up.
  void start(Map<String, int> watermarks) {
    if (_disposed) return;
    if (!isActive) {
      _startedAt = clock.now();
      // Owned by this window and cancelled on finish/dispose, so silence from
      // a relay cannot leave replay state active indefinitely.
      _expiryTimer = Timer(_maxDuration, _expire);
    }
    for (final entry in watermarks.entries) {
      final candidate = movingFloor(entry.value);
      final earlier = _floors[entry.key];
      _floors[entry.key] = earlier != null && earlier < candidate
          ? earlier
          : candidate;
    }
  }

  /// Returns the oldest event-id retention floor for this author.
  int floor(String pubkey, int watermark) {
    final moving = movingFloor(watermark);
    final fixed = isActive ? _floors[pubkey] : null;
    return fixed != null && fixed < moving ? fixed : moving;
  }

  int movingFloor(int watermark) {
    final floor = watermark - _tolerance.inSeconds;
    return floor < 0 ? 0 : floor;
  }

  /// Future creation times cannot advance the boundary observed at receipt.
  int observedWatermark(int createdAt) {
    final receivedAt = clock.now().millisecondsSinceEpoch ~/ 1000;
    return createdAt < receivedAt ? createdAt : receivedAt;
  }

  /// A stored batch can end before its queued events have all been applied.
  void endIfApplied({required int applied, int? expected}) {
    if (expected != null && applied >= expected) finish();
  }

  /// Also permits expiry checks when an injected clock advances first.
  void expireIfNeeded() {
    final startedAt = _startedAt;
    if (startedAt != null &&
        clock.now().difference(startedAt) >= _maxDuration) {
      _expire();
    }
  }

  /// Retires this deadline; a later batch can start a new window.
  void finish() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    _startedAt = null;
    _floors.clear();
  }

  void dispose() {
    _disposed = true;
    finish();
  }

  void _expire() {
    if (_disposed || !isActive) return;
    finish();
    _onExpired();
  }
}
