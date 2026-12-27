// ABOUTME: Selects a stable new-account Home experiment and rearranges only
// ABOUTME: videos that already passed the For You page's filters.

import 'package:models/models.dart';

/// The independent second pubkey byte keeps the server exploration experiment
/// (first byte) equally likely in both groups. Invalid keys never participate.
bool? openingTreatment(String? viewer, int percent) {
  if (percent <= 0 ||
      percent > 100 ||
      viewer == null ||
      !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(viewer)) {
    return null;
  }
  return int.parse(viewer.substring(2, 4), radix: 16) < percent * 256 ~/ 100;
}

/// A bounded reordering of the first page. Never import items from another
/// surface, replace a clip or change what the pagination cursor covers.
List<VideoEvent> openingFeed(
  List<VideoEvent> page, {
  required int nowSeconds,
  required bool Function(String) reduced,
  int first = 0,
  ClassicFeedInteraction? feedback,
}) {
  final pool = page.take(30).toList();
  final end = pool.length.clamp(0, 10);
  if (first >= end || first < 0) return page;
  final previous = page.take(first);
  final anchor = feedback == null
      ? null
      : previous.where((v) => v.id == feedback.videoId).firstOrNull;
  if (feedback != null && anchor == null) return page;
  final tags = anchor?.hashtags.take(8).map((t) => t.toLowerCase()).toSet();
  final negative =
      feedback?.signal == ClassicFeedSignal.skip ||
      feedback?.signal == ClassicFeedSignal.less;
  final creators = previous.map((v) => v.pubkey).toSet();
  final eligible = <String, bool>{};
  final earned = <String>{};
  for (final v in pool.skip(first)) {
    if (v.isFlaggedContent ||
        v.warnLabels.isNotEmpty ||
        v.contentWarningLabels.isNotEmpty ||
        v.moderationLabels.isNotEmpty ||
        v.moderationStatus != null ||
        v.isRepost ||
        v.rawTags.containsKey('ai_source') ||
        v.rawTags.containsKey('l') ||
        v.nostrEventTags.any((tag) => tag.isNotEmpty && tag.first == 'l') ||
        (v.expirationTimestamp ?? nowSeconds + 1) <= nowSeconds ||
        reduced(v.pubkey)) {
      continue;
    }
    if (v.isVerifiedArchive && (v.originalLoops ?? 0) > 0) {
      eligible[v.id] = true;
    } else if (!v.isVerifiedArchive &&
        !v.isOriginalVine &&
        !v.isArchiveVerificationUnknown &&
        v.originalLoops == null &&
        v.createdAt <= nowSeconds &&
        v.createdAt >= nowSeconds - const Duration(days: 7).inSeconds) {
      final views = int.tryParse(v.rawTags['views'] ?? '');
      if (views != null && views >= 0 && views < 100) {
        eligible[v.id] = false;
        // Give promising clips a second opportunity before retirement.
        // Counts are hints, never proof of unique or independent viewers.
        if (views >= 10 && (v.nostrLikeCount ?? 0) >= 2) earned.add(v.id);
      }
    }
  }
  // Preserve server order within each group. Reserve at most two places
  // for little-seen uploads. Unfilled places retain normal recommendations.
  for (var i = first; i < end; i++) {
    final archive = i != 3 && i != 8;
    var best = -1;
    var score = -1;
    for (var j = i; j < pool.length; j++) {
      final v = pool[j];
      if (eligible[v.id] != archive || creators.contains(v.pubkey)) continue;
      final match =
          anchor != null &&
          (v.pubkey == anchor.pubkey ||
              v.hashtags.take(8).any((t) => tags!.contains(t.toLowerCase())));
      if (match && negative) continue;
      // Position four prefers early exposure, nine prefers follow-up.
      final followUp = !archive && (earned.contains(v.id) == (i == 8));
      final candidate = (match ? 2 : 0) + (followUp ? 1 : 0);
      if (candidate > score) {
        best = j;
        score = candidate;
      }
    }
    if (best > i) {
      final pick = pool.removeAt(best);
      pool.insert(i, pick);
    }
    creators.add(pool[i].pubkey);
  }
  return [...pool, ...page.skip(pool.length)];
}
