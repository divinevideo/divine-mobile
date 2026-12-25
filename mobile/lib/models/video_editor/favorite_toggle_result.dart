// ABOUTME: What starring or unstarring an effect or a filter did, once saved.

/// What toggling a favourite of an editor picker did, once the repository
/// settled it.
enum FavoriteToggleResult {
  /// The item is a favourite now.
  added,

  /// The item is a favourite no more.
  removed,

  /// The change was not saved, so the favourites are as they were.
  failed,
}
