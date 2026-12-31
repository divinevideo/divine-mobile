// ABOUTME: Reads a bounded snapshot of an account's NIP-51 video-list events.
// ABOUTME: Owns relay subscription cleanup; cache merging stays in the service.

import 'dart:async';

import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:unified_logger/unified_logger.dart';

/// Relay events paired with whether the read completed normally.
final class CuratedListRelaySnapshot {
  /// Captures a read without implying that partial events authorize writes.
  CuratedListRelaySnapshot({
    required List<Event> events,
    required this.completedNormally,
    this.relayGap,
  }) : events = List.unmodifiable(events);

  /// For an account read, the events received before completion, error or
  /// the timeout; for a list about to be replaced, its current version or
  /// none.
  final List<Event> events;

  /// True only once the read finished: relay EOSE for an account read, every
  /// relay's answer for a list about to be replaced. Teardown, cancellation
  /// and errors are incomplete.
  final bool completedNormally;

  /// Which relays kept the read of a list about to be replaced from
  /// finishing, when relays are why it is incomplete.
  final RelayGap? relayGap;
}

/// Reads events without retaining list state or authorizing cache mutations.
///
/// The service captures the owner and rechecks its lease after this read.
/// Session retirement therefore cannot turn a completed read into permission
/// to merge another account's rows or publish a stale local cache.
final class CuratedListRelaySnapshotReader {
  /// Uses the same client connection as the owning service.
  const CuratedListRelaySnapshotReader({required NostrClient nostrClient})
    : _nostrClient = nostrClient;

  final NostrClient _nostrClient;

  /// Cancels the subscription on every exit and retains partial events.
  Future<CuratedListRelaySnapshot> read({
    required String ownerPubkey,
    required Duration timeout,
    Future<void>? cancelled,
    void Function(Event event)? onEventObserved,
  }) async {
    Log.info(
      "📋 Fetching user's curated lists from relays for pubkey: ${pubkeyForLogs(ownerPubkey)}",
      name: 'CuratedListService',
      category: LogCategory.system,
    );

    StreamSubscription<Event>? relaySubscription;
    Timer? timeoutTimer;
    try {
      final completer = Completer<bool>();
      if (cancelled != null) {
        unawaited(
          cancelled.then((_) {
            if (!completer.isCompleted) {
              timeoutTimer?.cancel();
              final activeSubscription = relaySubscription;
              relaySubscription = null;
              unawaited(activeSubscription?.cancel());
              completer.complete(false);
            }
          }),
        );
      }
      var observedEose = false;
      final receivedEvents = <Event>[];
      final filter = Filter(authors: [ownerPubkey], kinds: [30005]);
      Log.debug(
        '📋 Subscribing with filter: authors=[${pubkeyForLogs(ownerPubkey)}], kinds=[30005]',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      final subscription = _nostrClient.subscribe(
        [filter],
        closeOnEose: true,
        onEose: () {
          if (!completer.isCompleted) observedEose = true;
        },
      );
      timeoutTimer = Timer(timeout, () {
        Log.debug(
          'Relay sync timeout reached, processing received events',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
        if (!completer.isCompleted) {
          final activeSubscription = relaySubscription;
          relaySubscription = null;
          unawaited(activeSubscription?.cancel());
          completer.complete(false);
        }
      });
      relaySubscription = subscription.listen(
        (event) {
          if (completer.isCompleted) return;
          // A relay may ignore the authors filter; only the owner's lists count.
          if (event.pubkey != ownerPubkey) return;
          receivedEvents.add(event);
          onEventObserved?.call(event);
          Log.debug(
            'Received list event from relay: ${event.id}',
            name: 'CuratedListService',
            category: LogCategory.system,
          );
        },
        onDone: () {
          timeoutTimer?.cancel();
          if (!completer.isCompleted) completer.complete(observedEose);
        },
        onError: (Object error) {
          Log.error(
            'Error fetching lists from relay (${error.runtimeType})',
            name: 'CuratedListService',
            category: LogCategory.system,
          );
          timeoutTimer?.cancel();
          if (!completer.isCompleted) completer.complete(false);
        },
        cancelOnError: true,
      );
      final completedNormally = await completer.future;
      timeoutTimer.cancel();
      final activeSubscription = relaySubscription;
      relaySubscription = null;
      await activeSubscription?.cancel();
      Log.info(
        '📋 Received ${receivedEvents.length} raw list events from relays',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return CuratedListRelaySnapshot(
        events: receivedEvents,
        completedNormally: completedNormally,
      );
    } finally {
      timeoutTimer?.cancel();
      await relaySubscription?.cancel();
    }
  }
}
