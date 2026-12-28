// ABOUTME: Tests for VideoEventPublisher mention tags and the audio paths of a direct
// ABOUTME: publish: reused, imported, provider-bridged, and extracted original sounds

import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:collection/collection.dart';
import 'package:creator_sync/creator_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show
        AudioEvent,
        AudioExternalSource,
        AudioLicenseMetadata,
        UserProfile,
        VideoEvent,
        VineSound,
        audioEventKind;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/services/audio_extraction_service.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_event_service.dart';

class _MockUploadManager extends Mock implements UploadManager {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockAudioExtractionService extends Mock
    implements AudioExtractionService {}

class _MockSavedSoundsService extends Mock implements SavedSoundsService {}

class _MockSoundSyncRepository extends Mock implements SoundSyncRepository {}

class _FakeEvent extends Fake implements Event {}

class _FakeFilter extends Fake implements Filter {}

const _deepEquals = DeepCollectionEquality();

bool _containsTag(List<List<String>> tags, List<String> expected) {
  return tags.any((tag) => _deepEquals.equals(tag, expected));
}

void main() {
  group('VideoEventPublisher mention tags', () {
    late _MockUploadManager uploadManager;
    late _MockNostrClient nostrClient;
    late _MockAuthService authService;
    late _MockVideoEventService videoEventService;
    late VideoEventPublisher publisher;
    late List<List<String>> capturedTags;

    const testPubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const mentionPubkey =
        'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

    setUpAll(() {
      registerFallbackValue(_FakeEvent());
      registerFallbackValue(_FakeFilter());
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(UploadStatus.pending);
      registerFallbackValue(File('fallback.mp3'));
      registerFallbackValue(
        AudioEvent(id: 'fallback', pubkey: 'fallback', createdAt: 0),
      );
      registerFallbackValue(Duration.zero);
    });

    setUp(() {
      uploadManager = _MockUploadManager();
      nostrClient = _MockNostrClient();
      authService = _MockAuthService();
      videoEventService = _MockVideoEventService();
      capturedTags = [];

      publisher = VideoEventPublisher(
        uploadManager: uploadManager,
        nostrService: nostrClient,
        authService: authService,
        videoEventService: videoEventService,
        audioReuseConsentChecker: (_) async => true,
        appVersion: '1.0.45',
      );

      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(
        () => nostrClient.configuredRelays,
      ).thenReturn(['wss://relay.divine.video']);
      when(
        () => nostrClient.connectedRelays,
      ).thenReturn(['wss://relay.divine.video']);
      when(() => nostrClient.publicKey).thenReturn('');

      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(testPubkey);

      when(
        () => uploadManager.updateUploadStatus(
          any(),
          any(),
          nostrEventId: any(named: 'nostrEventId'),
        ),
      ).thenAnswer((_) async {});
    });

    PendingUpload createUpload({String localVideoPath = ''}) {
      return PendingUpload(
        id: 'upload-id',
        localVideoPath: localVideoPath,
        nostrPubkey: testPubkey,
        status: UploadStatus.readyToPublish,
        createdAt: DateTime.now(),
        videoId: 'video-id',
        cdnUrl: 'https://cdn.example.com/video.mp4',
        fallbackUrl: 'https://cdn.example.com/video.mp4',
      );
    }

    void stubSignAndPublish({String signedAuthor = testPubkey}) {
      late Event publishedEvent;

      when(
        () => authService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        capturedTags = invocation.namedArguments[#tags] as List<List<String>>;
        return publishedEvent = Event(
          signedAuthor,
          invocation.namedArguments[#kind] as int,
          capturedTags,
          'test content',
        );
      });

      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => PublishOutcome(
          eventId: publishedEvent.id,
          acceptedBy: const ['wss://relay.divine.video'],
          rejectedBy: const {},
          noResponseFrom: const [],
        ),
      );
    }

    test('signs a recap as a normal video with the full duration', () async {
      stubSignAndPublish();
      Event? published;
      final fullLength = createUpload().copyWith(
        hashtags: const ['yearinreview'],
        videoDuration: const Duration(seconds: 73),
      );

      final result = await publisher.publishVideoEvent(
        allowVideoReuse: false,
        upload: fullLength,
        videoKind: NIP71VideoKinds.addressableNormalVideo,
        onPublishedEvent: (event) => published = event,
      );

      expect(result, isTrue);
      expect(published?.kind, 34235);
      expect(published?.tags, contains(equals(['t', 'yearinreview'])));
      expect(published?.tags, contains(equals(['duration', '73'])));
    });

    group('normal video owner checks', () {
      test(
        'reports a typed failure before signing under another account',
        () async {
          when(() => authService.currentPublicKeyHex).thenReturn(mentionPubkey);

          await expectLater(
            publisher.publishVideoEvent(
              allowVideoReuse: false,
              upload: createUpload(),
              videoKind: NIP71VideoKinds.addressableNormalVideo,
            ),
            throwsA(isA<VideoPublishIdentityException>()),
          );
        },
      );

      test(
        'reports a typed failure when the owner signs out during preparation',
        () async {
          var authChecks = 0;
          when(() => authService.isAuthenticated)
              .thenAnswer((_) => authChecks++ == 0);

          await expectLater(
            publisher.publishVideoEvent(
              allowVideoReuse: false,
              upload: createUpload(),
              videoKind: NIP71VideoKinds.addressableNormalVideo,
            ),
            throwsA(isA<VideoPublishIdentityException>()),
          );
        },
      );

      test(
        'reports a typed failure when the signer changes the author',
        () async {
          stubSignAndPublish(signedAuthor: mentionPubkey);

          await expectLater(
            publisher.publishVideoEvent(
              allowVideoReuse: false,
              upload: createUpload(),
              videoKind: NIP71VideoKinds.addressableNormalVideo,
            ),
            throwsA(isA<VideoPublishIdentityException>()),
          );
          verifyNever(
            () => nostrClient.publishEventAwaitOk(
              any(),
              timeout: any(named: 'timeout'),
            ),
          );
        },
      );
    });

    test('publishVideoEvent passes generic mention p-tags through', () async {
      stubSignAndPublish();

      final result = await publisher.publishVideoEvent(
        allowVideoReuse: false,
        upload: createUpload(),
        mentionedPubkeys: const [mentionPubkey],
      );

      expect(result, isTrue);
      expect(
        _containsTag(capturedTags, const [
          'p',
          mentionPubkey,
          'wss://relay.divine.video',
          'mention',
        ]),
        isTrue,
      );
    });

    test('publishVideoEvent omits known dead media URLs from imeta', () async {
      stubSignAndPublish();

      final result = await publisher.publishVideoEvent(
        allowVideoReuse: false,
        upload: createUpload().copyWith(
          streamingMp4Url: 'https://stream.divine.video/fa4a90a3-6a30-4dc6-9b9d-3f78551c9053/play_360p.mp4',
          streamingHlsUrl: 'https://stream.divine.video/fa4a90a3-6a30-4dc6-9b9d-3f78551c9053/playlist.m3u8',
          fallbackUrl: 'https://media.divine.video/fa4a90a3.mp4',
          cdnUrl: 'https://stream.divine.video/legacy/playlist.m3u8',
        ),
      );

      expect(result, isTrue);
      final imeta = capturedTags.singleWhere((tag) => tag.first == 'imeta');
      final imetaText = imeta.join(' ');
      expect(imetaText, contains('https://media.divine.video/fa4a90a3.mp4'));
      expect(imetaText, isNot(contains('stream.divine.video')));
    });

    test('publishVideoEvent names the app version in a video that has no '
        'proof', () async {
      stubSignAndPublish();
      final upload = createUpload();
      expect(upload.hasProofMode, isFalse);

      expect(
        await publisher.publishVideoEvent(
          upload: upload,
          allowVideoReuse: true,
        ),
        isTrue,
      );
      expect(capturedTags.where((tag) => tag.first == 'version'), [
        ['version', '1.0.45'],
      ]);
    });

    test('publishVideoEvent writes an explicit false reuse marker', () async {
      stubSignAndPublish();

      expect(
        await publisher.publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
        ),
        isTrue,
      );
      expect(
        _containsTag(capturedTags, const ['allow_audio_reuse', 'false']),
        isTrue,
      );
      expect(
        _containsTag(capturedTags, const ['allow_video_reuse', 'false']),
        isTrue,
      );
    });

    test(
      'publishVideoEvent marks the video as reusable when allowed',
      () async {
        stubSignAndPublish();

        expect(
          await publisher.publishVideoEvent(
            upload: createUpload(),
            allowVideoReuse: true,
          ),
          isTrue,
        );
        expect(
          _containsTag(capturedTags, const ['allow_video_reuse', 'true']),
          isTrue,
        );
        expect(
          capturedTags.where((tag) => tag.first == 'allow_video_reuse'),
          hasLength(1),
        );
      },
    );

    test(
      'publishVideoEvent attaches text-track tags to the initial event',
      () async {
        stubSignAndPublish();

        final result = await publisher.publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          textTrackRefs: const [
            'https://media.divine.video/captions.vtt',
            '39307:$testPubkey:subtitles:video-id',
          ],
          textTrackLang: 'de',
        );

        expect(result, isTrue);
        expect(
          _containsTag(capturedTags, const [
            'text-track',
            'https://media.divine.video/captions.vtt',
            'wss://relay.divine.video',
            'captions',
            'de',
          ]),
          isTrue,
        );
        expect(
          _containsTag(capturedTags, const [
            'text-track',
            '39307:$testPubkey:subtitles:video-id',
            'wss://relay.divine.video',
            'captions',
            'de',
          ]),
          isTrue,
        );
      },
    );

    group('reused audio attribution', () {
      // A reused original sound carries the source video's event id behind a
      // `video_` prefix; the reference must survive so the audio is credited
      // to the original creator instead of the reusing user (#6057).
      final sourceVideoId = 'b' * 64;
      final sourceCreator = 'c' * 64;

      test(
        'references the source video when reusing an original sound',
        () async {
          stubSignAndPublish();

          final reusedSound = AudioEvent(
            id: 'video_$sourceVideoId',
            pubkey: sourceCreator,
            createdAt: 1700000000,
            sourceVideoReference: '34236:$sourceCreator:vine-xyz',
          );

          final result = await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(),
            selectedAudio: reusedSound,
            selectedAudioEventId: reusedSound.id,
            selectedAudioRelay: reusedSound.sourceVideoRelay,
          );

          expect(result, isTrue);
          expect(
            _containsTag(capturedTags, [
              'e',
              sourceVideoId,
              'wss://relay.divine.video',
              'audio',
            ]),
            isTrue,
          );
        },
      );

      /// A publisher whose consent checker answers with [consent], or throws
      /// [failure] when the check itself cannot be carried out.
      VideoEventPublisher publisherWithConsent({
        bool consent = false,
        Object? failure,
      }) {
        return VideoEventPublisher(
          uploadManager: uploadManager,
          nostrService: nostrClient,
          authService: authService,
          videoEventService: videoEventService,
          audioReuseConsentChecker: (_) async {
            if (failure != null) throw failure;
            return consent;
          },
        );
      }

      final withheldSound = AudioEvent(
        id: 'd' * 64,
        pubkey: sourceCreator,
        createdAt: 1700000000,
        allowsReuse: false,
        hasExplicitReuseConsent: true,
      );

      test('publishes with a legacy-policy verified archive sound', () async {
        stubSignAndPublish();
        final classicVideo = VideoEvent(
          id: sourceVideoId,
          pubkey: sourceCreator,
          createdAt: 1700000000,
          content: '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
          videoUrl: 'https://example.com/classic.mp4',
          addressableDTag: 'classic-vine',
          isVerifiedArchive: true,
          archiveAudioReuseEnabled: true,
        );
        final classicSound = AudioEvent.fromVideoOriginalSound(classicVideo);

        final result = await publisherWithConsent(consent: true)
            .publishVideoEvent(
              allowVideoReuse: false,
              upload: createUpload(),
              selectedAudio: classicSound,
              selectedAudioEventId: classicSound.id,
            );

        expect(result, isTrue);
        expect(classicSound.allowsReuse, isTrue);
        expect(classicSound.hasExplicitReuseConsent, isFalse);
        expect(classicSound.requiresCurrentReuseVerification, isTrue);
      });

      test(
        'does not treat an imported classic false marker as a takedown',
        () async {
          stubSignAndPublish();
          final classicSound = AudioEvent.fromVideoOriginalSound(
            VideoEvent(
              id: sourceVideoId,
              pubkey: sourceCreator,
              createdAt: 1700000000,
              content: '',
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                1700000000 * 1000,
              ),
              videoUrl: 'https://example.com/classic.mp4',
              addressableDTag: 'classic-vine',
              rawTags: const {'allow_audio_reuse': 'false'},
              isVerifiedArchive: true,
              archiveAudioReuseEnabled: true,
            ),
          );

          expect(classicSound.hasExplicitReuseConsent, isTrue);
          expect(
            await publisherWithConsent(consent: true).publishVideoEvent(
              allowVideoReuse: false,
              upload: createUpload(),
              selectedAudio: classicSound,
              selectedAudioEventId: classicSound.id,
            ),
            isTrue,
          );
        },
      );

      test('server suppression overrides an explicit reuse grant', () async {
        stubSignAndPublish();
        final explicitlyGranted = AudioEvent(
          id: 'c' * 64,
          pubkey: sourceCreator,
          createdAt: 1700000000,
          sha256: 'd' * 64,
          sourceVideoReference: '34236:$sourceCreator:vine-xyz',
          hasExplicitReuseConsent: true,
        );

        final result = await publisherWithConsent().publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          selectedAudio: explicitlyGranted,
          selectedAudioEventId: explicitlyGranted.id,
        );

        expect(result, isFalse);
        expect(capturedTags, isEmpty);
      });

