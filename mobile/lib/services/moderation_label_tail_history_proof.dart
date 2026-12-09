// ABOUTME: Bridges a capped stored replay with history on the same live request.
// ABOUTME: Rejects evidence crossing a relay, socket, request or lifecycle boundary.
import 'package:nostr_sdk/subscription.dart';

typedef _Request = (int, int, SubscriptionRelayCoverageState, bool);

/// A full history walk begun after EOSE can fill a stored replay's gap.
///
/// NIP-01 keeps the same REQ serving new matching events after EOSE, even when
/// its initial answer was limited. History covers every stored timestamp while
/// that continuous request covers arrivals during and after the walk. Only a
/// complete walk with no gaps may call [confirmHistory]; applied callback counts
/// remain the owning service's separate readiness requirement.
class ModerationLabelTailHistoryProof {
  Map<String, _Request?> _requests = {};
  final _authors = <String>{};
  bool _connected = false;
  bool _recoveryRequested = false;
  int _epoch = 0;

  /// Observes current required requests, invalidating proofs when they change.
  void observe(
    SubscriptionCoverage? coverage, {
    required Set<String> requiredRelays,
    required bool connected,
  }) {
    final requests = {
      for (final url in requiredRelays)
        url: switch (coverage?.relays[url]) {
          final relay? => (
            relay.connectionGeneration,
            relay.requestRevision,
            relay.state,
            relay.storedEventsComplete,
          ),
          null => null,
        },
    };
    if (connected != _connected ||
        requests.length != _requests.length ||
        requests.entries.any(
          (entry) =>
              !_requests.containsKey(entry.key) ||
              _requests[entry.key] != entry.value,
        )) {
      reset();
    }
    _requests = requests;
    _connected = connected;
  }

  bool get _settled =>
      _connected &&
      _requests.isNotEmpty &&
      _requests.values.every(
        (request) =>
            request?.$3 == SubscriptionRelayCoverageState.complete ||
            request?.$3 == SubscriptionRelayCoverageState.possiblyCapped,
      );

  /// Captures only requests whose stored phase ended before this read starts.
  int? beginHistory() => _settled ? _epoch : null;

  /// Whether this author still lacks a post-EOSE history proof in this epoch.
  bool needsHistory(String author) => !_authors.contains(author);

  /// One replay deadline starts recovery for this request epoch's whole cohort.
  bool get needsReplayDeadline => !_recoveryRequested;

  /// Preserves completed proofs and healthy reads while the cohort recovers.
  /// Individual history failures retry through their owner's bounded queue.
  bool beginRecovery() {
    if (_recoveryRequested) return false;
    _recoveryRequested = true;
    return true;
  }

  /// Certifies a complete history walk only against its unchanged live request.
  bool confirmHistory(String author, int? started, Set<String> coveredRelays) {
    if (started == null ||
        started != _epoch ||
        !_settled ||
        !_requests.keys.every(coveredRelays.contains)) {
      return false;
    }
    _authors.add(author);
    return true;
  }

  /// Exhaustive stored answers stand alone; others need every author bridged.
  bool covers(Set<String> authors) =>
      _settled &&
      _requests.values.every(
        (request) =>
            (request!.$3 == SubscriptionRelayCoverageState.complete &&
                request.$4) ||
            authors.isNotEmpty && authors.every(_authors.contains),
      );

  /// Retires history evidence when its owner reloads or removes a labeler.
  void forget(String author) => _authors.remove(author);

  /// Retires all in-flight and completed evidence when the tail is replaced.
  void reset() {
    _epoch++;
    _authors.clear();
    _requests = {};
    _connected = false;
    _recoveryRequested = false;
  }
}
