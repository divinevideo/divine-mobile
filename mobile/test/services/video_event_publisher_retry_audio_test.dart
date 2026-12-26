// ABOUTME: #9303 regression tests: a retry that sends an already signed video
// ABOUTME: must leave the sound that video was signed with alone.

import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show AudioEvent, AudioExternalSource, AudioLicenseMetadata, audioEventKind;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/services/audio_extraction_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/sound_silence_trimmer.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

class _MockUploadManager extends Mock implements UploadManager {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockAudioExtractionService extends Mock
    implements AudioExtractionService {}

class _MockPersonalEventCacheService extends Mock
    implements PersonalEventCacheService {}

class _MockSoundSilenceTrimmer extends Mock implements SoundSilenceTrimmer {}

class _FakeEvent extends Fake implements Event {}

void main() {
  group('VideoEventPublisher retry of a video with a sound (#9303)', () {
    const relay = 'wss://relay.divine.video';
    final owner = testPubkeyFromSeed(1);
    final otherCreator = testPubkeyFromSeed(2);

    late _MockAudioExtractionService audioExtraction;
    late SavedSoundsService mySounds;
    late VideoEventPublisher publisher;
    late Directory tempDir;
    late PendingUpload upload;
    late Map<String, Event> onRelay;
    late bool relayTakesVideos;
    late bool reuseCheckPasses;

    setUpAll(() {
      registerFallbackValue(_FakeEvent());
      registerFallbackValue(UploadStatus.pending);
      registerFallbackValue(File(''));
      registerFallbackValue(Duration.zero);
      registerFallbackValue(const AudibleSound(path: '', mimeType: ''));
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      Nip89ClientTag.resetForTest();
      tempDir = Directory.systemTemp.createTempSync('retry_audio_test');
      mySounds = SavedSoundsService(
        await SharedPreferences.getInstance(),
        pubkeyHex: owner,
      );
      onRelay = <String, Event>{};
      relayTakesVideos = true;
      reuseCheckPasses = true;
      upload = PendingUpload(
        id: 'upload',
        localVideoPath: '${tempDir.path}/video.mp4',
        nostrPubkey: owner,
        status: UploadStatus.readyToPublish,
        createdAt: DateTime.utc(2026, 12, 23),
        videoId: 'video',
        title: 'Plants',
        blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
        cdnUrl: 'https://cdn.example.com/video.mp4',
        fallbackUrl: 'https://cdn.example.com/video.mp4',
      );

      // The upload record and the signed-event cache outlive an attempt, as
      // they do in the app: Try Again finds the signed video through them.
      final uploadManager = _MockUploadManager();
      when(
        () => uploadManager.updateUploadStatus(
          any(),
          any(),
          nostrEventId: any(named: 'nostrEventId'),
        ),
      ).thenAnswer((invocation) async {
        upload = upload.copyWith(
          nostrEventId: invocation.namedArguments[#nostrEventId] as String?,
        );
      });
      final signedEvents = <String, Event>{};
      final personalEventCache = _MockPersonalEventCacheService();
      when(() => personalEventCache.cacheUserEvent(any())).thenAnswer((
        invocation,
      ) {
        final event = invocation.positionalArguments.first as Event;
        signedEvents[event.id] = event;
      });
      when(
        () => personalEventCache.getEventById(any()),
      ).thenAnswer((i) => signedEvents[i.positionalArguments.first]);

      var clock = 1700000000;
      final authService = _MockAuthService();
      when(() => authService.isAuthenticated).thenReturn(true);
      when(() => authService.currentPublicKeyHex).thenReturn(owner);
      when(
        () => authService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        final kind = invocation.namedArguments[#kind] as int;
        return Event(
          owner,
          kind,
          [
            ...invocation.namedArguments[#tags] as List<List<String>>,
            // Mirrors SignerFactory.createAndSignEvent; a cached video whose
            // tag no longer matches the preference is not sent again.
            if (await Nip89ClientTag.wantsClientTag(kind)) Nip89ClientTag.tag,
          ],
          invocation.namedArguments[#content] as String,
          // Like a real signer: stamped now, so no two events share an id.
          createdAt: clock++,
        );
      });

      final nostrClient = _MockNostrClient();
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelays).thenReturn(const [relay]);
      when(() => nostrClient.connectedRelays).thenReturn(const [relay]);
      when(() => nostrClient.publicKey).thenReturn(owner);
      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        final accepted = event.kind == audioEventKind || relayTakesVideos;
        if (accepted) onRelay[event.id] = event;
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: accepted ? const [relay] : const [],
          rejectedBy: accepted ? const {} : const {relay: 'blocked: refused'},
          noResponseFrom: const [],
        );
      });

      audioExtraction = _MockAudioExtractionService();
      when(
        () => audioExtraction.extractAudio(videoPath: any(named: 'videoPath')),
      ).thenAnswer(
        (_) async => AudioExtractionResult(
          audioFilePath: '${tempDir.path}/extracted.m4a',
          duration: 6,
          fileSize: 12345,
          sha256Hash: 'a' * 64,
          mimeType: 'audio/m4a',
        ),
      );
      when(
        () => audioExtraction.cleanupAudioFile(any()),
      ).thenAnswer((_) async {});
      final blossom = _MockBlossomUploadService();
      when(
        () => blossom.uploadAudio(
          audioFile: any(named: 'audioFile'),
          mimeType: any(named: 'mimeType'),
        ),
      ).thenAnswer(
        (_) async => BlossomUploadResult(
          success: true,
          url: 'https://cdn.example.com/audio.m4a',
          fallbackUrl: 'https://cdn.example.com/audio.m4a',
          videoId: 'a' * 64,
        ),
      );
      final trimmer = _MockSoundSilenceTrimmer();
      when(
        () => trimmer.trim(
          path: any(named: 'path'),
          mimeType: any(named: 'mimeType'),
        ),
      ).thenAnswer(
        (invocation) async => AudibleSound(
          path: invocation.namedArguments[#path] as String,
          mimeType: invocation.namedArguments[#mimeType] as String,
        ),
      );
      when(() => trimmer.deleteTrimmedCopy(any())).thenAnswer((_) async {});

      publisher = VideoEventPublisher(
        uploadManager: uploadManager,
        nostrService: nostrClient,
        authService: authService,
        personalEventCache: personalEventCache,
        blossomUploadService: blossom,
        audioExtractionService: audioExtraction,
        soundSilenceTrimmer: trimmer,
        savedSoundsService: mySounds,
        audioReuseConsentChecker: (_) async => reuseCheckPasses,
      );
    });

    tearDown(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      Nip89ClientTag.resetForTest();
      tempDir.deleteSync(recursive: true);
    });

    AudioEvent importedSound() {
      final file = File('${tempDir.path}/import.mp3')
        ..writeAsBytesSync(const [1, 2, 3]);
      return AudioEvent(
        id: '${AudioEvent.localImportMarker}_take-1',
        pubkey: AudioEvent.localImportMarker,
        createdAt: 0,
        url: file.path,
        mimeType: 'audio/mpeg',
        title: 'My import',
        duration: 6,
      );
    }

    AudioEvent catalogueSound() => AudioEvent(
      id: 'freesound-1',
      pubkey: AudioEvent.externalProviderMarker,
      createdAt: 0,
      url: 'https://cdn.example.com/rain.mp3',
      title: 'Rain',
      externalSource: AudioExternalSource(
        provider: 'freesound',
        providerSoundId: '1',
        providerName: 'Freesound',
        creatorName: 'Someone',
        sourceUrl: 'https://freesound.example/sounds/1',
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

    Future<bool> post({
      AudioEvent? sound,
      bool allowAudioReuse = true,
      void Function()? onAudioReuseDegraded,
    }) => publisher.publishDirectUpload(
      upload,
      allowVideoReuse: false,
      allowAudioReuse: allowAudioReuse,
      selectedAudio: sound,
      selectedAudioEventId: sound?.id,
      audioShareAttribution: sound != null && sound.isLocalImport
          ? AudioShareAttribution(
              title: 'My import',
              creatorName: 'Me',
              creatorPubkey: owner,
              publicTags: const [],
              confirmedOwnWork: true,
            )
          : null,
      onAudioReuseDegraded: onAudioReuseDegraded,
    );

    Iterable<Event> relayed(int kind) =>
        onRelay.values.where((event) => event.kind == kind);

    Event relayedVideo() =>
        relayed(NIP71VideoKinds.addressableShortVideo).single;

    String? soundIdOf(Event video) => video.tags
        .where((tag) => tag.first == 'e' && tag.last == 'audio')
        .map((tag) => tag[1])
        .firstOrNull;

    for (final (name, sound, allowAudioReuse, savedSounds) in [
      ('a recorded sound', () => null, true, 1),
      ('an imported sound', importedSound, true, 1),
      ('a catalogue sound', catalogueSound, false, 0),
    ]) {
      test('publishes $name only once', () async {
        final selected = sound();
        relayTakesVideos = false;
        expect(
          await post(sound: selected, allowAudioReuse: allowAudioReuse),
          isFalse,
        );

        relayTakesVideos = true;
        expect(
          await post(sound: selected, allowAudioReuse: allowAudioReuse),
          isTrue,
        );

        final soundIds = relayed(audioEventKind).map((event) => event.id);
        expect(soundIds, hasLength(1));
        expect(soundIdOf(relayedVideo()), equals(soundIds.single));
        expect(mySounds.loadSavedSounds(), hasLength(savedSounds));
      });
    }

    test('does not report the sound lost when the video has it', () async {
      relayTakesVideos = false;
      expect(await post(), isFalse);

      relayTakesVideos = true;
      when(
        () => audioExtraction.extractAudio(videoPath: any(named: 'videoPath')),
      ).thenThrow(const AudioExtractionException('extraction failed'));
      var reportedLost = false;
      expect(
        await post(onAudioReuseDegraded: () => reportedLost = true),
        isTrue,
      );

      expect(soundIdOf(relayedVideo()), isNotNull);
      expect(reportedLost, isFalse);
    });

    test('holds the video back until its sound may be reused', () async {
      final sound = AudioEvent(
        id: 'd' * 64,
        pubkey: otherCreator,
        createdAt: 0,
        url: 'https://cdn.example.com/theirs.mp3',
        title: 'Theirs',
        sourceVideoReference: '34236:$otherCreator:their-video',
        hasExplicitReuseConsent: true,
      );
      relayTakesVideos = false;
      expect(await post(sound: sound, allowAudioReuse: false), isFalse);

      relayTakesVideos = true;
      reuseCheckPasses = false;
      expect(await post(sound: sound, allowAudioReuse: false), isFalse);
      expect(onRelay, isEmpty);

      reuseCheckPasses = true;
      expect(await post(sound: sound, allowAudioReuse: false), isTrue);
      expect(soundIdOf(relayedVideo()), equals(sound.id));
    });

    test('still adds the sound when the video is signed again', () async {
      relayTakesVideos = false;
      expect(await post(), isFalse);

      relayTakesVideos = true;
      await Nip89ClientTag.setEnabled(enabled: false);
      expect(await post(), isTrue);

      final video = relayedVideo();
      expect(Nip89ClientTag.hasClientTag(video.tags), isFalse);
      expect(onRelay, contains(soundIdOf(video)));
    });
  });
}
