// ABOUTME: Marks a video hidden only for want of a proof verdict the backend
// ABOUTME: could not be asked for, so it is not mistaken for a filtered one.

/// Thrown when the content preferences would show a video only with a proof
/// verdict, and the backend could not be asked for one.
///
/// Under "verified only" a relay copy is judged by the backend's verdict. A
/// lookup that failed or timed out is not that verdict: reporting the video
/// as hidden by a setting would send the viewer to change the setting for
/// what is a network failure, and nothing would ask again.
class ProofVerdictUnavailableException implements Exception {
  /// Creates the exception.
  const ProofVerdictUnavailableException();

  @override
  String toString() =>
      'ProofVerdictUnavailableException: the backend could not be asked '
      'for the proof verdict';
}
