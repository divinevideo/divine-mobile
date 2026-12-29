// ABOUTME: #12434 regression tests: posting a failed video again publishes the
// ABOUTME: details the creator set since, and still shares its sound only once.

import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show
        AudioEvent,
        AudioExternalSource,
        AudioLicenseMetadata,
        UserProfile,
        VideoStickerKind,
        VideoStickerRegion,
        audioEventKind;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/services/audio_extraction_service.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/sound_silence_trimmer.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:poll_repository/poll_repository.dart' show Poll;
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

/// What Post details showed when the creator tapped Post.
class _Details {
  const _Details({
    this.title = 'Plants',
    this.description = 'My balcony',
    this.hashtags = const ['plants'],
    this.contentWarning,
    this.language = 'en',
    this.expiresIn = const Duration(days: 1),
    this.collaborators = const [],
    this.mentions = const [],
    this.inspiredBy,
    this.captions = const [],
    this.allowVideoReuse = true,
    this.allowAudioReuse = true,
    this.credit,
  });

  final String title;
  final String description;
  final List<String> hashtags;
  final String? contentWarning;
  final String? language;
  final Duration? expiresIn;
  final List<String> collaborators;
  final List<String> mentions;
  final String? inspiredBy;
  final List<String> captions;
  final bool allowVideoReuse;
  final bool allowAudioReuse;
  final AudioShareAttribution? credit;
}

