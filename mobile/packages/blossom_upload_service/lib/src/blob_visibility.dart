/// Who may fetch a file from Divine's media server.
enum BlobVisibility {
  /// Only the account that uploaded it.
  owner,

  /// Everyone.
  public,
}

/// What the media server did with a visibility change.
enum BlobVisibilityResult {
  /// The file now has the requested visibility.
  changed,

  /// Another account uploaded the same bytes, so the file stays public.
  shared,

  /// The server does not hold the file, or no longer serves it.
  notFound,

  /// The server stored the visibility change (503), but cached copies are
  /// still clearing after retries.
  pendingPurge,

  /// The server refused, or no answer arrived. Try again.
  failed,
}
