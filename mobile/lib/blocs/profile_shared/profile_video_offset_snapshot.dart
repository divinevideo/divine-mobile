// ABOUTME: Shared CacheSync payload for the profile video tabs the API pages.
// ABOUTME: Captures the resolved scrolled-through window + where the next page
// ABOUTME: starts, so the Videos and Collabs tabs render instantly on reopen.

import 'dart:convert';
import 'dart:math' as math;

import 'package:models/models.dart';
import 'package:openvine/blocs/profile_shared/profile_snapshot_window.dart';

/// A point-in-time snapshot of a profile video tab that the API pages.
///
/// Unlike [ProfileVideoListSnapshot] there is no client-side ID list — the
/// author feed is paged by the time videos were signed, and [nextBefore] is
/// where the next page starts.
///
/// Holds the resolved videos (unfiltered source — blocklist/content filters are
/// re-applied on every emit) so reopening restores the full scrolled window
/// without a relay round-trip.
class ProfileVideoOffsetSnapshot {
  const ProfileVideoOffsetSnapshot({
    required this.videos,
    required this.nextBefore,
    required this.totalVideoCount,
    required this.hasMoreContent,
  });

  /// Deserializes from a JSON string produced by [toJson].
  factory ProfileVideoOffsetSnapshot.fromJson(String json) {
    final data = jsonDecode(json) as Map<String, dynamic>;
    final videos = (data['videos'] as List<dynamic>? ?? const [])
        .map((e) => VideoEvent.fromJson(e as Map<String, dynamic>))
        .toList();
    return ProfileVideoOffsetSnapshot(
      videos: videos,
      nextBefore: data['nextBefore'] as int?,
      totalVideoCount: data['totalVideoCount'] as int?,
      hasMoreContent: data['hasMoreContent'] as bool? ?? false,
    );
  }

  /// Builds a snapshot capped to [ProfileSnapshotWindow.maxItems].
  ///
  /// Keeps the most recently signed videos, in their order: the API pages by
  /// signed time, so those are the ones it lists first. [nextBefore] moves up
  /// to the newest dropped video, so that a load-more after reopen brings the
  /// dropped ones again. When videos are dropped, [hasMoreContent] is forced
  /// `true`.
  factory ProfileVideoOffsetSnapshot.capped({
    required List<VideoEvent> videos,
    required int? nextBefore,
    required int? totalVideoCount,
    required bool hasMoreContent,
  }) {
    const max = ProfileSnapshotWindow.maxItems;
    if (videos.length <= max) {
      return ProfileVideoOffsetSnapshot(
        videos: videos,
        nextBefore: nextBefore,
        totalVideoCount: totalVideoCount,
        hasMoreContent: hasMoreContent,
      );
    }
    final bySignedTime = [...videos]
      ..sort((a, b) => b.nostrCreatedAt.compareTo(a.nostrCreatedAt));
    final kept = bySignedTime.take(max).toSet();
    final newestDropped = bySignedTime[max].nostrCreatedAt;
    return ProfileVideoOffsetSnapshot(
      videos: videos.where(kept.contains).toList(),
      nextBefore: nextBefore == null
          ? null
          : math.max(nextBefore, newestDropped + 1),
      totalVideoCount: totalVideoCount,
      hasMoreContent: true,
    );
  }

  /// The resolved videos, ordered newest-first (unfiltered source).
  final List<VideoEvent> videos;

  /// The next page holds the videos signed before this time, in Unix seconds.
  ///
  /// `null` when the list was paged from the relays or its end is not known to
  /// be free of gaps, and in lists saved by versions that paged by position:
  /// the Videos tab then goes on below the first page. The Collabs tab always
  /// saves `null` and pages from the first page again.
  final int? nextBefore;

  /// Total videos for this author (from the REST `X-Total-Count` header).
  final int? totalVideoCount;

  /// Whether more videos remain beyond the loaded window.
  final bool hasMoreContent;

  /// Serializes to a JSON string for cache storage.
  String toJson() => jsonEncode({
    'videos': videos.map((v) => v.toJson()).toList(),
    'nextBefore': nextBefore,
    'totalVideoCount': totalVideoCount,
    'hasMoreContent': hasMoreContent,
  });
}
