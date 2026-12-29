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

  /// The server stored or may have stored the visibility change (for example
  /// 503 while cached copies clear, a 5xx response, a timeout, or a dropped
  /// response after sending).
  pendingPurge,

  /// The request did not apply (signed out, refused with 4xx, or failed to
  /// connect before sending). Try again.
  failed,
}
