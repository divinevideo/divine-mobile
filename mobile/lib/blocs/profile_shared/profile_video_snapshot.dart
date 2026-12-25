// ABOUTME: Shared CacheSync payload for profile video tabs paged by the API.
// ABOUTME: Captures the resolved scrolled-through window + where the next page
// ABOUTME: starts, so the Videos and Collabs tabs render instantly on reopen.

import 'dart:convert';
import 'dart:math' as math;

import 'package:models/models.dart';
import 'package:openvine/blocs/profile_shared/profile_snapshot_window.dart';

/// A point-in-time snapshot of a profile video tab paged by the API.
///
/// Unlike [ProfileVideoListSnapshot] there is no client-side ID list — the
/// author feed is paged by the time videos were signed, and [nextBefore] is
/// where the next page starts.
///
/// Holds the resolved videos (unfiltered source — blocklist/content filters are
/// re-applied on every emit) so reopening restores the full scrolled window
/// without a relay round-trip.
class ProfileVideoSnapshot {
  const ProfileVideoSnapshot({
    required this.videos,
    required this.nextBefore,
    required this.totalVideoCount,
    required this.hasMoreContent,
    this.newestListed,
  });

  /// Deserializes from a JSON string produced by [toJson].
  factory ProfileVideoSnapshot.fromJson(String json) {
    final data = jsonDecode(json) as Map<String, dynamic>;
    final videos = (data['videos'] as List<dynamic>? ?? const [])
        .map((e) => VideoEvent.fromJson(e as Map<String, dynamic>))
        .toList();
    return ProfileVideoSnapshot(
      videos: videos,
      nextBefore: data['nextBefore'] as int?,
      totalVideoCount: data['totalVideoCount'] as int?,
      hasMoreContent: data['hasMoreContent'] as bool? ?? false,
      newestListed: data['newestListed'] as int?,
    );
  }

  /// Builds a snapshot capped to [ProfileSnapshotWindow.maxItems].
  ///
  /// Keeps the most recently signed videos, in their order: the ones the API
  /// lists first on the Videos tab. [nextBefore] moves up to the newest dropped
  /// video, so that a load-more after reopen brings the dropped ones again.
  /// When videos are dropped, [hasMoreContent] is forced `true`.
  factory ProfileVideoSnapshot.capped({
    required List<VideoEvent> videos,
    required int? nextBefore,
    required int? totalVideoCount,
    required bool hasMoreContent,
    int? newestListed,
  }) {
    const max = ProfileSnapshotWindow.maxItems;
    if (videos.length <= max) {
      return ProfileVideoSnapshot(
        videos: videos,
        nextBefore: nextBefore,
        totalVideoCount: totalVideoCount,
        hasMoreContent: hasMoreContent,
        newestListed: newestListed,
      );
    }
    final bySignedTime = [...videos]
      ..sort((a, b) => b.nostrCreatedAt.compareTo(a.nostrCreatedAt));
    final kept = bySignedTime.take(max).toSet();
    final newestDropped = bySignedTime[max].nostrCreatedAt;
    return ProfileVideoSnapshot(
      videos: videos.where(kept.contains).toList(),
      nextBefore: nextBefore == null
          ? null
          : math.max(nextBefore, newestDropped + 1),
      totalVideoCount: totalVideoCount,
      hasMoreContent: true,
      newestListed: newestListed,
    );
  }

  /// The resolved videos, ordered newest-first (unfiltered source).
  final List<VideoEvent> videos;

  /// The next page holds the videos signed before this time, in Unix seconds.
  ///
  /// `null` when the list has ended, was paged from the relays or may have a
  /// gap, and in lists saved by versions that paged by offset. The Videos tab
  /// then goes on, if at all, below the first page. The Collabs tab always
  /// saves `null` and pages from the first page again.
  final int? nextBefore;

  /// When the newest video the API had listed was signed, in Unix seconds.
  ///
  /// Between it and [nextBefore] no video is missing. Above it, where only the
  /// relays have added some, there can be. `null` when the API has listed none,
  /// on the Collabs tab, and in lists saved by earlier versions.
  final int? newestListed;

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
    'newestListed': newestListed,
  });
}
