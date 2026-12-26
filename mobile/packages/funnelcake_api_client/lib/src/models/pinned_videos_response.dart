import 'package:models/models.dart';

/// A creator's pinned profile videos from
/// `GET /api/users/{pubkey}/pinned-videos`.
class PinnedVideosResponse {
  /// Creates a parsed pinned-videos response.
  const PinnedVideosResponse({
    required this.coordinates,
    required this.videos,
  });

  /// The pinned video coordinates (`34236:<pubkey>:<d>`) as the creator's
  /// pin list stores them, in list order.
  final List<String> coordinates;

  /// The pinned videos the API can show, in list order. A coordinate without
  /// a video here was deleted, is hidden, or is not indexed.
  final List<VideoStats> videos;
}
