// ABOUTME: Posts a video that was kept for its creator alone until now.
// ABOUTME: Signs it again with the current time, so it is posted as new.

import 'package:models/models.dart' show VideoEvent;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/utils/newest_video_revision.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart'
    show LatestVideoRevision, VideoRevisionFloor;

/// Posts videos whose signed event only the server kept so far.
class PrivatePostPublisher {
  /// [readRevision] reads the video from the servers, [broadcast] sends a
  /// signed event to the relays, and [recordPublish] makes a confirmed one
  /// visible in the app; see `VideosRepository` and `VideoEventPublisher`.
  const PrivatePostPublisher({
    required AuthService authService,
    required Future<LatestVideoRevision> Function(
      String addressableId, {
      VideoRevisionFloor? notOlderThan,
    })
    readRevision,
    required Future<EventPublishOutcome> Function(Event event) broadcast,
    required Future<void> Function(Event event) recordPublish,
  }) : _authService = authService,
       _readRevision = readRevision,
       _broadcast = broadcast,
       _recordPublish = recordPublish;

  static const String _logName = 'PrivatePostPublisher';

  final AuthService _authService;
  final Future<LatestVideoRevision> Function(
    String addressableId, {
    VideoRevisionFloor? notOlderThan,
  })
  _readRevision;
  final Future<EventPublishOutcome> Function(Event event) _broadcast;
  final Future<void> Function(Event event) _recordPublish;

  /// Posts the video of [kept] and returns whether it is public now.
  ///
  /// Feeds order posts by their time, and the video is new to everyone else.
  /// One that another device posted in the meantime is left as it is, or an
  /// edit made there would be lost.
  Future<bool> publish(Event kept) async {
    final posted = await newestVideoRevision(
      _readRevision,
      VideoEvent.fromNostrEvent(kept, permissive: true),
      logName: _logName,
    );
    if (posted != null) return true;

    final now =
        DateTime.now().millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond;
    final event = await _authService.createAndSignEvent(
      kind: kept.kind,
      content: kept.content,
      tags: [
        for (final tag in kept.tags)
          if (tag.firstOrNull == 'published_at')
            ['published_at', '$now']
          else
            tag,
      ],
      createdAt: now,
    );
    if (event == null || event.pubkey != kept.pubkey) return false;
    if (await _broadcast(event) != EventPublishOutcome.published) return false;
    Log.info(
      'Posted video ${event.id}, which was private until now',
      name: _logName,
      category: LogCategory.video,
    );
    await _recordPublish(event);
    return true;
  }
}
