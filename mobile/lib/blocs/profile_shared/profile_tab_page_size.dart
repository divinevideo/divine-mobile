// ABOUTME: Shared page size for the cached profile tab grids
// ABOUTME: Sized so one page covers about two viewports of a 3-column grid

/// Items fetched per page by the Liked / Reposts / Saved / Collabs tabs.
abstract class ProfileTabPagination {
  /// These tabs render a 3-column square grid, so a phone viewport shows
  /// roughly six rows — about 18 items. A page must cover clearly more than
  /// one viewport: `ScrollPaginationMixin` requests the next page 1.5
  /// viewports before the bottom, so a one-viewport page would leave the grid
  /// permanently mid-fetch and keep the loading-more spinner in view. Twelve
  /// rows gives the prefetch enough headroom to land before the user gets
  /// there.
  static const int pageSize = 36;

  /// How many pages in a row may bring no video to show before the collabs
  /// list ends.
  ///
  /// The next page is asked for right after such a page, so a server that never
  /// gets further would be asked forever. High enough that a long run of hidden
  /// videos does not cut the list short.
  static const int maxEmptyPages = 10;
}
