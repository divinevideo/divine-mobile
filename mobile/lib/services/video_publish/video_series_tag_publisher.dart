// ABOUTME: Names a series in one of its creator's published videos, so the
// ABOUTME: video can join that series after it was posted (#11408).

import 'package:models/models.dart'
    show NIP71VideoKinds, VideoEvent, videoSeriesTagMarker;
import 'package:nostr_client/nostr_client.dart' show Nip89ClientTag;
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_publish/video_event_tags.dart';
import 'package:openvine/utils/newest_video_revision.dart';
import 'package:openvine/utils/nostr_replacement_timestamp.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart'
    show LatestVideoRevision, VideoRevisionFloor;

/// Republishes a video with the `a` tag that names the series it is an
/// episode of, the tag a video posted into a series goes out with.
///
/// The replacement keeps the newest revision's content and metadata (see
/// [newestVideoRevision]), preserves its display date, and uses the current
/// client attribution preference.
class VideoSeriesTagPublisher {
  const VideoSeriesTagPublisher({
    required AuthService authService,
    required SignedEventRelayPublisher relayPublisher,
    required PersonalEventCacheService personalEventCache,
    required VideoEventService videoEventService,
    required Future<LatestVideoRevision> Function(
      String addressableId, {
      VideoRevisionFloor? notOlderThan,
    })
    readLatestRevision,
  }) : _authService = authService,
       _relayPublisher = relayPublisher,
       _personalEventCache = personalEventCache,
       _videoEventService = videoEventService,
       _readLatestRevision = readLatestRevision;

  static const _logName = 'VideoSeriesTagPublisher';

  final AuthService _authService;
  final SignedEventRelayPublisher _relayPublisher;
  final PersonalEventCacheService _personalEventCache;
  final VideoEventService _videoEventService;
  final Future<LatestVideoRevision> Function(
    String addressableId, {
    VideoRevisionFloor? notOlderThan,
  })
  _readLatestRevision;

  /// Makes [video] name the series at [seriesCoordinate]
  /// (`30005:<pubkey>:<d-tag>`) in place of any other, and returns whether
  /// its newest revision now does. A video that already does is not
  /// published again. [allowMove] must approve the source series named by the
  /// signed revision before those tags can be replaced.
  ///
  /// Returns false, having published nothing a relay took, when [video] is
  /// not the signed-in account's, when no revision of it can be built from,
  /// when the newest one is a video reply or not a kind-34236 video, which no
  /// series counts as an episode, or when signing or publishing fails.
  Future<bool> publish(
    VideoEvent video,
    String seriesCoordinate, {
    Future<bool> Function(Set<String> sourceIds)? allowMove,
  }) async {
    bool ownsVideo() => _authService.currentPublicKeyHex == video.pubkey;
    final address = video.addressableId;
    if (!ownsVideo()) {
      _logNotPublished(address, "it is not the signed-in account's");
      return false;
    }
    // The reason a revision is missing is logged where it is looked up.
    final latest = await newestVideoRevision(
      _readLatestRevision,
      video,
      logName: _logName,
      cachedEvent: _personalEventCache.getEventById,
    );
    if (latest == null) return false;
    // The copy in hand passed this already, but another device can have
    // replaced the video since.
    if (latest.kind != NIP71VideoKinds.addressableShortVideo ||
        VideoEvent.fromNostrEvent(latest, permissive: true).isVideoReply) {
      _logNotPublished(address, 'its newest revision cannot be an episode');
      return false;
    }

    final seriesTags = latest.tags.where(_isSeriesTag).toList();
    if (seriesTags.length == 1 && seriesTags.single[1] == seriesCoordinate) {
      return true;
    }
    final ownSeriesPrefix = '30005:${video.pubkey}:';
    final sourceIds = {
      for (final tag in seriesTags)
        if (tag[1] != seriesCoordinate &&
            tag[1].startsWith(ownSeriesPrefix) &&
            tag[1].length > ownSeriesPrefix.length)
          tag[1].substring('30005:'.length),
    };
    if (sourceIds.isNotEmpty &&
        (allowMove == null || !await allowMove(sourceIds))) {
      _logNotPublished(address, 'its source series was not confirmed');
      return false;
    }
    // The parser uses the last date value. An absent or unreadable date
    // falls back to the original event timestamp so the video stays in place.
    final date = latest.tags.where(_isPublishedAt).lastOrNull;
    final keepDate =
        date != null && date.length >= 2 && int.tryParse(date[1]) != null;
    final tags = [
      for (final tag in Nip89ClientTag.withoutClientTag(latest.tags))
        if (!_isSeriesTag(tag) && (keepDate || !_isPublishedAt(tag)))
          List<String>.from(tag),
      if (!keepDate) ['published_at', '${latest.createdAt}'],
    ];
    addVideoSeriesTag(tags, seriesCoordinate);

    if (!ownsVideo()) {
      _logNotPublished(address, 'the signed-in account changed');
      return false;
    }
    final event = await _authService.createAndSignEvent(
      kind: latest.kind,
      content: latest.content,
      tags: tags,
      createdAt: nextReplacementCreatedAtAfter(latest.createdAt),
    );
    if (event == null || event.pubkey != video.pubkey || !ownsVideo()) {
      _logNotPublished(address, 'it could not be signed');
      return false;
    }
    if (await _relayPublisher.publishViaWebSocket(event) !=
        EventPublishOutcome.published) {
      _logNotPublished(address, 'no relay accepted it');
      return false;
    }
    if (ownsVideo()) {
      _personalEventCache.cacheUserEvent(event);
      _videoEventService.updateVideoEvent(
        VideoEvent.fromNostrEvent(event, permissive: true),
      );
    }
    return true;
  }

  static bool _isSeriesTag(List<String> tag) =>
      tag.length >= 4 && tag[0] == 'a' && tag[3] == videoSeriesTagMarker;

  static bool _isPublishedAt(List<String> tag) =>
      tag.firstOrNull == 'published_at';

  void _logNotPublished(String? address, String why) => Log.warning(
    'Video $address was not republished into a series: $why',
    name: _logName,
    category: LogCategory.video,
  );
}
