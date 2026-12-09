// ABOUTME: Exact relay-confirmed membership, separate from optimistic follows.
// ABOUTME: Carries account and selected kind-3 provenance for policy consumers.

/// A whole selected contact list that this session received or published.
final class ConfirmedFollowingSnapshot {
  ConfirmedFollowingSnapshot({
    required this.ownerPubkey,
    required this.eventId,
    required this.createdAt,
    required Iterable<String> pubkeys,
  }) : pubkeys = List.unmodifiable(pubkeys);
  final String ownerPubkey;
  final String eventId;
  final int createdAt;
  final List<String> pubkeys;
}
