// ABOUTME: Named constants for community-driven content-warning tagging.
// ABOUTME: Threshold + NIP-32 namespace for viewer-suggested content warnings.

/// Constants for the community content-warning tagging feature (#4771).
///
/// See
/// `docs/superpowers/specs/2026-07-01-community-content-warning-tagging-design.md`.
abstract class CommunityContentWarningConstants {
  /// Distinct Divine-identity authors required before the app surfaces a
  /// community-suggested content warning for a given label.
  ///
  /// Client-side, advisory display threshold only — authoritative
  /// aggregation is tracked as separate backend work under epic #5177.
  static const int displayThreshold = 3;

  /// NIP-32 namespace used for content-warning labels.
  ///
  /// Matches the creator self-labeling namespace used by `ContentLabel`.
  static const String namespace = 'content-warning';

  /// Maximum concurrent name-server identity lookups while aggregating a
  /// video's community labels.
  ///
  /// A video farmed with many throwaway-key labels would otherwise burst one
  /// simultaneous HTTP GET per distinct author; authors are resolved in
  /// bounded chunks instead.
  static const int identityLookupConcurrency = 8;

  /// Bounds the whole label read, including any wait for a query-pool slot.
  /// A deadline leaves the warning unresolved so a later attempt can retry.
  static const Duration queryTimeout = Duration(seconds: 4);

  /// Deadline of the relay read inside [queryTimeout]. It ends first, so a
  /// relay that never answers cannot discard labels the others already sent.
  static const Duration relayReadTimeout = Duration(seconds: 3);

  /// Label reads each preview queue runs at once. Mounted previews and
  /// URL-only list thumbnails each have a queue of this size.
  static const int previewLookupSlots = 2;

  /// Maximum number of videos queried together in one batched NIP-32 relay REQ.
  ///
  /// Keeps an entire visible grid (Explore, Profile, Search) inside a single
  /// relay round-trip while staying well below relay filter-array limits.
  static const int batchLookupMaxVideos = 40;

  /// Videos whose label results are cached at once; the oldest-inserted
  /// result is evicted first.
  static const int labelCacheMaxVideos = 500;
}