      test(
        'revalidates an archive grant after the saved-sound handoff',
        () async {
          stubSignAndPublish();
          final persistedSound = AudioEvent.fromJson(
            AudioEvent.fromVideoOriginalSound(
              VideoEvent(
                id: sourceVideoId,
                pubkey: sourceCreator,
                createdAt: 1700000000,
                content: '',
                timestamp: DateTime.fromMillisecondsSinceEpoch(
                  1700000000 * 1000,
                ),
                videoUrl: 'https://example.com/classic.mp4',
                isVerifiedArchive: true,
                archiveAudioReuseEnabled: true,
              ),
            ).toJson(),
          );

          expect(persistedSound.requiresCurrentReuseVerification, isTrue);
          expect(
            await publisherWithConsent(consent: true).publishVideoEvent(
              allowVideoReuse: false,
              upload: createUpload(),
              selectedAudio: persistedSound,
              selectedAudioEventId: persistedSound.id,
            ),
            isTrue,
          );
        },
      );

      test(
        'blocks selected audio when the source explicitly forbids reuse',
        () async {
          stubSignAndPublish();

          await expectLater(
            publisherWithConsent().publishVideoEvent(
              allowVideoReuse: false,
              upload: createUpload(),
              selectedAudio: withheldSound,
              selectedAudioEventId: withheldSound.id,
            ),
            throwsA(
              isA<AudioReuseNotPermittedException>().having(
                (error) => error.audioEventId,
                'audioEventId',
                withheldSound.id,
              ),
            ),
          );
          expect(
            _containsTag(capturedTags, [
              'e',
              withheldSound.id,
              'wss://relay.divine.video',
              'audio',
            ]),
            isFalse,
          );
        },
      );

