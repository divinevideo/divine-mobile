// ABOUTME: Tests the events behind a video's poll and RSVP stickers.
// ABOUTME: A sticker keeps its place only when its event is published.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoStickerKind, VideoStickerRegion;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_publish/sticker_event_publisher.dart';
import 'package:poll_repository/poll_repository.dart' show Poll;
import 'package:rsvp_repository/rsvp_repository.dart'
    show CalendarEvent, RsvpRepository;

import '../../helpers/test_pubkeys.dart';

class _MockRelayPublisher extends Mock implements SignedEventRelayPublisher {}

class _MockAuthService extends Mock implements AuthService {}

class _MockRsvpRepository extends Mock implements RsvpRepository {}

VideoStickerRegion _region(VideoStickerKind kind) => VideoStickerRegion(
  kind: kind,
  target: '',
  centerX: 0.5,
  centerY: 0.5,
  width: 0.6,
  height: 0.3,
);

void main() {
  group(StickerEventPublisher, () {
    final owner = testPubkeyFromSeed(1);
    final upload = PendingUpload(
      id: 'upload-id',
      localVideoPath: '',
      nostrPubkey: owner,
      status: UploadStatus.readyToPublish,
      createdAt: DateTime.utc(2026, 12, 29),
    );
    final poll = Poll.choice(question: 'Sun?', answers: const ['Yes', 'No']);
    final event = Event(owner, Poll.eventKind, const [], 'Sun?');
    late _MockRelayPublisher relayPublisher;
    late _MockAuthService authService;

    setUp(() {
      relayPublisher = _MockRelayPublisher();
      authService = _MockAuthService();
    });

    group('publishPollOf', () {
      Future<List<VideoStickerRegion>> publish(Poll? poll) =>
          StickerEventPublisher(relayPublisher: relayPublisher).publishPollOf(
            [_region(VideoStickerKind.link), _region(VideoStickerKind.poll)],
            poll,
            upload: upload,
            authService: authService,
          );

      void answer(EventPublishOutcome outcome) {
        when(
          () => relayPublisher.trustedRelayUrl,
        ).thenReturn('wss://relay.divine.video');
        when(
          () => authService.createAndSignEvent(
            kind: Poll.eventKind,
            content: 'Sun?',
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer((_) async => event);
        when(
          () => relayPublisher.publishViaWebSocket(event),
        ).thenAnswer((_) async => outcome);
      }

      test('points the sticker at the published poll', () async {
        answer(EventPublishOutcome.published);

        final regions = await publish(poll);

        expect(regions.single.kind, equals(VideoStickerKind.poll));
        expect(regions.single.target, equals(event.id));
      });

      test('stops the video when no relay took its poll', () async {
        answer(EventPublishOutcome.rejected);

        await expectLater(
          publish(poll),
          throwsA(isA<PollPublishException>()),
        );
      });

      test('drops a sticker that has no poll', () async {
        expect(await publish(null), isEmpty);
        verifyZeroInteractions(relayPublisher);
      });
    });

    group('publishCalendarEventOf', () {
      final picnic = CalendarEvent(
        id: 'picnic',
        title: 'Picnic',
        start: DateTime.utc(2027),
      );
      final regions = [_region(VideoStickerKind.rsvp)];

      test('points the sticker at the published event', () async {
        final repository = _MockRsvpRepository();
        when(
          () => repository.publishCalendarEvent(picnic),
        ).thenAnswer((_) async => '31923:$owner:picnic');

        final published = await StickerEventPublisher(
          relayPublisher: relayPublisher,
          rsvpRepositoryGetter: () => repository,
        ).publishCalendarEventOf(regions, picnic);

        expect(published.single.target, equals('31923:$owner:picnic'));
      });

      test('drops the sticker when nothing can publish its event', () async {
        expect(
          await StickerEventPublisher(
            relayPublisher: relayPublisher,
          ).publishCalendarEventOf(regions, picnic),
          isEmpty,
        );
      });
    });
  });
}
