/// One public video of a user with its counters, from
/// `GET /api/users/{pubkey}/video-stats`.
class UserVideoStats {
  /// Creates a [UserVideoStats].
  const UserVideoStats({
    required this.id,
    required this.title,
    required this.publishedAt,
    required this.views,
    required this.uniqueViewers,
    required this.reactions,
    required this.comments,
    required this.reposts,
    this.embeddedLikes,
    this.embeddedComments,
    this.embeddedReposts,
  });

  /// Parses one entry of the response.
  factory UserVideoStats.fromJson(Map<String, dynamic> json) {
    int count(String key) => (json[key] as num?)?.toInt() ?? 0;
    return UserVideoStats(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      publishedAt: count('published_at'),
      views: count('views'),
      uniqueViewers: count('unique_viewers'),
      reactions: count('reactions'),
      comments: count('comments'),
      reposts: count('reposts'),
      embeddedLikes: json['embedded_likes'] as int?,
      embeddedComments: json['embedded_comments'] as int?,
      embeddedReposts: json['embedded_reposts'] as int?,
    );
  }

  /// Event id of the video's latest revision.
  final String id;

  /// The video's title; empty when it has none.
  final String title;

  /// When the video was first published, in Unix seconds. An edit keeps it.
  final int publishedAt;

  /// How often the video was watched or downloaded.
  final int views;

  /// How many distinct people watched it in an app.
  final int uniqueViewers;

  /// Number of likes.
  final int reactions;

  /// Number of comments.
  final int comments;

  /// Number of reposts.
  final int reposts;

  /// Archive counters are separate from live engagement. Omission means
  /// this response cannot distinguish a missing archive from known zero.
  final int? embeddedLikes;

  /// Comments at import, when supplied.
  final int? embeddedComments;

  /// Reposts at import, when supplied.
  final int? embeddedReposts;

  /// Whether all three archive baselines are known for this video.
  bool get hasArchiveCounts =>
      embeddedLikes != null &&
      embeddedComments != null &&
      embeddedReposts != null;
}

/// Every public video of a user with its counters, newest first.
class UserVideoStatsResponse {
  /// Creates a parsed video-stats response.
  const UserVideoStatsResponse({required this.videos, this.hasMore = false});

  /// The videos, newest first.
  final List<UserVideoStats> videos;

  /// Whether the user has older videos than one response carries.
  final bool hasMore;
}