      // The owner exception is what these three prove, so the consent checker
      // must refuse: publisherWithConsent() denies by default, leaving the
      // owner branch as the only way through.
      test('an explicit decline still permits the sound owner', () async {
        stubSignAndPublish();
        final ownDeclinedSound = withheldSound.copyWith(pubkey: testPubkey);

        final result = await publisherWithConsent().publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          selectedAudio: ownDeclinedSound,
          selectedAudioEventId: ownDeclinedSound.id,
        );

        expect(result, isTrue);
      });

      test('an unmarked legacy sound still permits the sound owner', () async {
        stubSignAndPublish();
        final ownLegacySound = AudioEvent(
          id: 'e' * 64,
          pubkey: testPubkey,
          createdAt: 1700000000,
          allowsReuse: false,
        );

        final result = await publisherWithConsent().publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          selectedAudio: ownLegacySound,
          selectedAudioEventId: ownLegacySound.id,
        );

        expect(result, isTrue);
      });

      test('a malformed reuse marker still permits the sound owner', () async {
        stubSignAndPublish();
        final ownedSound = AudioEvent.fromVideoOriginalSound(
          VideoEvent(
            id: sourceVideoId,
            pubkey: testPubkey,
            createdAt: 1700000000,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
            videoUrl: 'https://example.com/owned.mp4',
            rawTags: const {'allow_audio_reuse': 'TRUE'},
          ),
        );

        expect(
          await publisherWithConsent().publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(),
            selectedAudio: ownedSound,
            selectedAudioEventId: ownedSound.id,
          ),
          isTrue,
        );
      });

      // The legacy resolver's `false` cannot tell a refusal from an
      // unreachable relay, a source video outside the query window, or one the
      // viewer's own filters dropped. Raising the refusal on it would tell
      // those users to swap a sound that may well be cleared, and to stop
      // retrying the one thing that would have worked.
      test('reports an unverified legacy sound as a plain failure', () async {
        stubSignAndPublish();

        final legacySound = AudioEvent(
          id: 'e' * 64,
          pubkey: sourceCreator,
          createdAt: 1700000000,
          allowsReuse: false,
          sourceVideoReference: '34236:$sourceCreator:vine-xyz',
        );

        final result = await publisherWithConsent().publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          selectedAudio: legacySound,
          selectedAudioEventId: legacySound.id,
        );

        expect(result, isFalse);
        expect(capturedTags, isEmpty);
      });

      // With no resolver wired there is nothing to ask, so a legacy sound
      // belonging to someone else must not be remixed on the strength of a
      // missing check. `publisher` here is the bare one from setUp.
      test('blocks reuse when no consent checker is wired', () async {
        stubSignAndPublish();
        final publisherWithoutChecker = VideoEventPublisher(
          uploadManager: uploadManager,
          nostrService: nostrClient,
          authService: authService,
          videoEventService: videoEventService,
        );

        final legacySound = AudioEvent(
          id: 'f' * 64,
          pubkey: sourceCreator,
          createdAt: 1700000000,
          allowsReuse: false,
          sourceVideoReference: '34236:$sourceCreator:vine-xyz',
        );

        final result = await publisherWithoutChecker.publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          selectedAudio: legacySound,
          selectedAudioEventId: legacySound.id,
        );

        expect(result, isFalse);
        expect(capturedTags, isEmpty);
      });

      test('recovers the reference from an editor timeline track id', () async {
        stubSignAndPublish();

        // The editor appends a `-<timestamp>` uniqueness suffix to timeline
        // track ids; the reference must still resolve to the source video.
        final reusedTrack = AudioEvent(
          id: 'video_$sourceVideoId-1700000000000',
          pubkey: sourceCreator,
          createdAt: 1700000000,
          sourceVideoReference: '34236:$sourceCreator:vine-xyz',
        );

        final result = await publisher.publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          selectedAudio: reusedTrack,
          selectedAudioEventId: reusedTrack.id,
        );

        expect(result, isTrue);
        expect(
          _containsTag(capturedTags, [
            'e',
            sourceVideoId,
            'wss://relay.divine.video',
            'audio',
          ]),
          isTrue,
        );
      });

      test(
        'does not re-publish the video audio when a source is referenced',
        () async {
          stubSignAndPublish();

          final reusedSound = AudioEvent(
            id: 'video_$sourceVideoId',
            pubkey: sourceCreator,
            createdAt: 1700000000,
          );

          final result = await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(localVideoPath: '/tmp/divine-video-6185.mp4'),
            allowAudioReuse: true,
            selectedAudio: reusedSound,
            selectedAudioEventId: reusedSound.id,
          );

          expect(result, isTrue);
          expect(
            _containsTag(capturedTags, const ['allow_audio_reuse', 'true']),
            isTrue,
          );
        },
      );

      test('honors audio reuse for bundled sounds', () async {
        final blossomUploadService = _MockBlossomUploadService();
        final audioExtractionService = _MockAudioExtractionService();
        final signedEvents = <Event>[];
        publisher = VideoEventPublisher(
          uploadManager: uploadManager,
          nostrService: nostrClient,
          authService: authService,
          videoEventService: videoEventService,
          blossomUploadService: blossomUploadService,
          audioExtractionService: audioExtractionService,
        );

        // A bundled sound has no Nostr event to reference, so the video's own
        // audio is the user's to offer and "Publish this sound" must still
        // take effect instead of being silently dropped (#6185).
        final bundledSound = AudioEvent(
          id: '${AudioEvent.bundledMarker}_oh_no_no_no_crowd',
          pubkey: AudioEvent.bundledMarker,
          createdAt: 0,
          url: 'asset://assets/sounds/oh-no-no-no-crowd.mp3',
        );

        const audioPath = '/tmp/divine-video-6185.m4a';
        when(
          () => audioExtractionService.extractAudio(
            videoPath: '/tmp/divine-video-6185.mp4',
          ),
        ).thenAnswer(
          (_) async => const AudioExtractionResult(
            audioFilePath: audioPath,
            duration: 6,
            fileSize: 12345,
            sha256Hash: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            mimeType: 'audio/m4a',
          ),
        );
        when(
          () => audioExtractionService.cleanupAudioFile(audioPath),
        ).thenAnswer((_) async {});
        when(
          () => blossomUploadService.uploadAudio(
            audioFile: any(named: 'audioFile'),
            mimeType: 'audio/m4a',
          ),
        ).thenAnswer(
          (_) async => const BlossomUploadResult(
            success: true,
            url: 'https://cdn.example.com/audio.m4a',
            fallbackUrl: 'https://cdn.example.com/audio.m4a',
            videoId: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          ),
        );
        when(
          () => authService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer((invocation) async {
          final kind = invocation.namedArguments[#kind] as int;
          final content = invocation.namedArguments[#content] as String;
          final tags = invocation.namedArguments[#tags] as List<List<String>>;
          final event = Event(testPubkey, kind, tags, content);
          signedEvents.add(event);
          capturedTags = tags;
          return event;
        });
        when(
          () => nostrClient.publishEventAwaitOk(
            any(),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (invocation) async => PublishOutcome(
            eventId: (invocation.positionalArguments.first as Event).id,
            acceptedBy: const ['wss://relay.divine.video'],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );

        final result = await publisher.publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(localVideoPath: '/tmp/divine-video-6185.mp4'),
          allowAudioReuse: true,
          selectedAudio: bundledSound,
          selectedAudioEventId: bundledSound.id,
        );

        expect(result, isTrue);
        expect(
          _containsTag(capturedTags, const ['allow_audio_reuse', 'true']),
          isTrue,
        );
        final audioEvent = signedEvents.singleWhere(
          (event) => event.kind == audioEventKind,
        );
        final fallbackName = UserProfile.defaultDisplayNameFor(testPubkey);
        expect(
          _containsTag(audioEvent.tags, [
            'title',
            'Original sound - @$fallbackName',
          ]),
          isTrue,
        );
        expect(
          _containsTag(audioEvent.tags, ['creator', fallbackName]),
          isTrue,
        );
        final publicCreditTags = audioEvent.tags
            .where(
              (tag) =>
                  tag.firstOrNull == 'title' || tag.firstOrNull == 'creator',
            )
            .expand((tag) => tag);
        expect(publicCreditTags.join(' '), isNot(contains(testPubkey)));
        final videoEvent = signedEvents.singleWhere(
          (event) => event.kind != audioEventKind,
        );
        expect(
          _containsTag(audioEvent.tags, const [
            'url',
            'https://cdn.example.com/audio.m4a',
          ]),
          isTrue,
        );
        expect(
          _containsTag(videoEvent.tags, [
            'e',
            audioEvent.id,
            'wss://relay.divine.video',
            'audio',
          ]),
          isTrue,
        );
      });

      // This group's publisher is built with no blossomUploadService and no
      // audioExtractionService, so the audio step returns at its first guard —
      // nothing is extracted or uploaded here. The real extraction-failure
      // path is covered in video_event_publisher_audio_degrade_test.dart.
      test(
        'an unavailable audio pipeline preserves the reuse preference',
        () async {
          stubSignAndPublish();

          final result = await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(localVideoPath: '/tmp/video-with-audio.mp4'),
            allowAudioReuse: true,
          );

          // A video-only publish beats discarding an already-uploaded video.
          expect(result, isTrue);

          final tags =
              verify(
                    () => authService.createAndSignEvent(
                      kind: NIP71VideoKinds.getPreferredAddressableKind(),
                      content: any(named: 'content'),
                      tags: captureAny(named: 'tags'),
                      createdAt: any(named: 'createdAt'),
                    ),
                  ).captured.single
                  as List<List<String>>;

          // The preference applies to the video's own audio even if extraction
          // could not publish a separate Kind 1063 event.
          expect(
            _containsTag(tags, const ['allow_audio_reuse', 'true']),
            isTrue,
          );
          expect(
            tags.where((tag) => tag.first == 'e' && tag.last == 'audio'),
            isEmpty,
          );
        },
      );

      test(
        'publishes durable provider credit without claiming ownership',
        () async {
          stubSignAndPublish();

          final externalProviderSound = AudioEvent(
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
              catalogTags: const ['birds', 'field-recording'],
              license: AudioLicenseMetadata(
                type: 'cc-by',
                name: 'Creative Commons Attribution',
                url: 'https://creativecommons.org/licenses/by/4.0/',
                allowsCommercialUse: true,
                allowsDerivatives: true,
                requiresAttribution: true,
              ),
            ),
          );

          final result = await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(localVideoPath: '/tmp/divine-video-6185.mp4'),
            allowAudioReuse: true,
            selectedAudio: externalProviderSound,
            selectedAudioEventId: externalProviderSound.id,
          );

          expect(result, isTrue);
          final captured = verify(
            () => authService.createAndSignEvent(
              kind: audioEventKind,
              content: captureAny(named: 'content'),
              tags: captureAny(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).captured;
          final audioContent = captured[0] as String;
          final audioTags = captured[1] as List<List<String>>;
          expect(audioContent, contains('Catalog Artist'));
          expect(
            _containsTag(audioTags, const ['proxy', '12345', 'freesound']),
            isTrue,
          );
          expect(
            _containsTag(audioTags, const [
              'source',
              'https://freesound.org/people/catalog-artist/sounds/12345/',
            ]),
            isTrue,
          );
          expect(
            _containsTag(audioTags, const ['creator', 'Catalog Artist']),
            isTrue,
          );
          expect(
            _containsTag(audioTags, const [
              'license',
              'Creative Commons Attribution',
            ]),
            isTrue,
          );
          expect(
            _containsTag(audioTags, const ['allow_audio_reuse', 'true']),
            isTrue,
          );
          expect(
            audioTags.where((tag) => tag.first == 't').toList(),
            equals([
              ['t', 'birds'],
              ['t', 'field-recording'],
            ]),
          );
        },
      );

      test(
        'provider bridge keeps reuse off when the video toggle is off',
        () async {
          stubSignAndPublish();
          final externalProviderSound = AudioEvent(
            id: 'freesound:12345',
            pubkey: AudioEvent.externalProviderMarker,
            createdAt: 0,
            url: 'https://cdn.example.com/freesound-preview.mp3',
            externalSource: AudioExternalSource(
              provider: 'freesound',
              providerSoundId: '12345',
              providerName: 'Freesound',
              creatorName: 'Catalog Artist',
              sourceUrl: 'https://freesound.org/s/12345/',
              license: AudioLicenseMetadata(
                type: 'cc-by',
                name: 'Creative Commons Attribution',
                url: 'https://creativecommons.org/licenses/by/4.0/',
                allowsCommercialUse: true,
                allowsDerivatives: true,
                requiresAttribution: true,
              ),
            ),
          );

          expect(
            await publisher.publishVideoEvent(
              allowVideoReuse: false,
              upload: createUpload(),
              selectedAudio: externalProviderSound,
              selectedAudioEventId: externalProviderSound.id,
            ),
            isTrue,
          );

          final captured =
              verify(
                    () => authService.createAndSignEvent(
                      kind: audioEventKind,
                      content: any(named: 'content'),
                      tags: captureAny(named: 'tags'),
                      createdAt: any(named: 'createdAt'),
                    ),
                  ).captured.single
                  as List<List<String>>;
          expect(
            _containsTag(captured, const ['allow_audio_reuse', 'false']),
            isTrue,
          );
        },
      );
    });

    group('mixed sound reuse policy at publication', () {
      for (final (restrictedAt, expectedReuse) in [
        ('none', true),
        ('selected', false),
        ('secondary', false),
      ]) {
        test(
          'applies $restrictedAt license to restored draft choices',
          () async {
            stubSignAndPublish();
            AudioEvent sound(String id, bool allowsDerivatives) => AudioEvent(
              id: 'external_provider_$id',
              pubkey: AudioEvent.externalProviderMarker,
              createdAt: 0,
              url: 'https://example.com/$id.mp3',
              externalSource: AudioExternalSource(
                provider: 'catalog',
                providerSoundId: id,
                providerName: 'Catalog',
                sourceUrl: 'https://example.com/sounds/$id',
                license: AudioLicenseMetadata(
                  type: 'test',
                  name: 'Test',
                  url: 'https://example.com/terms',
                  allowsCommercialUse: false,
                  allowsDerivatives: allowsDerivatives,
                  requiresAttribution: false,
                ),
              ),
            );
            final selected = sound('selected', restrictedAt != 'selected');
            final secondary = sound('secondary', restrictedAt != 'secondary');
            final result = await publisher.publishVideoEvent(
              allowVideoReuse: true,
              allowAudioReuse: true,
              upload: createUpload(),
              selectedAudio: selected,
              selectedAudioEventId: selected.id,
              creditedSounds: [selected, secondary],
            );
            expect(result, isTrue);
            expect(
              capturedTags,
              containsAll([
                ['allow_audio_reuse', '$expectedReuse'],
                ['allow_video_reuse', '$expectedReuse'],
              ]),
            );
            final audioTags =
                verify(
                      () => authService.createAndSignEvent(
                        kind: audioEventKind,
                        content: any(named: 'content'),
                        tags: captureAny(named: 'tags'),
                        createdAt: any(named: 'createdAt'),
                      ),
                    ).captured.single
                    as List<List<String>>;
            expect(
              audioTags,
              contains(equals(['allow_audio_reuse', '$expectedReuse'])),
            );
          },
        );
      }
    });

    test(
      'publishes provider credit for a timeline-only catalog track',
      () async {
        final signed = <Event>[];
        when(
          () => authService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer((call) async {
          final event = Event(
            testPubkey,
            call.namedArguments[#kind] as int,
            call.namedArguments[#tags] as List<List<String>>,
            call.namedArguments[#content] as String,
          );
          signed.add(event);
          return event;
        });
        when(
          () => nostrClient.publishEventAwaitOk(
            any(),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (call) async => PublishOutcome(
            eventId: (call.positionalArguments.single as Event).id,
            acceptedBy: const ['wss://relay.divine.video'],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );
        final bundled = AudioEvent.fromBundledSound(
          VineSound(
            id: 'fixture',
            title: 'Bundled fixture',
            assetPath: 'assets/sounds/fixture.mp3',
            duration: const Duration(seconds: 1),
          ),
        );
        final song = AudioEvent(
          id: 'apple_music_fixture',
          pubkey: AudioEvent.externalProviderMarker,
          createdAt: 0,
          url: 'https://example.com/preview.m4a',
          externalSource: AudioExternalSource(
            provider: 'apple_music',
            providerSoundId: 'fixture',
            providerName: 'Apple Music',
            creatorName: 'Synthetic artist',
            sourceUrl: 'https://example.com/song',
            license: AudioLicenseMetadata(
              type: 'test-preview',
              name: 'Test preview',
              url: 'https://example.com/terms',
              allowsCommercialUse: false,
              allowsDerivatives: false,
              requiresAttribution: false,
            ),
          ),
        );
        final result = await publisher.publishVideoEvent(
          upload: createUpload(),
          allowVideoReuse: true,
          allowAudioReuse: true,
          creditedSounds: [bundled, song],
        );
        expect(result, isTrue);
        final bridge = signed.singleWhere(
          (event) => event.kind == audioEventKind,
        );
        final video = signed.singleWhere(
          (event) => event.kind != audioEventKind,
        );
        expect(
          bridge.tags,
          containsAll([
            ['source', 'https://example.com/song'],
            ['creator', 'Synthetic artist'],
            ['proxy', 'fixture', 'apple_music'],
            ['allow_audio_reuse', 'false'],
          ]),
        );
        expect(
          video.tags,
          containsAll([
            ['e', bridge.id, 'wss://relay.divine.video', 'audio'],
            ['allow_audio_reuse', 'false'],
            ['allow_video_reuse', 'false'],
          ]),
        );
      },
    );

    test('provider license can forbid further reuse', () async {
      stubSignAndPublish();
      final sound = AudioEvent(
        id: 'freesound:locked',
        pubkey: AudioEvent.externalProviderMarker,
        createdAt: 0,
        url: 'https://cdn.example.com/locked.mp3',
        externalSource: AudioExternalSource(
          provider: 'freesound',
          providerSoundId: 'locked',
          providerName: 'Freesound',
          creatorName: 'Catalog Artist',
          sourceUrl: 'https://freesound.org/s/locked/',
          license: AudioLicenseMetadata(
            type: 'no-derivatives',
            name: 'No derivatives',
            url: 'https://license.example/no-derivatives',
            allowsCommercialUse: true,
            allowsDerivatives: false,
            requiresAttribution: true,
          ),
        ),
      );

      expect(
        await publisher.publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          selectedAudio: sound,
          selectedAudioEventId: sound.id,
          allowAudioReuse: true,
        ),
        isTrue,
      );

      final tags =
          verify(
                () => authService.createAndSignEvent(
                  kind: audioEventKind,
                  content: any(named: 'content'),
                  tags: captureAny(named: 'tags'),
                  createdAt: any(named: 'createdAt'),
                ),
              ).captured.single
              as List<List<String>>;
      expect(_containsTag(tags, const ['allow_audio_reuse', 'false']), isTrue);
    });

    test(
      'blocks provider audio without durable credit only when reuse is asked '
      'for',
      () async {
        stubSignAndPublish();

        expect(
          await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(localVideoPath: '/tmp/divine-video-6185.mp4'),
            allowAudioReuse: true,
            selectedAudio: _uncreditedProviderSound,
            selectedAudioEventId: _uncreditedProviderSound.id,
          ),
          isFalse,
        );
        verifyNever(
          () => authService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        );
      },
    );

    test(
      'publishes without the provider reference when reuse was never asked for',
      () async {
        stubSignAndPublish();

        expect(
          await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(),
            selectedAudio: _uncreditedProviderSound,
            selectedAudioEventId: _uncreditedProviderSound.id,
          ),
          isTrue,
        );
        verifyNever(
          () => authService.createAndSignEvent(
            kind: audioEventKind,
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        );
      },
    );

    test('credits the provider when the catalog row has no creator', () async {
      stubSignAndPublish();
      final thinCatalogRow = AudioEvent(
        id: 'freesound:thin',
        pubkey: AudioEvent.externalProviderMarker,
        createdAt: 0,
        url: 'https://cdn.example.com/thin.mp3',
        externalSource: AudioExternalSource(
          provider: 'freesound',
          providerSoundId: 'thin',
          providerName: 'Freesound',
          sourceUrl: 'https://freesound.org/s/thin/',
          license: AudioLicenseMetadata(
            type: 'cc0',
            name: 'CC0',
            url: 'https://creativecommons.org/publicdomain/zero/1.0/',
            allowsCommercialUse: true,
            allowsDerivatives: true,
            requiresAttribution: false,
          ),
        ),
      );

      expect(
        await publisher.publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(localVideoPath: '/tmp/divine-video-6185.mp4'),
          allowAudioReuse: true,
          selectedAudio: thinCatalogRow,
          selectedAudioEventId: thinCatalogRow.id,
        ),
        isTrue,
      );
      final audioContent =
          verify(
                () => authService.createAndSignEvent(
                  kind: audioEventKind,
                  content: captureAny(named: 'content'),
                  tags: any(named: 'tags'),
                  createdAt: any(named: 'createdAt'),
                ),
              ).captured.single
              as String;
      expect(audioContent, contains('Freesound'));
    });

    group('local imported audio', () {
      late _MockBlossomUploadService blossomUploadService;
      late _MockSavedSoundsService savedSoundsService;
      late _MockSoundSyncRepository syncRepository;
      late List<Event> signedEvents;

      setUp(() {
        blossomUploadService = _MockBlossomUploadService();
        savedSoundsService = _MockSavedSoundsService();
        syncRepository = _MockSoundSyncRepository();
        signedEvents = [];

        publisher = VideoEventPublisher(
          uploadManager: uploadManager,
          nostrService: nostrClient,
          authService: authService,
          videoEventService: videoEventService,
          blossomUploadService: blossomUploadService,
          savedSoundsService: savedSoundsService,
          soundSyncRepositoryGetter: () => syncRepository,
        );

        when(savedSoundsService.loadSounds).thenReturn(const []);

        when(
          () => savedSoundsService.saveSound(any()),
        ).thenAnswer((_) async => SavedSoundSaveResult.saved);

        when(
          () => syncRepository.publishLocalChange(any()),
        ).thenAnswer((_) async {});

        when(
          () => authService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((invocation) async {
          final kind = invocation.namedArguments[#kind] as int;
          final content = invocation.namedArguments[#content] as String;
          final tags = invocation.namedArguments[#tags] as List<List<String>>;
          final event = Event(testPubkey, kind, tags, content);
          signedEvents.add(event);
          return event;
        });

        when(
          () => nostrClient.publishEventAwaitOk(
            any(),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.divine.video'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });
      });

      test(
        'publishes local imported audio before video and tags video event',
        () async {
          final audioFile = File(
            '${Directory.systemTemp.path}/imported_audio.mp3',
          );
          await audioFile.writeAsBytes([1, 2, 3]);
          addTearDown(() {
            if (audioFile.existsSync()) audioFile.deleteSync();
          });

          final localAudio = AudioEvent.fromLocalImport(
            id: 'local_import_1700000000000',
            filePath: audioFile.path,
            createdAt: 1700000000,
            title: 'imported_audio',
            mimeType: 'audio/mpeg',
            duration: 3,
          );

          when(
            () => blossomUploadService.uploadAudio(
              audioFile: any(named: 'audioFile'),
              mimeType: 'audio/mpeg',
              onProgress: any(named: 'onProgress'),
            ),
          ).thenAnswer(
            (_) async => const BlossomUploadResult(
              success: true,
              url: 'https://cdn.example/audiohash',
              fallbackUrl: 'https://cdn.example/audiohash',
              videoId: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            ),
          );

          final result = await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(),
            allowAudioReuse: true,
            selectedAudio: localAudio,
            audioShareAttribution: const AudioShareAttribution(
              title: 'Rain on a roof',
              creatorName: 'Field Recordist',
              creatorUrl: 'https://creator.example/profile',
              sourceUrl: 'https://creator.example/rain',
              licenseName: 'CC BY 4.0',
              licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
              publicTags: ['rain', 'field-recording'],
              confirmedOwnWork: false,
            ),
          );

          expect(result, isTrue);

          final audioEvent = signedEvents.singleWhere(
            (event) => event.kind == audioEventKind,
          );
          expect(
            _containsTag(audioEvent.tags, const [
              'url',
              'https://cdn.example/audiohash',
            ]),
            isTrue,
          );
          expect(
            _containsTag(audioEvent.tags, const ['m', 'audio/mpeg']),
            isTrue,
          );
          expect(
            _containsTag(audioEvent.tags, const [
              'x',
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            ]),
            isTrue,
          );
          expect(_containsTag(audioEvent.tags, const ['size', '3']), isTrue);
          expect(
            _containsTag(audioEvent.tags, const ['title', 'Rain on a roof']),
            isTrue,
          );
          expect(
            _containsTag(audioEvent.tags, const ['creator', 'Field Recordist']),
            isTrue,
          );
          expect(
            _containsTag(audioEvent.tags, const ['allow_audio_reuse', 'true']),
            isTrue,
          );
          final publishedAudio = [
            audioEvent.content,
            ...audioEvent.tags.expand((tag) => tag),
          ].join(' ');
          expect(publishedAudio, isNot(contains('imported_audio')));
          expect(publishedAudio, isNot(contains('personalLabel')));
          expect(publishedAudio, isNot(contains('personalHashtags')));

          final videoEvent = signedEvents.singleWhere(
            (event) => event.kind != audioEventKind,
          );
          expect(
            _containsTag(videoEvent.tags, [
              'e',
              audioEvent.id,
              'wss://relay.divine.video',
              'audio',
            ]),
            isTrue,
          );
          verify(() => savedSoundsService.saveSound(any())).called(1);
          verify(
            () => syncRepository.publishLocalChange(audioEvent.id),
          ).called(1);
        },
      );

      test('a sync failure does not fail the video publish', () async {
        when(
          () => syncRepository.publishLocalChange(any()),
        ).thenThrow(SyncIndexException('relay down'));

        final audioFile = File(
          '${Directory.systemTemp.path}/imported_audio_sync_failure.mp3',
        );
        await audioFile.writeAsBytes([1, 2, 3]);
        addTearDown(() {
          if (audioFile.existsSync()) audioFile.deleteSync();
        });

        when(
          () => blossomUploadService.uploadAudio(
            audioFile: any(named: 'audioFile'),
            mimeType: 'audio/mpeg',
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer(
          (_) async => const BlossomUploadResult(
            success: true,
            url: 'https://cdn.example/audiohash',
            fallbackUrl: 'https://cdn.example/audiohash',
            videoId: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          ),
        );

        final result = await publisher.publishVideoEvent(
          allowVideoReuse: false,
          upload: createUpload(),
          allowAudioReuse: true,
          selectedAudio: AudioEvent.fromLocalImport(
            id: 'local_import_1700000000001',
            filePath: audioFile.path,
            createdAt: 1700000000,
            title: 'imported_audio_sync_failure',
            mimeType: 'audio/mpeg',
            duration: 3,
          ),
          audioShareAttribution: const AudioShareAttribution(
            title: 'Rain on a roof',
            creatorName: 'Field Recordist',
            creatorUrl: 'https://creator.example/profile',
            sourceUrl: 'https://creator.example/rain',
            licenseName: 'CC BY 4.0',
            licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
            publicTags: ['rain', 'field-recording'],
            confirmedOwnWork: false,
          ),
        );

        expect(result, isTrue);
        verify(() => savedSoundsService.saveSound(any())).called(1);
        // The mirror sits inside an enclosing catch-and-log, so without
        // this the test would pass unchanged even if _mirrorSavedSound's
        // own try/catch — or the mirror call entirely — were deleted.
        verify(() => syncRepository.publishLocalChange(any())).called(1);
      });

      test(
        'publishes video privately without uploading a local import',
        () async {
          final localAudio = AudioEvent.fromLocalImport(
            id: 'local_import_1700000000000',
            filePath: '${Directory.systemTemp.path}/private_import.mp3',
            createdAt: 1700000000,
            title: 'private',
            mimeType: 'audio/mpeg',
          );

          final result = await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(),
            selectedAudio: localAudio,
          );

          expect(result, isTrue);
          expect(
            signedEvents.where((event) => event.kind == audioEventKind),
            isEmpty,
          );
          verifyNever(
            () => blossomUploadService.uploadAudio(
              audioFile: any(named: 'audioFile'),
              mimeType: any(named: 'mimeType'),
              onProgress: any(named: 'onProgress'),
            ),
          );
        },
      );

      test(
        'rejects reusable local import without public attribution before upload',
        () async {
          final localAudio = AudioEvent.fromLocalImport(
            id: 'local_import_1700000000000',
            filePath: '${Directory.systemTemp.path}/private_import.mp3',
            createdAt: 1700000000,
            title: 'private',
            mimeType: 'audio/mpeg',
          );

          final result = await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(),
            selectedAudio: localAudio,
            allowAudioReuse: true,
          );

          expect(result, isFalse);
          expect(signedEvents, isEmpty);
          verifyNever(
            () => blossomUploadService.uploadAudio(
              audioFile: any(named: 'audioFile'),
              mimeType: any(named: 'mimeType'),
              onProgress: any(named: 'onProgress'),
            ),
          );
        },
      );

      test(
        'blocks reusable local import when attributed audio cannot be published',
        () async {
          final localAudio = AudioEvent.fromLocalImport(
            id: 'local_import_1700000000000',
            filePath: '${Directory.systemTemp.path}/missing_imported_audio.mp3',
            createdAt: 1700000000,
            title: 'missing',
            mimeType: 'audio/mpeg',
          );

          final result = await publisher.publishVideoEvent(
            allowVideoReuse: false,
            upload: createUpload(),
            selectedAudio: localAudio,
            allowAudioReuse: true,
            audioShareAttribution: const AudioShareAttribution(
              title: 'Missing sound',
              creatorName: 'Me',
              publicTags: [],
              confirmedOwnWork: true,
            ),
          );

          expect(result, isFalse);
          expect(
            signedEvents.where((event) => event.kind != audioEventKind),
            isEmpty,
          );
        },
      );
    });
  });
}

/// A catalog row with neither a creator nor a source URL — no durable public
/// credit can be built from it.
final _uncreditedProviderSound = AudioEvent(
  id: 'freesound:uncredited',
  pubkey: AudioEvent.externalProviderMarker,
  createdAt: 0,
  url: 'https://cdn.example.com/uncredited.mp3',
  externalSource: AudioExternalSource(
    provider: 'freesound',
    providerSoundId: 'uncredited',
    providerName: 'Freesound',
    license: AudioLicenseMetadata(
      type: 'cc0',
      name: 'CC0',
      url: 'https://creativecommons.org/publicdomain/zero/1.0/',
      allowsCommercialUse: true,
      allowsDerivatives: true,
      requiresAttribution: false,
    ),
  ),
);
