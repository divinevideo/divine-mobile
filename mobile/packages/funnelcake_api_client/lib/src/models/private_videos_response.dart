/// Engagement a hidden video kept.
class PrivateVideoStats {
  /// Creates the counts of one hidden video.
  const PrivateVideoStats({
    this.reactions = 0,
    this.comments = 0,
    this.reposts = 0,
    this.views = 0,
  });

  /// Parses the counts, reading an absent or malformed one as 0.
  factory PrivateVideoStats.fromJson(Map<String, dynamic> json) {
    int count(String key) => (json[key] as num?)?.toInt() ?? 0;
    return PrivateVideoStats(
      reactions: count('reactions'),
      comments: count('comments'),
      reposts: count('reposts'),
      views: count('views'),
    );
  }

  /// How many likes the video has.
  final int reactions;

  /// How many comments the video has.
  final int comments;

  /// How many reposts the video has.
  final int reposts;

  /// How often the video was watched.
  final int views;
}

/// One of the signed-in account's videos that it hides from others.
class PrivateVideoEntry {
  /// Creates a hidden video.
  const PrivateVideoEntry({
    required this.event,
    required this.hiddenAt,
    this.stats = const PrivateVideoStats(),
    this.isPosted = true,
  });

  /// Parses one entry, throwing when the signed event is missing.
  factory PrivateVideoEntry.fromJson(Map<String, dynamic> json) {
    final event = json['event'];
    if (event is! Map<String, dynamic>) {
      throw const FormatException('Private video without its event');
    }
    final stats = json['stats'];
    return PrivateVideoEntry(
      event: event,
      hiddenAt: (json['hidden_at'] as num?)?.toInt() ?? 0,
      stats: stats is Map<String, dynamic>
          ? PrivateVideoStats.fromJson(stats)
          : const PrivateVideoStats(),
      isPosted: json['posted'] as bool? ?? true,
    );
  }

  /// The signed Nostr event as JSON.
  final Map<String, dynamic> event;

  /// When the video was hidden, in Unix seconds.
  final int hiddenAt;

  /// The engagement it kept.
  final PrivateVideoStats stats;

  /// Whether the video was posted before it was hidden. False for one the
  /// server keeps without ever having published it.
  final bool isPosted;
}

/// A page of the account's hidden videos, last hidden first.
class PrivateVideosResponse {
  /// Creates a page of hidden videos.
  const PrivateVideosResponse({required this.videos, this.nextCursor});

  /// Parses a page.
  factory PrivateVideosResponse.fromJson(Map<String, dynamic> json) {
    final videos = json['videos'];
    if (videos is! List) {
      throw const FormatException('Private videos without a list');
    }
    return PrivateVideosResponse(
      videos: [
        for (final entry in videos)
          PrivateVideoEntry.fromJson(entry as Map<String, dynamic>),
      ],
      nextCursor: json['next_cursor'] as String?,
    );
  }

  /// The hidden videos on this page.
  final List<PrivateVideoEntry> videos;

  /// Where the next page starts, or null on the last one.
  final String? nextCursor;
}