void main() {
  group('VideoEventPublisher retry of a video edited since (#12434)', () {
    const relay = 'wss://relay.divine.video';
    final owner = testPubkeyFromSeed(1);
    final friend = testPubkeyFromSeed(2);
    final otherCreator = testPubkeyFromSeed(3);

    late SavedSoundsService mySounds;
    late VideoEventPublisher publisher;
    late Directory tempDir;
    late PendingUpload upload;
    late List<Event> onRelay;
    late List<Event> signedVideos;
    late bool relayTakesVideos;
    late bool signerTakesVideos;
    late Set<String> silentFiles;
    late List<String> connected;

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
      tempDir = Directory.systemTemp.createTempSync('retry_edits_test');
      mySounds = SavedSoundsService(
        await SharedPreferences.getInstance(),
        pubkeyHex: owner,
      );
      onRelay = [];
      signedVideos = [];
      relayTakesVideos = false;
      signerTakesVideos = true;
      silentFiles = {};
      connected = const [relay];
      upload = PendingUpload(
        id: 'upload',
        localVideoPath: '${tempDir.path}/video.mp4',
        nostrPubkey: owner,
        status: UploadStatus.readyToPublish,
        createdAt: DateTime.utc(2026, 12, 28),
        videoId: 'video',
        title: 'Plants',
        blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
        cdnUrl: 'https://cdn.example.com/video.mp4',
        fallbackUrl: 'https://cdn.example.com/video.mp4',
      );

      // The upload record and the signed-event cache outlive an attempt, as
      // they do in the app: a retry finds the signed video through them.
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
      final cachedEvents = <String, Event>{};
      final personalEventCache = _MockPersonalEventCacheService();
      when(() => personalEventCache.cacheUserEvent(any())).thenAnswer((
        invocation,
      ) {
        final event = invocation.positionalArguments.first as Event;
        cachedEvents[event.id] = event;
      });
      when(
        () => personalEventCache.getEventById(any()),
      ).thenAnswer((i) => cachedEvents[i.positionalArguments.first]);

      // Both attempts happen within one second, where only an explicit
      // `created_at` makes the second video the newer one.
      // Preparing a sound takes a while, so each one is signed later.
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      var soundsSigned = 0;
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
        final event = Event(
          owner,
          kind,
          [
            ...invocation.namedArguments[#tags] as List<List<String>>,
            // Mirrors SignerFactory.createAndSignEvent.
            if (await Nip89ClientTag.wantsClientTag(kind)) Nip89ClientTag.tag,
          ],
          invocation.namedArguments[#content] as String,
          createdAt:
              invocation.namedArguments[#createdAt] as int? ??
              (kind == audioEventKind ? now + soundsSigned++ : now),
        );
        if (kind != audioEventKind) {
          if (!signerTakesVideos) return null;
          signedVideos.add(event);
        }
        return event;
      });

      final nostrClient = _MockNostrClient();
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelays).thenReturn(const [relay]);
      when(() => nostrClient.connectedRelays).thenAnswer((_) => connected);
      when(() => nostrClient.publicKey).thenReturn(owner);
      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        final accepted = event.kind == audioEventKind || relayTakesVideos;
        if (accepted) {
          onRelay
            ..removeWhere((known) => known.id == event.id)
            ..add(event);
        }
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: accepted ? const [relay] : const [],
          rejectedBy: accepted ? const {} : const {relay: 'blocked: refused'},
          noResponseFrom: const [],
        );
      });

      final audioExtraction = _MockAudioExtractionService();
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
      ).thenAnswer((invocation) async {
        final path = invocation.namedArguments[#path] as String;
        return silentFiles.contains(path)
            ? const SilentSound()
            : AudibleSound(
                path: path,
                mimeType: invocation.namedArguments[#mimeType] as String,
              );
      });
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

    AudioShareAttribution ownCredit(String title) =>
        AudioShareAttribution.forOwnedSound(
          title: title,
          publisherName: 'Me',
          publisherPubkey: owner,
        );

    // Post details credits an import without the poster's pubkey.
    AudioShareAttribution importCredit({
      String creatorName = 'Band',
      String? sourceUrl,
      List<String> publicTags = const [],
    }) => AudioShareAttribution(
      title: 'My import',
      creatorName: creatorName,
      sourceUrl: sourceUrl,
      publicTags: publicTags,
      confirmedOwnWork: true,
    );

    Future<bool> post(_Details details, {AudioEvent? sound, Poll? poll}) {
      final expiresIn = details.expiresIn;
      return publisher.publishVideoEvent(
        upload: upload,
        title: details.title,
        description: details.description,
        hashtags: details.hashtags,
        contentWarning: details.contentWarning,
        language: details.language,
        expirationTimestamp: expiresIn == null
            ? null
            : DateTime.now().add(expiresIn).millisecondsSinceEpoch ~/ 1000,
        collaboratorPubkeys: details.collaborators,
        mentionedPubkeys: details.mentions,
        inspiredByAddressableId: details.inspiredBy,
        textTrackRefs: details.captions,
        allowVideoReuse: details.allowVideoReuse,
        allowAudioReuse: details.allowAudioReuse,
        selectedAudio: sound,
        selectedAudioEventId: sound?.id,
        audioShareAttribution: details.credit,
        poll: poll,
        stickerRegions: [
          if (poll != null)
            VideoStickerRegion(
              kind: VideoStickerKind.poll,
              target: '',
              centerX: 0.5,
              centerY: 0.5,
              width: 0.6,
              height: 0.3,
              style: 'light',
              label: poll.question,
            ),
        ],
      );
    }

    /// Posts [first], which the relay refuses, then [second], which it takes.
    Future<Event> postTwice(
      _Details first,
      _Details second, {
      AudioEvent? sound,
    }) async {
      expect(await post(first, sound: sound), isFalse);
      relayTakesVideos = true;
      expect(await post(second, sound: sound), isTrue);
      return onRelay.singleWhere(
        (event) => event.kind == NIP71VideoKinds.addressableShortVideo,
      );
    }

    List<List<String>> tagsOf(Event event, String name) => [
      for (final tag in event.tags)
        if (tag.first == name) tag,
    ];

    Iterable<Event> soundsOnRelay() =>
        onRelay.where((event) => event.kind == audioEventKind);

    String? soundIdOf(Event video) => video.tags
        .where((tag) => tag.first == 'e' && tag.last == 'audio')
        .map((tag) => tag[1])
        .firstOrNull;

    final edits = <String, (_Details, _Details, void Function(Event))>{
      'title': (
        const _Details(),
        const _Details(title: 'Garden'),
        (video) {
          expect(tagsOf(video, 'title').single[1], equals('Garden'));
        },
      ),
      'description': (
        const _Details(),
        const _Details(description: 'My garden'),
        (video) {
          expect(video.content, equals('My garden'));
          expect(tagsOf(video, 'summary').single[1], equals('My garden'));
        },
      ),
      'hashtags': (
        const _Details(),
        const _Details(hashtags: ['plants', 'garden']),
        (video) {
          expect(
            tagsOf(video, 't').map((tag) => tag[1]),
            equals(['plants', 'garden']),
          );
        },
      ),
      'content warning': (
        const _Details(),
        const _Details(contentWarning: 'nudity'),
        (video) {
          expect(tagsOf(video, 'content-warning').single[1], equals('nudity'));
        },
      ),
      'a removed content warning': (
        const _Details(contentWarning: 'nudity'),
        const _Details(),
        (video) => expect(tagsOf(video, 'content-warning'), isEmpty),
      ),
      'language': (
        const _Details(),
        const _Details(language: 'de'),
        (video) => expect(tagsOf(video, 'l').single[1], equals('de')),
      ),
      'a longer lifetime': (
        const _Details(),
        const _Details(expiresIn: Duration(days: 7)),
        (video) {
          final lifetime =
              int.parse(tagsOf(video, 'expiration').single[1]) -
              int.parse(tagsOf(video, 'published_at').single[1]);
          expect(
            lifetime,
            closeTo(const Duration(days: 7).inSeconds, 60),
          );
        },
      ),
      'a removed expiry': (
        const _Details(),
        const _Details(expiresIn: null),
        (video) => expect(tagsOf(video, 'expiration'), isEmpty),
      ),
      'collaborators': (
        const _Details(),
        _Details(collaborators: [friend]),
        (video) {
          expect(
            tagsOf(video, 'p').single,
            equals(['p', friend, relay, 'collaborator']),
          );
        },
      ),
      'a mention that was not found before': (
        const _Details(),
        _Details(mentions: [friend]),
        (video) {
          expect(
            tagsOf(video, 'p').single,
            equals(['p', friend, relay, 'mention']),
          );
        },
      ),
      'the video it was inspired by': (
        const _Details(),
        _Details(inspiredBy: '34236:$otherCreator:their-video'),
        (video) {
          expect(
            tagsOf(video, 'a').single[1],
            equals('34236:$otherCreator:their-video'),
          );
        },
      ),
      'captions that failed to upload before': (
        const _Details(),
        const _Details(captions: ['https://cdn.example.com/captions.vtt']),
        (video) {
          expect(
            tagsOf(video, 'text-track').single[1],
            equals('https://cdn.example.com/captions.vtt'),
          );
        },
      ),
      'video reuse switched off': (
        const _Details(),
        const _Details(allowVideoReuse: false),
        (video) {
          expect(
            tagsOf(video, 'allow_video_reuse').single[1],
            equals('false'),
          );
        },
      ),
      'sound reuse switched off': (
        const _Details(),
        const _Details(allowAudioReuse: false),
        (video) {
          expect(
            tagsOf(video, 'allow_audio_reuse').single[1],
            equals('false'),
          );
          expect(soundIdOf(video), isNull);
        },
      ),
    };
    for (final MapEntry(key: name, value: (first, second, expectEdit))
        in edits.entries) {
      test('publishes a changed post: $name', () async {
        final video = await postTwice(first, second);

        expectEdit(video);
        expect(video.dTagValue, equals('video'));
        expect(video.createdAt, greaterThan(signedVideos.first.createdAt));
        expect(soundsOnRelay(), hasLength(1));
      });
    }

    test('publishes a changed post: cover', () async {
      upload = upload.copyWith(
        thumbnailPath: 'https://cdn.example.com/cover.jpg',
      );
      expect(await post(const _Details()), isFalse);

      upload = upload.copyWith(
        thumbnailPath: 'https://cdn.example.com/other-cover.jpg',
      );
      relayTakesVideos = true;
      expect(await post(const _Details()), isTrue);

      final video = onRelay.singleWhere(
        (event) => event.kind == NIP71VideoKinds.addressableShortVideo,
      );
      expect(
        tagsOf(video, 'imeta').single,
        contains('image https://cdn.example.com/other-cover.jpg'),
      );
      expect(video.dTagValue, equals('video'));
      expect(video.createdAt, greaterThan(signedVideos.first.createdAt));
      expect(soundsOnRelay(), hasLength(1));
    });

    test('sends the video signed before when nothing changed', () async {
      final details = _Details(
        contentWarning: 'nudity',
        collaborators: [friend],
        inspiredBy: '34236:$otherCreator:their-video',
        allowVideoReuse: false,
        credit: ownCredit('Birdsong'),
      );

      final video = await postTwice(details, details);

      expect(video.id, equals(signedVideos.single.id));
      expect(soundsOnRelay(), hasLength(1));
    });

    test('keeps mentions and captions a retry could not look up', () async {
      final video = await postTwice(
        _Details(
          mentions: [friend],
          captions: const ['https://cdn.example.com/captions.vtt'],
        ),
        const _Details(),
      );

      expect(video.id, equals(signedVideos.single.id));
      expect(tagsOf(video, 'p').single[1], equals(friend));
      expect(tagsOf(video, 'text-track'), hasLength(1));
    });

    for (final (name, sound, credit, allowAudioReuse) in [
      ('a recorded sound', () => null, null, true),
      ('an imported sound', importedSound, importCredit(), true),
      ('a catalogue sound', catalogueSound, null, true),
      ('a catalogue sound it only credits', catalogueSound, null, false),
    ]) {
      test('shares $name once when the title changed', () async {
        final video = await postTwice(
          _Details(credit: credit, allowAudioReuse: allowAudioReuse),
          _Details(
            title: 'Garden',
            credit: credit,
            allowAudioReuse: allowAudioReuse,
          ),
          sound: sound(),
        );

        expect(tagsOf(video, 'title').single[1], equals('Garden'));
        expect(soundsOnRelay(), hasLength(1));
        expect(soundIdOf(video), equals(soundsOnRelay().single.id));
      });
    }

    test(
      'shares the sound once when it was removed from My Sounds since',
      () async {
        expect(await post(const _Details()), isFalse);
        final shared = soundsOnRelay().single;
        await mySounds.removeSound(shared.id);
        expect(mySounds.loadSounds(), isEmpty);
        relayTakesVideos = true;

        expect(await post(const _Details(title: 'Garden')), isTrue);

        expect(soundsOnRelay().single.id, equals(shared.id));
        expect(soundIdOf(signedVideos.last), equals(shared.id));
      },
    );

    test('shares the sound when its reuse is switched on', () async {
      final video = await postTwice(
        const _Details(allowAudioReuse: false),
        const _Details(),
      );

      expect(tagsOf(video, 'allow_audio_reuse').single[1], equals('true'));
      expect(soundIdOf(video), equals(soundsOnRelay().single.id));
    });

    test('shares the sound once when its reuse is switched off and on '
        'again', () async {
      expect(await post(const _Details()), isFalse);

      final video = await postTwice(
        const _Details(allowAudioReuse: false),
        const _Details(),
      );

      expect(tagsOf(video, 'allow_audio_reuse').single[1], equals('true'));
      expect(soundIdOf(video), equals(soundsOnRelay().single.id));
    });

    for (final (name, sound, credit) in [
      ('a recorded sound', () => null, ownCredit('Birdsong')),
      ('a recorded sound without a credit', () => null, null),
      ('an imported sound', importedSound, importCredit()),
      ('a catalogue sound', catalogueSound, null),
    ]) {
      test('shares $name once when signing the video failed', () async {
        signerTakesVideos = false;
        expect(await post(_Details(credit: credit), sound: sound()), isFalse);
        signerTakesVideos = true;
        relayTakesVideos = true;

        expect(await post(_Details(credit: credit), sound: sound()), isTrue);

        final shared = soundsOnRelay().single;
        expect(soundIdOf(signedVideos.single), equals(shared.id));
      });
    }

    test('shares a catalogue sound once when another relay is connected first '
        'on the retry', () async {
      final sound = catalogueSound();
      connected = const ['wss://other.example'];
      signerTakesVideos = false;
      expect(await post(const _Details(), sound: sound), isFalse);
      connected = const [relay, 'wss://other.example'];
      signerTakesVideos = true;
      relayTakesVideos = true;

      expect(await post(const _Details(), sound: sound), isTrue);

      final shared = soundsOnRelay().single;
      expect(soundIdOf(signedVideos.single), equals(shared.id));
    });

    test('shares a recorded sound once when no relay took the poll', () async {
      final poll = Poll.choice(
        question: 'Which one?',
        answers: const ['Red', 'Blue'],
      );
      expect(await post(const _Details(), poll: poll), isFalse);
      expect(soundsOnRelay(), hasLength(1));
      relayTakesVideos = true;

      expect(await post(const _Details(), poll: poll), isTrue);

      expect(soundIdOf(onRelay.last), equals(soundsOnRelay().single.id));
    });

    test('shares a catalogue sound once under the same terms when its reuse is '
        'switched off and on again', () async {
      final sound = catalogueSound();
      expect(await post(const _Details(), sound: sound), isFalse);
      final shared = soundsOnRelay().single;
      const declined = _Details(allowAudioReuse: false);
      expect(await post(declined, sound: sound), isFalse);
      relayTakesVideos = true;

      expect(await post(const _Details(), sound: sound), isTrue);

      expect(soundsOnRelay(), hasLength(2));
      expect(soundIdOf(signedVideos.last), equals(shared.id));
    });

    for (final (name, id, pubkey) in [
      ('of another creator', 'c' * 64, otherCreator),
      ('saved from the published video', 'video_${'c' * 64}', owner),
    ]) {
      test('shares its own sound when My Sounds has one $name', () async {
        await mySounds.saveSound(
          AudioEvent(
            id: id,
            pubkey: pubkey,
            createdAt: 1700000000,
            url: 'https://cdn.example.com/other.m4a',
            title: 'Birdsong',
            sourceVideoReference: '34236:$owner:video',
          ),
        );
        relayTakesVideos = true;

        expect(await post(const _Details()), isTrue);

        final shared = soundsOnRelay().single;
        expect(soundIdOf(signedVideos.single), equals(shared.id));
      });
    }

    test('shares the sound of this video when an earlier video has one with '
        'the same credit', () async {
      await mySounds.saveSound(
        AudioEvent(
          id: 'c' * 64,
          pubkey: owner,
          createdAt: 1700000000,
          url: 'https://cdn.example.com/earlier.m4a',
          title: 'Birdsong',
          creatorName: 'Me',
          creatorPubkey: owner,
          sourceVideoReference: '34236:$owner:earlier-video',
        ),
      );
      relayTakesVideos = true;

      expect(await post(_Details(credit: ownCredit('Birdsong'))), isTrue);

      final shared = soundsOnRelay().single;
      expect(soundIdOf(signedVideos.single), equals(shared.id));
    });

    test('publishes a corrected credit once when signing the video failed '
        'after it', () async {
      final corrected = _Details(credit: ownCredit('Robin'));
      expect(await post(_Details(credit: ownCredit('Birdsong'))), isFalse);
      signerTakesVideos = false;
      expect(await post(corrected), isFalse);
      signerTakesVideos = true;
      relayTakesVideos = true;

      expect(await post(corrected), isTrue);

      expect(soundsOnRelay(), hasLength(2));
      final shared = soundsOnRelay().last;
      expect(shared.tags, contains(equals(['title', 'Robin'])));
      expect(soundIdOf(signedVideos.last), equals(shared.id));
    });

    for (final (name, sound, first, second, tag) in [
      (
        'the title of a recorded sound',
        () => null,
        ownCredit('Birdsong'),
        ownCredit('Robin'),
        ['title', 'Robin'],
      ),
      (
        'the creator of an imported sound',
        importedSound,
        importCredit(),
        importCredit(creatorName: 'Orchestra'),
        ['creator', 'Orchestra'],
      ),
      (
        'the source of an imported sound',
        importedSound,
        importCredit(),
        importCredit(sourceUrl: 'https://band.example.com/song'),
        ['source', 'https://band.example.com/song'],
      ),
      (
        'the tags of an imported sound',
        importedSound,
        importCredit(),
        importCredit(publicTags: ['jazz']),
        ['t', 'jazz'],
      ),
    ]) {
      test('publishes a corrected credit: $name', () async {
        final video = await postTwice(
          _Details(credit: first),
          _Details(credit: second),
          sound: sound(),
        );

        final shared = onRelay.singleWhere(
          (event) => event.id == soundIdOf(video),
        );
        expect(shared.tags, contains(equals(tag)));
      });
    }

    test('sends the same video when the sound title was left blank', () async {
      final details = _Details(credit: ownCredit(''));

      final video = await postTwice(details, details);

      expect(video.id, equals(signedVideos.single.id));
      expect(soundsOnRelay(), hasLength(1));
    });

    test('sends the same video when Post details filled in a credit '
        'since', () async {
      final video = await postTwice(
        const _Details(),
        _Details(
          credit: AudioShareAttribution.forOwnedSound(
            title: AudioEvent.originalSoundTitle,
            publisherName: UserProfile.defaultDisplayNameFor(owner),
            publisherPubkey: owner,
          ),
        ),
      );

      expect(video.id, equals(signedVideos.single.id));
      expect(soundsOnRelay(), hasLength(1));
    });

    test('sends the same video when it uses the sound of an earlier '
        'video', () async {
      final earlierSound = AudioEvent(
        id: 'c' * 64,
        pubkey: owner,
        createdAt: 1700000000,
        url: 'https://cdn.example.com/earlier.m4a',
        title: 'Birdsong',
        creatorName: 'Me',
        creatorPubkey: owner,
        sourceVideoReference: '34236:$owner:earlier-video',
      );
      await mySounds.saveSound(earlierSound);
      final details = _Details(credit: ownCredit('Plants'));

      final video = await postTwice(details, details, sound: earlierSound);

      expect(soundIdOf(video), equals(earlierSound.id));
      expect(video.id, equals(signedVideos.single.id));
    });

    test('sends the same video when a silent import shared the video sound '
        'instead', () async {
      final sound = importedSound();
      silentFiles.add(sound.url!);
      final details = _Details(credit: importCredit());

      final video = await postTwice(details, details, sound: sound);

      expect(video.id, equals(signedVideos.single.id));
      expect(soundIdOf(video), equals(soundsOnRelay().single.id));
    });
  });
}
