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
    this.totalCount,
    this.nextOffset,
    this.hasMore,
    this.rowCount,
    this.oldestCreatedAt,
  });

  /// The videos returned for this page.
  final List<VideoStats> videos;

  /// Total number of videos by this author (from `X-Total-Count` header).
  ///
  /// May be `null` if the server does not include the header.
  final int? totalCount;

  /// Server-provided offset for the next page when using v2 envelope
  /// pagination.
  final int? nextOffset;

  /// Server-provided "has more" flag from the v2 envelope.
  final bool? hasMore;

  /// Rows the server sent for this page, including those left out of [videos]
  /// for having no id or media URL.
  ///
  /// Where [hasMore] is `null`, fewer rows than were asked for mean the last
  /// page; fewer [videos] do not.
  final int? rowCount;

  /// The lowest signed `created_at` of the rows the server sent, including
  /// those left out of [videos], or `null` when no row carries one.
  ///
  /// A page that starts at that second goes on where this one ended, also when
  /// videos were added or removed in between.
  final int? oldestCreatedAt;
}
