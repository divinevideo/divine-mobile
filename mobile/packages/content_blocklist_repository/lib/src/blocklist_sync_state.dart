// ABOUTME: Durable account-scoped block provenance and migration ownership.
// ABOUTME: Keeps local-only upgrade holds out of every published Nostr list.

import 'dart:convert';

/// Internal recovery record, persisted atomically before journals are retired.
class BlocklistSyncState {
  /// Creates an empty record for an account without prior metadata.
  BlocklistSyncState();

  /// Rejects unknown versions and malformed records rather than losing holds.
  factory BlocklistSyncState.decode(String encoded) {
    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic> ||
        decoded['version'] != 1 ||
        !decoded.containsKey('remaining') ||
        !decoded.containsKey('relaySnapshot')) {
      throw const FormatException('Unknown blocklist sync state');
    }
    Set<String> strings(Object? value) {
      if (value is! List || value.any((item) => item is! String)) {
        throw const FormatException('Invalid blocklist cohort');
      }
      return value.cast<String>().toSet();
    }

    Map<String, T> entries<T>(Object? value) {
      if (value is! Map<String, dynamic> ||
          value.values.any((item) => item is! T)) {
        throw const FormatException('Invalid blocklist decisions');
      }
      return value.cast<String, T>();
    }

    return BlocklistSyncState()
      ..remaining = decoded['remaining'] == null
          ? null
          : strings(decoded['remaining'])
      ..relaySnapshot = decoded['relaySnapshot'] == null
          ? null
          : strings(decoded['relaySnapshot'])
      ..provisionalMutes.addAll(
        decoded.containsKey('provisionalMutes')
            ? strings(decoded['provisionalMutes'])
            : const <String>{},
      )
      ..relayEstablished.addAll(strings(decoded['relayEstablished']))
      ..localDecisions.addAll(entries<bool>(decoded['localDecisions']))
      ..accountedBlocks.addAll(entries<int>(decoded['accountedBlocks']))
      ..accountedUnblocks.addAll(entries<int>(decoded['accountedUnblocks']));
  }

  /// Null before legacy discovery; otherwise the unaccounted migration cohort.
  Set<String>? remaining;

  /// Confirmed public mute-list base, retained when relays report absence.
  Set<String>? relaySnapshot;

  /// Additive hides from signed deliveries awaiting an exhaustive read.
  /// These never establish provenance or authorize a replacement publish.
  final Set<String> provisionalMutes = {};

  /// Monotonic provenance distinguishes relay snapshots from upgrade caches.
  final Set<String> relayEstablished = {};

  /// True holds locally; false prevents stale caches restoring a lifted hold.
  final Map<String, bool> localDecisions = {};

  /// Exact acknowledged block timestamps and future edit ordering floors.
  final Map<String, int> accountedBlocks = {};

  /// Exact acknowledged unblock timestamps and future edit ordering floors.
  final Map<String, int> accountedUnblocks = {};

  /// Copies the committed record for one isolated persistence transaction.
  BlocklistSyncState copy() => BlocklistSyncState()
    ..remaining = remaining == null ? null : Set.of(remaining!)
    ..relaySnapshot = relaySnapshot == null ? null : Set.of(relaySnapshot!)
    ..provisionalMutes.addAll(provisionalMutes)
    ..relayEstablished.addAll(relayEstablished)
    ..localDecisions.addAll(localDecisions)
    ..accountedBlocks.addAll(accountedBlocks)
    ..accountedUnblocks.addAll(accountedUnblocks);

  /// Produces one atomic recovery record.
  String encode() => jsonEncode({
    'version': 1,
    'remaining': remaining?.toList(),
    'relaySnapshot': relaySnapshot?.toList(),
    'provisionalMutes': provisionalMutes.toList(),
    'relayEstablished': relayEstablished.toList(),
    'localDecisions': localDecisions,
    'accountedBlocks': accountedBlocks,
    'accountedUnblocks': accountedUnblocks,
  });
}
