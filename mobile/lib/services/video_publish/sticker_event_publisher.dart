// ABOUTME: Publishes the events a video's interactive stickers point to: the
// ABOUTME: poll of a poll sticker and the calendar event of an RSVP sticker.

import 'package:models/models.dart' hide PendingUpload, UploadStatus;
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_publish/video_event_tags.dart';
import 'package:poll_repository/poll_repository.dart' show Poll;
import 'package:rsvp_repository/rsvp_repository.dart'
    show CalendarEvent, RsvpException, RsvpRepository, RsvpRestrictedException;
import 'package:unified_logger/unified_logger.dart';

/// Publishes the events of a video's interactive stickers ahead of the video.
class StickerEventPublisher {
  StickerEventPublisher({
    required SignedEventRelayPublisher relayPublisher,
    RsvpRepository Function()? rsvpRepositoryGetter,
  }) : _relayPublisher = relayPublisher,
       _rsvpRepositoryGetter = rsvpRepositoryGetter;

  static const String _logName = 'StickerEventPublisher';

  final SignedEventRelayPublisher _relayPublisher;

  /// The repository an RSVP sticker's calendar event is published through;
  /// without, a video drops its RSVP sticker.
  final RsvpRepository Function()? _rsvpRepositoryGetter;

  /// The poll, quiz or slider sticker among [regions], pointing at [poll]
  /// once that is published for [upload], signed through [authService]; none
  /// when there is no such sticker.
  ///
  /// The poll goes out before the video that points to it, so a viewer never
  /// finds the video without its poll. A poll sticker whose poll is missing,
  /// or of another kind, is left out: there would be nothing to vote on. A
  /// video carries one; any further poll sticker is left out too.
  ///
  /// A scheduled post's poll goes out now, ahead of the post.
  ///
  /// Throws a [PollPublishException] if the poll could not be signed or no
  /// relay took it, and lets an [AccountRestrictedPublishException] through.
  Future<List<VideoStickerRegion>> publishPollOf(
    List<VideoStickerRegion> regions,
    Poll? poll, {
    required PendingUpload upload,
    required AuthService authService,
  }) async {
    final pollRegion = regions
        .where((region) => region.kind.isPoll)
        .firstOrNull;
    if (pollRegion == null) return const [];
    if (poll == null || videoStickerKindOf(poll.kind) != pollRegion.kind) {
      Log.warning(
        'Dropping a ${pollRegion.kind.name} sticker with no poll to publish',
        name: _logName,
        category: LogCategory.video,
      );
      return const [];
    }
    final pollId = await _publishPoll(
      poll,
      upload: upload,
      authService: authService,
    );
    return [pollRegion.withTarget(pollId)];
  }

  /// The RSVP sticker among [regions], pointing at [calendarEvent] once that
  /// is published; none when there is no such sticker.
  ///
  /// The calendar event goes out before the video that points to it, so a
  /// viewer never finds the video without its event. Published again with
  /// the same id, as when the video is edited, it replaces the one before and
  /// keeps the RSVPs on it. An RSVP sticker without its calendar event is
  /// left out: there would be nothing to answer. A video carries one; any
  /// further RSVP sticker is left out too.
  ///
  /// Throws an [RsvpException] if the calendar event could not be published,
  /// an [RsvpRestrictedException] when the account may not plan one.
  Future<List<VideoStickerRegion>> publishCalendarEventOf(
    List<VideoStickerRegion> regions,
    CalendarEvent? calendarEvent,
  ) async {
    final rsvpRegion = regions
        .where((region) => region.kind == VideoStickerKind.rsvp)
        .firstOrNull;
    if (rsvpRegion == null) return const [];
    final repository = _rsvpRepositoryGetter?.call();
    if (calendarEvent == null || repository == null) {
      Log.warning(
        'Dropping an RSVP sticker with no calendar event to publish',
        name: _logName,
        category: LogCategory.video,
      );
      return const [];
    }
    final address = await repository.publishCalendarEvent(calendarEvent);
    Log.info(
      'Published calendar event $address',
      name: _logName,
      category: LogCategory.video,
    );
    return [rsvpRegion.withTarget(address)];
  }

  /// Signs [poll] through [authService] and publishes it, its votes expected
  /// on the trusted relay; the id of its event.
  ///
  /// The poll is stamped with when [upload] began, so an attempt that has to
  /// sign it again, because the post was edited or the video signed with it was
  /// not kept, signs the same event, and the relays keep one poll. An upload
  /// that starts over, or a change to client attribution, signs another.
  ///
  /// Throws a [PollPublishException] if it could not be signed or no relay
  /// took it, and lets an [AccountRestrictedPublishException] through.
  Future<String> _publishPoll(
    Poll poll, {
    required PendingUpload upload,
    required AuthService authService,
  }) async {
    final event = await authService.createAndSignEvent(
      kind: Poll.eventKind,
      content: poll.question,
      tags: poll.toTags(relayUrl: _relayPublisher.trustedRelayUrl),
      createdAt:
          upload.createdAt.millisecondsSinceEpoch ~/
          Duration.millisecondsPerSecond,
    );
    if (event == null) {
      throw const PollPublishException('Could not sign the poll of a video');
    }
    final outcome = await _relayPublisher.publishViaWebSocket(event);
    if (outcome != EventPublishOutcome.published) {
      throw PollPublishException(
        'No relay took poll ${event.id}; not publishing its video',
      );
    }
    Log.info(
      'Published poll ${event.id}',
      name: _logName,
      category: LogCategory.video,
    );
    return event.id;
  }
}
