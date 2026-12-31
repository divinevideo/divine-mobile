// ABOUTME: Separates a closed UTC week's totals from current public milestones.
// ABOUTME: Only counts remixes whose credited revision is still visible.

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show AId;
import 'package:openvine/features/creator_analytics/creator_analytics_repository.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stable achievements, never notification events. The existing first-post
/// sender retains sole ownership of its ten-viewer alert.
enum CreatorAchievement { tenViewers, hundredLoops }

class CreatorWeekReport {
  const CreatorWeekReport({
    this.week,
    this.tenViewers = false,
    this.remixes = const [],
    this.previous = const {},
  });

  final CreatorWeek? week;
  final bool tenViewers;
  final Set<CreatorAchievement> previous;
  final List<VideoEvent> remixes;

  Set<CreatorAchievement> get achievements => {
    if (tenViewers && !previous.contains(CreatorAchievement.tenViewers))
      CreatorAchievement.tenViewers,
    if ((week?.loops ?? 0) >= 100 &&
        !previous.contains(CreatorAchievement.hundredLoops))
      CreatorAchievement.hundredLoops,
  };

  int get remixers => remixes.map((video) => video.pubkey).toSet().length;

  bool get isEmpty => week == null && achievements.isEmpty && remixes.isEmpty;
}

/// Reads the videos that credit a clip from the video at [addressableId].
/// `VideoResponsesRepository.fetchRemixesOf` has this signature.
typedef RemixesReader = Future<List<VideoEvent>> Function(
  String addressableId, {
  bool requireComplete,
  int limit,
  List<VideoEvent> Function(List<VideoEvent> remixes)? filter,
});

class CreatorWeekRepository {
  CreatorWeekRepository({
    required this.client,
    required this.fetchRemixesOf,
    required this.filter,
    required this.preferences,
    required this.consentForVideo,
  });

  final SharedPreferences preferences;

  /// Null until remix consent can be read; the report then leaves remixes out.
  final Future<RemixConsent> Function(VideoEvent video)? consentForVideo;
  final FunnelcakeApiClient client;
  final RemixesReader fetchRemixesOf;
  final List<VideoEvent> Function(List<VideoEvent>) filter;

  // Local presentation markers only. The push service separately owns
  // delivery idempotency across devices and installations.
  static const milestonePrefix = 'creator_week_milestones_';
  static String milestoneKey(String owner) => '$milestonePrefix$owner';

  Future<CreatorWeekReport> claimMilestones(
    String owner,
    CreatorWeekReport report,
  ) async {
    final key = milestoneKey(owner);
    final seen = preferences.getStringList(key) ?? const <String>[];
    final fresh = report.achievements.where((a) => !seen.contains(a.name));
    var previous = CreatorAchievement.values
        .where((a) => seen.contains(a.name))
        .toSet();
    if (fresh.isNotEmpty) {
      try {
        final saved = await preferences.setStringList(key, [
          ...seen,
          for (final badge in fresh) badge.name,
        ]);
        if (!saved) previous = CreatorAchievement.values.toSet();
      } on Exception {
        previous = CreatorAchievement.values.toSet();
      }
    }
    return CreatorWeekReport(
      week: report.week,
      tenViewers: report.tenViewers,
      remixes: report.remixes,
      previous: previous,
    );
  }

  // One bulk read for the two public source posts plus their candidate remixes.
  static const int _limit = FunnelcakeApiClient.maxVideosPerBulkRequest - 2;

  Future<CreatorWeekReport> load({
    required String owner,
    required DateTime now,
    required List<VideoEvent> catalog,
    required bool complete,
  }) async {
    CreatorWeek? week;
    try {
      week = await client.getCreatorWeek(pubkey: owner, now: now);
    } on Exception {
      // The independent, current public facts below may still be available.
    }
    final fallback = CreatorWeekReport(week: week);
    final posts = catalog.where((v) => v.pubkey == owner && !v.isRepost);
    if (posts.isEmpty || !complete) return fallback;

    // The compact dashboard catalog is newest first and has no coordinates.
    // Restore only its endpoints, then verify current revisions together.
    final newest = posts.first;
    final oldest = posts.last;
    try {
      final sources = await client.getVideosByIds(
        {newest.id, oldest.id}.toList(),
      );
      final own = [
        for (final row in sources)
          if (row.pubkey == owner &&
              !row.isVerifiedArchive &&
              (row.id == newest.id || row.id == oldest.id))
            row.toVideoEvent(),
      ];
      final source = own.where((v) => v.id == newest.id).firstOrNull;
      final address =
          source != null &&
              await consentForVideo?.call(source) == RemixConsent.allowed
          ? source.addressableId
          : null;
      final remixes = address == null
          ? <VideoEvent>[]
          : await fetchRemixesOf(
              address,
              requireComplete: true,
              limit: _limit + 1,
              filter: filter,
            );
      final candidates = [
        ...own,
        if (remixes.length <= _limit) ...remixes,
      ];
      final coordinates = [
        for (final candidate in candidates)
          if (candidate.addressableId case final String id) ?AId.fromString(id),
      ];
      if (coordinates.isEmpty) return fallback;
      final public = await client.getVideosByCoordinates(coordinates);
      final visible = filter([
        for (final row in public)
          if (row.videoUrl.isNotEmpty) row.toVideoEvent(),
      ]).where((v) => !v.isExpired && !v.isRepost && !v.isFlaggedContent);
      final current = {
        for (final v in visible) v.id: v,
      };
      final firstIsPublic =
          own.any((v) => v.id == oldest.id) &&
          current[oldest.id]?.pubkey == owner;
      final eligible = <VideoEvent>[];
      if (address != null &&
          current[newest.id]?.addressableId == address &&
          remixes.length <= _limit) {
        for (final remix in remixes) {
          final video = current[remix.id];
          if (video != null &&
              video.pubkey != owner &&
              video.pubkey == remix.pubkey &&
              video.clipSourceCredits.any((c) => c.addressableId == address)) {
            eligible.add(video);
          }
        }
      }
      return CreatorWeekReport(
        week: week,
        tenViewers: firstIsPublic && (extractUniqueViewers(oldest) ?? 0) >= 10,
        remixes: eligible,
      );
    } on Exception {
      // Any failed visibility check drops the current facts, never the week.
      return fallback;
    }
  }
}
