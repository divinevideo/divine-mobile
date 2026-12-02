// ABOUTME: Tests that a video's RSVP calendar event goes out ahead of the
// ABOUTME: video, whose RSVP sticker then points to its address.

import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoStickerKind, VideoStickerRegion;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:openvine/services/audio_extraction_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:rsvp_repository/rsvp_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockUploadManager extends Mock implements UploadManager {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockAudioExtractionService extends Mock
    implements AudioExtractionService {}

class _MockPersonalEventCacheService extends Mock
    implements PersonalEventCacheService {}

class _MockRsvpRepository extends Mock implements RsvpRepository {}

class _FakeEvent extends Fake implements Event {}

void main() {
  group('VideoEventPublisher RSVP stickers', () {
    final ownerPubkey = 'a' * 64;
    const stableId = 'rsvp-video';
    const relay = 'wss://relay.divine.video';

    final calendarEvent = CalendarEvent(
      id: 'skate-1',
      title: 'Skate session',
      start: DateTime.utc(2026, 12, 5, 14),
    );
    final address = calendarEvent.addressOf(ownerPubkey);
    const rsvpRegion = VideoStickerRegion(
      kind: VideoStickerKind.rsvp,
      target: '',
      centerX: 0.5,
      centerY: 0.5,
      width: 0.6,
      height: 0.3,
      style: 'light',
      label: 'Skate session\n1796479200',
    );
    const linkRegion = VideoStickerRegion(
      kind: VideoStickerKind.link,
      target: 'https://divine.video/',
      centerX: 0.5,
      centerY: 0.2,
      width: 0.3,
      height: 0.05,
    );

    late _MockUploadManager uploadManager;
    late _MockNostrClient nostrClient;
    late _MockAuthService authService;
    late _MockPersonalEventCacheService personalEventCache;
    late _MockRsvpRepository rsvpRepository;
    late VideoEventPublisher publisher;
    late List<Object> published;
    late int clock;

    setUpAll(() {
      registerFallbackValue(_FakeEvent());
      registerFallbackValue(UploadStatus.pending);
      registerFallbackValue(File(''));
      registerFallbackValue(Duration.zero);
      registerFallbackValue(
        CalendarEvent(id: 'x', title: 'x', start: DateTime.utc(2026)),
      );
    });

    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      Nip89ClientTag.resetForTest();

      uploadManager = _MockUploadManager();
      nostrClient = _MockNostrClient();
      authService = _MockAuthService();
      personalEventCache = _MockPersonalEventCacheService();
      rsvpRepository = _MockRsvpRepository();
      published = <Object>[];
      clock = 1700000100;

      publisher = VideoEventPublisher(
        uploadManager: uploadManager,
        nostrService: nostrClient,
        authService: authService,
        personalEventCache: personalEventCache,
        blossomUploadService: _MockBlossomUploadService(),
        audioExtractionService: _MockAudioExtractionService(),
        rsvpRepositoryGetter: () => rsvpRepository,
      );
      when(
        () => rsvpRepository.publishCalendarEvent(calendarEvent),
      ).thenAnswer((_) async {
        published.add(calendarEvent);
        return address;
      });

      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(ownerPubkey);
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelays).thenReturn(const [relay]);
      when(() => nostrClient.connectedRelays).thenReturn(const [relay]);
      when(() => nostrClient.publicKey).thenReturn(ownerPubkey);
      when(
        () => uploadManager.updateUploadStatus(
          any(),
          any(),
          nostrEventId: any(named: 'nostrEventId'),
        ),
      ).thenAnswer((_) async {});
      when(() => personalEventCache.cacheUserEvent(any())).thenReturn(null);
      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: const [relay],
          rejectedBy: const {},
          noResponseFrom: const [],
        );
      });
      when(
        () => authService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        return Event(
          ownerPubkey,
          invocation.namedArguments[#kind] as int,
          invocation.namedArguments[#tags] as List<List<String>>,
          invocation.namedArguments[#content] as String,
          // Like a real signer: stamped now unless told otherwise.
          createdAt: invocation.namedArguments[#createdAt] as int? ?? clock++,
        )..sig = 'signature';
      });
    });

    tearDown(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      Nip89ClientTag.resetForTest();
    });

    PendingUpload upload() => PendingUpload(
      id: 'rsvp-upload',
      localVideoPath: '',
      nostrPubkey: ownerPubkey,
      status: UploadStatus.readyToPublish,
      createdAt: DateTime.utc(2026, 10, 30, 12),
      videoId: stableId,
      title: 'Skate',
      cdnUrl: 'https://cdn.example.com/video.mp4',
      fallbackUrl: 'https://cdn.example.com/video.mp4',
    );

    List<VideoStickerRegion> stickersOf(Object video) =>
        VideoStickerRegion.fromTags((video as Event).tags);

    test('publishes the calendar event ahead of the video and points the '
        'RSVP sticker at its address', () async {
      expect(
        await publisher.publishDirectUpload(
          upload(),
          allowVideoReuse: false,
          stickerRegions: const [linkRegion, rsvpRegion],
          calendarEvent: calendarEvent,
        ),
        isTrue,
      );

      final [first, video] = published;
      expect(first, equals(calendarEvent));
      expect(
        stickersOf(video),
        equals([linkRegion, rsvpRegion.withTarget(address)]),
      );
    });

    test('keeps the video back when its calendar event cannot be '
        'published', () async {
      when(
        () => rsvpRepository.publishCalendarEvent(calendarEvent),
      ).thenThrow(const RsvpException('no relay'));

      expect(
        await publisher.publishDirectUpload(
          upload(),
          allowVideoReuse: false,
          stickerRegions: const [rsvpRegion],
          calendarEvent: calendarEvent,
        ),
        isFalse,
      );

      expect(published, isEmpty);
    });

    test('passes on a refusal to plan an event for the publish to name, and '
        'keeps the video back', () async {
      when(() => rsvpRepository.publishCalendarEvent(calendarEvent)).thenThrow(
        const RsvpRestrictedException('may not plan an event'),
      );

      await expectLater(
        publisher.publishDirectUpload(
          upload(),
          allowVideoReuse: false,
          stickerRegions: const [rsvpRegion],
          calendarEvent: calendarEvent,
        ),
        throwsA(isA<RsvpRestrictedException>()),
      );

      expect(published, isEmpty);
    });

    test('leaves out an RSVP sticker with no calendar event to '
        'publish', () async {
      expect(
        await publisher.publishDirectUpload(
          upload(),
          allowVideoReuse: false,
          stickerRegions: const [linkRegion, rsvpRegion],
        ),
        isTrue,
      );

      expect(stickersOf(published.single), equals([linkRegion]));
      verifyNever(() => rsvpRepository.publishCalendarEvent(any()));
    });
  });
}
