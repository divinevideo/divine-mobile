// ABOUTME: Distinguishes a failed required API read from a successful answer.

/// A video read that required the API could not reach a usable answer.
///
/// The caller must retry rather than interpret this as missing videos. The
/// relays are not asked instead.
class VideoApiReadUnavailableException implements Exception {
  /// Creates a retryable API read failure.
  const VideoApiReadUnavailableException();
}
