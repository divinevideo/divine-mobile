import 'package:models/models.dart';

/// Hydrated video items returned by `GET /api/v2/lists/{pubkey}/{d_tag}/items?include=details`.
class ListItemDetailsResponse {
  /// Creates a parsed page of hydrated list items.
  const ListItemDetailsResponse({
    required this.videos,
    this.nextCursor,
    this.hasMore = false,
  });

  /// Hydrated video items in list order.
  final List<VideoStats> videos;

  /// Opaque cursor for the next page, if any.
  final String? nextCursor;

  /// Whether another page of items is available.
  final bool hasMore;
}
