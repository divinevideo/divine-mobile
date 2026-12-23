import 'package:models/models.dart';

/// Response model for the author videos endpoint
/// (`/api/users/:pubkey/videos`).
///
/// Pairs the paginated video results with the total count reported by the
/// `X-Total-Count` response header so callers can drive infinite-scroll UI.
class VideosByAuthorResponse {
  /// Creates a parsed response for an author videos page.
  const VideosByAuthorResponse({
    required this.videos,
    this.rawItemCount,
    this.totalCount,
    this.nextOffset,
    this.hasMore,
  });

  /// The videos returned for this page.
  final List<VideoStats> videos;

  /// Page size before filtering entries without an ID or media URL.
  /// Legacy arrays have no has-more flag, so use this to detect a full page.
  final int? rawItemCount;

  /// Total number of videos by this author (from `X-Total-Count` header).
  ///
  /// May be `null` if the server does not include the header.
  final int? totalCount;

  /// Server-provided offset for the next page when using v2 envelope
  /// pagination.
  final int? nextOffset;

  /// Server-provided "has more" flag from the v2 envelope.
  final bool? hasMore;
}
