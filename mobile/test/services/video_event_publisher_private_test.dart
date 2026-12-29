// ABOUTME: Covers VideoEventPublisher's posts for their creator alone: the
// ABOUTME: event is handed back unsent, and posted as new once made public.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show AudioEvent, AudioExternalSource, AudioLicenseMetadata, VideoEvent;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_event_service.dart';

class _MockUploadManager extends Mock implements UploadManager {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockPersonalEventCacheService extends Mock
    implements PersonalEventCacheService {}

class _FakeEvent extends Fake implements Event {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

void main() {
  group('VideoEventPublisher private posts', () {
    late _MockUploadManager uploadManager;
    late _MockNostrClient nostrClient;
    late _MockAuthService authService;
    late _MockVideoEventService videoEventService;
    late _MockPersonalEventCacheService personalEventCache;
    late VideoEventPublisher publisher;

    const testPubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

    setUpAll(() {
      registerFallbackValue(_FakeEvent());
      registerFallbackValue(_FakeVideoEvent());
      registerFallbackValue(UploadStatus.pending);
      registerFallbackValue(File(''));
      registerFallbackValue(Duration.zero);
    });

    // Construction only. The stubs live in a named helper each leaf group
    // installs for itself, so no decision is inherited across groups (#8399).
    setUp(() {
      uploadManager = _MockUploadManager();
      nostrClient = _MockNostrClient();
      authService = _MockAuthService();
      videoEventService = _MockVideoEventService();
      personalEventCache = _MockPersonalEventCacheService();

      publisher = VideoEventPublisher(
        uploadManager: uploadManager,
        nostrService: nostrClient,
        authService: authService,
        videoEventService: videoEventService,
        personalEventCache: personalEventCache,
      );
    });

    /// A signed-in account with a connected relay and a quiet local cache —
    /// the ordinary state every test here starts from.
    void stubSignedInWithRelay() {
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(
        () => nostrClient.configuredRelays,
      ).thenReturn(const ['wss://relay.divine.video']);
      when(
        () => nostrClient.connectedRelays,
      ).thenReturn(const ['wss://relay.divine.video']);
      when(() => nostrClient.publicKey).thenReturn(testPubkey);
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(testPubkey);
      when(
        () => uploadManager.updateUploadStatus(
          any(),
          any(),
          nostrEventId: any(named: 'nostrEventId'),
        ),
      ).thenAnswer((_) async {});
      when(() => personalEventCache.cacheUserEvent(any())).thenReturn(null);
      when(() => personalEventCache.getEventById(any())).thenReturn(null);
      when(() => videoEventService.addVideoEvent(any())).thenReturn(null);
    }

    PendingUpload createUpload() => PendingUpload(
      id: 'upload-id',
      localVideoPath: '',
      nostrPubkey: testPubkey,
      status: UploadStatus.readyToPublish,
      createdAt: DateTime.now(),
      videoId: 'video-id',
      title: 'Plants',
      cdnUrl: 'https://cdn.example.com/video.mp4',
      fallbackUrl: 'https://cdn.example.com/video.mp4',
    );

    /// Signs like a well-behaved signer: honours the requested `created_at`.
    List<Event> stubSigning() {
      final signed = <Event>[];
      when(
        () => authService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        final tags = invocation.namedArguments[#tags] as List<List<String>>;
        final createdAt = invocation.namedArguments[#createdAt] as int?;
        final event = Event(
          testPubkey,
          NIP71VideoKinds.getPreferredAddressableKind(),
          tags,
          invocation.namedArguments[#content] as String,
          createdAt: createdAt,
        );
        signed.add(event);
        return event;
      });
      return signed;
    }

    void stubRelay({required bool accepts}) =>
        when(
          () => nostrClient.publishEventAwaitOk(
            any(),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (invocation) async => PublishOutcome(
            eventId: (invocation.positionalArguments.first as Event).id,
            acceptedBy: accepts ? const ['wss://relay.divine.video'] : const [],
            rejectedBy: accepts
                ? const {}
                : const {'wss://relay.divine.video': 'blocked: no'},
            noResponseFrom: const [],
          ),
        );

    group('publishVideoEvent', () {
      setUp(stubSignedInWithRelay);

      test('hands over the signed event and sends nothing at all', () async {
        final signed = stubSigning();
        Event? handedOff;

        final result = await publisher.publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          allowAudioReuse: true,
          // A catalog sound is credited by an event of its own, which names
          // the video.
          selectedAudio: AudioEvent(
            id: 'freesound:12345',
            pubkey: AudioEvent.externalProviderMarker,
            createdAt: 0,
            url: 'https://cdn.example.com/freesound-preview.mp3',
            title: 'Morning birds',
            externalSource: AudioExternalSource(
              provider: 'freesound',
              providerSoundId: '12345',
              providerName: 'Freesound',
              creatorName: 'Catalog Artist',
              creatorUrl: 'https://freesound.org/people/catalog-artist/',
              sourceUrl:
                  'https://freesound.org/people/catalog-artist/sounds/12345/',
              license: AudioLicenseMetadata(
                type: 'cc0',
                name: 'Creative Commons 0',
                url: 'https://creativecommons.org/publicdomain/zero/1.0/',
                allowsCommercialUse: true,
                allowsDerivatives: true,
                requiresAttribution: false,
              ),
            ),
          ),
          selectedAudioEventId: 'freesound:12345',
          onPrivateEventSigned: (event) => handedOff = event,
        );

        expect(result, isTrue);
        // The video is the only event signed: none for the sound.
        expect(handedOff, same(signed.single));
        expect(handedOff!.dTagValue, equals('video-id'));
        verifyNever(
          () => nostrClient.publishEventAwaitOk(
            any(),
            timeout: any(named: 'timeout'),
          ),
        );
        verifyNever(() => personalEventCache.cacheUserEvent(any()));
        verifyNever(() => videoEventService.addVideoEvent(any()));
      });
    });

    group('publishPrivateEvent', () {
      setUp(stubSignedInWithRelay);

      Event kept({String pubkey = testPubkey}) => Event(
        pubkey,
        NIP71VideoKinds.getPreferredAddressableKind(),
        const [
          ['d', 'video-id'],
          ['title', 'Plants'],
          ['published_at', '1700000000'],
        ],
        'Watering day',
        createdAt: 1700000000,
      );

      test('posts the video as new under its old address', () async {
        final signed = stubSigning();
        stubRelay(accepts: true);

        expect(await publisher.publishPrivateEvent(kept()), isTrue);

        final event = signed.single;
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        expect(event.createdAt, closeTo(now, 120));
        expect(
          event.tags,
          equals([
            ['d', 'video-id'],
            ['title', 'Plants'],
            ['published_at', '${event.createdAt}'],
          ]),
        );
        expect(event.content, equals('Watering day'));
        verify(() => videoEventService.addVideoEvent(any())).called(1);
      });

      test('reports a post that no relay took', () async {
        stubSigning();
        stubRelay(accepts: false);

        expect(await publisher.publishPrivateEvent(kept()), isFalse);
        verifyNever(() => videoEventService.addVideoEvent(any()));
      });

      test('never posts the video of another account', () async {
        stubSigning();

        expect(
          await publisher.publishPrivateEvent(
            kept(
              pubkey: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
            ),
          ),
          isFalse,
        );
        verifyNever(
          () => nostrClient.publishEventAwaitOk(
            any(),
            timeout: any(named: 'timeout'),
          ),
        );
      });
    });
  });
}
