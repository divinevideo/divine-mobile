// ABOUTME: Distinguishes a failed API-only read from a successful empty answer.

/// An API-only video read could not reach a usable API answer.
///
/// The caller must retry rather than interpret this as missing videos. No
/// relay fallback is permitted for an API-only read.
class VideoApiReadUnavailableException implements Exception {
  /// Creates a retryable API-only read failure.
  const VideoApiReadUnavailableException();
}
