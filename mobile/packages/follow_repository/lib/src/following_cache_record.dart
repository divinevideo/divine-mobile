// ABOUTME: Versioned codec for the following-list SharedPreferences cache.
// ABOUTME: Keeps repository and app bootstrap readers on one storage contract.

import 'dart:convert';

/// The SharedPreferences record used to bootstrap the signed-in user's
/// following list before the repository is available.
final class FollowingCacheRecord {
  FollowingCacheRecord({
    required List<String> pubkeys,
    this.createdAt,
    this.eventId,
    this.broadcastPending = false,
    List<String> pendingAdded = const [],
    List<String> pendingRemoved = const [],
    this.needsMigration = false,
  }) : pubkeys = List.unmodifiable(pubkeys),
       pendingAdded = List.unmodifiable(pendingAdded),
       pendingRemoved = List.unmodifiable(pendingRemoved);

  /// Decode both the legacy bare-array format and the current envelope.
  factory FollowingCacheRecord.decode(String encoded) {
    final decoded = jsonDecode(encoded);
    if (decoded is List) {
      return FollowingCacheRecord(
        pubkeys: decoded.cast<String>(),
        needsMigration: true,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Following cache must be a list or object');
    }

    final rawPubkeys = decoded['pubkeys'];
    if (rawPubkeys is! List) {
      throw const FormatException('Following cache is missing pubkeys');
    }

    final broadcastPending = decoded['broadcast_pending'] == true;
    final rawPendingAdded = decoded['pending_added'];
    final rawPendingRemoved = decoded['pending_removed'];

    return FollowingCacheRecord(
      pubkeys: rawPubkeys.cast<String>(),
      createdAt: decoded['created_at'] as int?,
      eventId: decoded['id'] as String?,
      broadcastPending: broadcastPending,
      pendingAdded: broadcastPending && rawPendingAdded is List
          ? rawPendingAdded.whereType<String>().toList()
          : const [],
      pendingRemoved: broadcastPending && rawPendingRemoved is List
          ? rawPendingRemoved.whereType<String>().toList()
          : const [],
      needsMigration: decoded['v'] != currentVersion,
    );
  }

  /// Schema version written by current clients.
  static const currentVersion = 2;

  /// SharedPreferences key for [pubkey].
  static String storageKey(String pubkey) => 'following_list_$pubkey';

  final List<String> pubkeys;
  final int? createdAt;
  final String? eventId;

  /// Whether a local follow/unfollow broadcast was withheld after an
  /// inconclusive pre-publish read and still needs to be flushed to relays.
  final bool broadcastPending;

  /// Follows added locally that have not yet been published to relays.
  final List<String> pendingAdded;

  /// Follows removed locally that have not yet been published to relays.
  final List<String> pendingRemoved;

  /// Whether reading this record should rewrite it in the current format.
  final bool needsMigration;

  /// Encode the current versioned envelope.
  String encode() => jsonEncode({
    'v': currentVersion,
    'created_at': createdAt,
    'id': eventId,
    'pubkeys': pubkeys,
    if (broadcastPending) 'broadcast_pending': true,
    if (broadcastPending && pendingAdded.isNotEmpty)
      'pending_added': pendingAdded,
    if (broadcastPending && pendingRemoved.isNotEmpty)
      'pending_removed': pendingRemoved,
  });
}
