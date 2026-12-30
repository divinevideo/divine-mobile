// ABOUTME: Tests for VideoAudioPublisher: reuse-consent gating and which sound
// ABOUTME: reference a video publish ends up carrying

import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show AudioEvent, AudioExternalSource, AudioLicenseMetadata, VineSound;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/models/held_post_event.dart';
import 'package:openvine/services/audio_extraction_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/sound_silence_trimmer.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_publish/video_audio_publisher.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockRelayPublisher extends Mock implements SignedEventRelayPublisher {}

class _FakeEvent extends Fake implements Event {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockExtraction extends Mock implements AudioExtractionService {}

class _MockSoundSilenceTrimmer extends Mock implements SoundSilenceTrimmer {}

/// A trimmer that finds every sound audible and cuts nothing.
_MockSoundSilenceTrimmer _passthroughTrimmer() {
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
  return trimmer;
}

Event _signedAudioEvent() => Event.fromJson({
  'id': _soundEventId,
  'pubkey': _self,
  'created_at': 0,
  'kind': 1063,
  'tags': <List<String>>[],
  'content': '',
  'sig': 'sig',
});

const _self =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _other =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _soundEventId =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

AudioEvent _publishedSound({
  required String pubkey,
  bool allowsReuse = true,
  bool hasExplicitReuseConsent = false,
}) => AudioEvent(
  id: _soundEventId,
  pubkey: pubkey,
  createdAt: 0,
  url: 'https://cdn.example/sound.mp3',
  allowsReuse: allowsReuse,
  hasExplicitReuseConsent: hasExplicitReuseConsent,
);

AudioEvent _providerSound() => AudioEvent(
  id: 'freesound-1',
  pubkey: _other,
  createdAt: 0,
  url: 'https://cdn.example/provider.mp3',
  externalSource: AudioExternalSource(
    provider: 'freesound',
    providerSoundId: '1',
    providerName: 'Freesound',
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

const _scheduledCreatedAt = 1800000000;

/// Signs a sound for the time asked, or for [signedCreatedAt] when given.
void _stubScheduledSigning(
  _MockAuthService authService, {
  int signedCreatedAt = _scheduledCreatedAt,
}) {
  when(
    () => authService.createAndSignEvent(
      kind: any(named: 'kind'),
      content: any(named: 'content'),
      tags: any(named: 'tags'),
      createdAt: _scheduledCreatedAt,
    ),
  ).thenAnswer(
    (invocation) async => Event(
      _self,
      invocation.namedArguments[#kind] as int,
      invocation.namedArguments[#tags] as List<List<String>>,
      invocation.namedArguments[#content] as String,
      createdAt: signedCreatedAt,
    ),
  );
}

/// A video that carries a sound which is signed for its time, and not sent.
Matcher _holdsSound({required bool savesToMySounds}) =>
    isA<VideoAudioResolved>()
        .having(
          (r) => r.heldSound?.event.createdAt,
          'the time the sound is signed for',
          _scheduledCreatedAt,
        )
        .having(
          (r) => r.heldSound?.savesToMySounds,
          'savesToMySounds',
          savesToMySounds,
        )
        .having(
          (r) => r.heldSound?.handOff,
          'handOff',
          HeldEventHandOff.none,
        )
        .having(
          (r) =>
              r.tags.singleWhere((tag) => tag[0] == 'e')[1] ==
              r.heldSound?.event.id,
          'the video names the held sound',
          isTrue,
        );

void main() {
  setUpAll(() {
    registerFallbackValue(const AudibleSound(path: '', mimeType: ''));
  });

  group('interactions', () {
    test(
      'closing the request session during extraction stops the upload',
      () async {
        final auth = _MockAuthService();
        final extraction = _MockExtraction();
        final blossom = _MockBlossomUploadService();
        var active = true;
        when(() => auth.currentPublicKeyHex).thenReturn(_self);
        when(() => extraction.extractAudio(videoPath: '/source.mp4'))
            .thenAnswer((_) async {
              active = false;
              return AudioExtractionResult(
                audioFilePath: '/sound.wav',
                duration: 1,
                fileSize: 4,
                sha256Hash: 'a' * 64,
                mimeType: 'audio/wav',
              );
            });
        final nostr = _MockNostrClient();
        when(() => nostr.connectedRelays).thenReturn(const []);
        when(() => nostr.configuredRelays).thenReturn(const []);
        when(() => extraction.cleanupAudioFile('/sound.wav'))
            .thenAnswer((_) async {});
        final publisher = VideoAudioPublisher(
          nostrClient: nostr,
          relayPublisher: _MockRelayPublisher(),
          authService: auth,
          blossomUploadService: blossom,
          audioExtractionService: extraction,
          soundSilenceTrimmer: _passthroughTrimmer(),
        );
        final result = await publisher.publishOriginalSound(
          videoPath: '/source.mp4',
          videoDTag: 'clip',
          videoTitle: 'Clip',
          ownerPubkey: _self,
          isOperationCurrent: () => active,
        );
        expect(result, isNull);
        verifyZeroInteractions(blossom);
      },
    );
  });

  late _MockNostrClient nostrClient;
  late _MockAuthService authService;
  late _MockRelayPublisher relayPublisher;

  final upload = PendingUpload.create(
    localVideoPath: '',
    nostrPubkey: _self,
    title: 'Plants',
  );

  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(File('unused'));
  });

  setUp(() {
    nostrClient = _MockNostrClient();
    authService = _MockAuthService();
    relayPublisher = _MockRelayPublisher();
    when(() => nostrClient.connectedRelays).thenReturn(const []);
    when(() => authService.currentPublicKeyHex).thenReturn(_self);
  });

  VideoAudioPublisher publisher({AudioReuseConsentChecker? consentChecker}) =>
      VideoAudioPublisher(
        nostrClient: nostrClient,
        relayPublisher: relayPublisher,
        authService: authService,
        audioReuseConsentChecker: consentChecker,
      );

  group(VideoAudioPublisher, () {
    group('canReuseSelectedAudio', () {
      test(
        'allows a creator to reuse their own sound without asking',
        () async {
          var asked = false;
          final result =
              await publisher(
                consentChecker: (_) async => asked = true,
              ).canReuseSelectedAudio(
                _publishedSound(pubkey: _self, allowsReuse: false),
              );

          expect(result, isTrue);
          expect(asked, isFalse);
        },
      );

      test('fails closed when nobody can answer for another creator', () async {
        final result = await publisher().canReuseSelectedAudio(
          _publishedSound(pubkey: _other, allowsReuse: false),
        );

        expect(result, isFalse);
      });

      test('fails closed when the consent lookup throws', () async {
        final result =
            await publisher(
              consentChecker: (_) async => throw StateError('relay down'),
            ).canReuseSelectedAudio(
              _publishedSound(pubkey: _other, allowsReuse: false),
            );

        expect(result, isFalse);
      });
    });

    group('resolveForPublish', () {
      test(
        'records the creator preference when no sound was selected',
        () async {
          final resolution = await publisher().resolveForPublish(
            upload: upload,
            videoDTag: 'vine-1',
            allowAudioReuse: false,
          );

          expect(
            resolution,
            isA<VideoAudioResolved>()
                .having((r) => r.tags, 'tags', [
                  ['allow_audio_reuse', 'false'],
                ])
                .having((r) => r.reuseDegraded, 'reuseDegraded', isFalse),
          );
        },
      );

      test('references a reusable sound by its event id', () async {
        final resolution =
            await publisher(
              consentChecker: (_) async => true,
            ).resolveForPublish(
              upload: upload,
              videoDTag: 'vine-1',
              allowAudioReuse: false,
              selectedAudio: _publishedSound(pubkey: _other),
              selectedAudioEventId: _soundEventId,
              selectedAudioRelay: 'wss://relay.example',
            );

        expect(
          resolution,
          isA<VideoAudioResolved>().having((r) => r.tags, 'tags', [
            ['allow_audio_reuse', 'false'],
            ['e', _soundEventId, 'wss://relay.example', 'audio'],
          ]),
        );
      });

      test('recovers the event id behind a reused original-sound id', () async {
        final resolution =
            await publisher(
              consentChecker: (_) async => true,
            ).resolveForPublish(
              upload: upload,
              videoDTag: 'vine-1',
              allowAudioReuse: false,
              selectedAudio: AudioEvent(
                id: 'video_$_soundEventId-1700000000',
                pubkey: _other,
                createdAt: 0,
                url: 'https://cdn.example/sound.mp3',
              ),
              selectedAudioEventId: 'video_$_soundEventId-1700000000',
            );

        expect(
          resolution,
          isA<VideoAudioResolved>().having((r) => r.tags, 'tags', [
            ['allow_audio_reuse', 'false'],
            ['e', _soundEventId, 'wss://relay.divine.video', 'audio'],
          ]),
        );
      });

      test('references the event Divine published for a shipped sound '
          "instead of passing the audio off as the poster's", () async {
        final shipped = AudioEvent.fromBundledSound(
          VineSound(
            id: 'wednesday',
            title: 'Wednesday My Dudes',
            assetPath: 'assets/sounds/wednesday.mp3',
            duration: const Duration(seconds: 6),
          ),
        ).copyWith(linkedEventId: _soundEventId);

        final resolution = await publisher().resolveForPublish(
          upload: PendingUpload.create(
            localVideoPath: '/tmp/clip.mp4',
            nostrPubkey: _self,
            title: 'Plants',
          ),
          videoDTag: 'vine-1',
          allowAudioReuse: true,
          selectedAudio: shipped,
          selectedAudioEventId: shipped.id,
        );

        expect(
          resolution,
          isA<VideoAudioResolved>().having(
            (r) => r.tags,
            'tags',
            contains(
              equals(['e', _soundEventId, 'wss://relay.divine.video', 'audio']),
            ),
          ),
        );
        verifyZeroInteractions(relayPublisher);
      });

      test('throws when the sound explicitly forbids reuse', () async {
        await expectLater(
          publisher().resolveForPublish(
            upload: upload,
            videoDTag: 'vine-1',
            allowAudioReuse: false,
            selectedAudio: _publishedSound(
              pubkey: _other,
              allowsReuse: false,
              hasExplicitReuseConsent: true,
            ),
          ),
          throwsA(
            isA<AudioReuseNotPermittedException>().having(
              (e) => e.audioEventId,
              'audioEventId',
              _soundEventId,
            ),
          ),
        );
      });

      test('blocks the publish when consent cannot be verified', () async {
        final resolution = await publisher().resolveForPublish(
          upload: upload,
          videoDTag: 'vine-1',
          allowAudioReuse: false,
          selectedAudio: _publishedSound(pubkey: _other, allowsReuse: false),
        );

        expect(resolution, isA<VideoAudioBlocked>());
      });

      test(
        'degrades a reuse request that has no account to sign with',
        () async {
          when(() => authService.currentPublicKeyHex).thenReturn(null);

          final resolution = await publisher().resolveForPublish(
            upload: upload.copyWith(localVideoPath: '/tmp/video.mp4'),
            videoDTag: 'vine-1',
            allowAudioReuse: true,
          );

          expect(
            resolution,
            isA<VideoAudioResolved>()
                .having((r) => r.tags, 'tags', [
                  ['allow_audio_reuse', 'true'],
                ])
                .having((r) => r.reuseDegraded, 'reuseDegraded', isTrue),
          );
        },
      );

      test(
        'logs why it blocks a provider sound with no account to sign with',
        () async {
          await LogCaptureService().clearAllLogs();
          when(() => authService.currentPublicKeyHex).thenReturn(null);

          final resolution = await publisher().resolveForPublish(
            upload: upload,
            videoDTag: 'vine-1',
            allowAudioReuse: false,
            selectedAudio: _providerSound(),
          );

          expect(resolution, isA<VideoAudioBlocked>());
          expect(
            LogCaptureService()
                .getRecentLogs(minLevel: LogLevel.error)
                .where(
                  (entry) => entry.name == 'VideoAudioPublisher',
                ),
            isNotEmpty,
            reason: 'VideoAudioBlocked promises its reason was logged',
          );
          verifyNever(() => relayPublisher.publishViaWebSocket(any()));
        },
      );

      group('a provider sound of a scheduled video', () {
        setUp(() {
          when(() => authService.isAuthenticated).thenReturn(true);
          when(
            () => relayPublisher.trustedRelayUrl,
          ).thenReturn('wss://relay.divine.video');
        });

        Future<VideoAudioResolution> resolve() => publisher().resolveForPublish(
          upload: upload,
          videoDTag: 'vine-1',
          allowAudioReuse: false,
          selectedAudio: _providerSound(),
          scheduledCreatedAt: _scheduledCreatedAt,
        );

        test('is held until the video is out', () async {
          _stubScheduledSigning(authService);

          expect(await resolve(), _holdsSound(savesToMySounds: false));
          verifyNever(() => relayPublisher.publishViaWebSocket(any()));
        });

        test('fails when the signer changed its date', () async {
          _stubScheduledSigning(
            authService,
            signedCreatedAt: _scheduledCreatedAt - 3600,
          );

          await expectLater(
            resolve(),
            throwsA(isA<ScheduledSignatureTimestampException>()),
          );
          verifyNever(() => relayPublisher.publishViaWebSocket(any()));
        });
      });

      test('blocks a reusable imported sound without attribution', () async {
        final resolution = await publisher().resolveForPublish(
          upload: upload,
          videoDTag: 'vine-1',
          allowAudioReuse: true,
          selectedAudio: AudioEvent(
            id: '${AudioEvent.localImportMarker}_take-1',
            pubkey: AudioEvent.localImportMarker,
            createdAt: 0,
            url: '/tmp/take-1.m4a',
          ),
        );

        expect(resolution, isA<VideoAudioBlocked>());
        verifyNever(() => relayPublisher.publishViaWebSocket(any()));
      });

      // These share a fixture where the import would otherwise publish. That
      // leaves the attribution as the only difference between the two gate
      // tests; without it, both outcomes collapse to VideoAudioBlocked for
      // unrelated reasons (no Blossom service, no file) and the gate goes
      // untested. The silent-import test leans on it the same way.
      group('imported-sound attribution gate', () {
        late Directory tempDir;
        late File audioFile;
        late _MockBlossomUploadService blossom;

        AudioEvent importedSound() => AudioEvent(
          id: '${AudioEvent.localImportMarker}_take-1',
          pubkey: AudioEvent.localImportMarker,
          createdAt: 0,
          url: audioFile.path,
        );

        setUp(() {
          tempDir = Directory.systemTemp.createTempSync('audio-attr-test');
          audioFile = File('${tempDir.path}/take-1.m4a')
            ..writeAsBytesSync(const [1, 2, 3]);
          blossom = _MockBlossomUploadService();
          when(
            () => blossom.uploadAudio(
              audioFile: any(named: 'audioFile'),
              mimeType: any(named: 'mimeType'),
            ),
          ).thenAnswer(
            (_) async => const BlossomUploadResult(
              success: true,
              videoId: _soundEventId,
              fallbackUrl: 'https://cdn.example/uploaded.m4a',
            ),
          );
          when(
            () => relayPublisher.publishViaWebSocket(any()),
          ).thenAnswer((_) async => EventPublishOutcome.published);
          when(() => authService.isAuthenticated).thenReturn(true);
          when(
            () => authService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => _signedAudioEvent());
        });

        tearDown(() => tempDir.deleteSync(recursive: true));

        VideoAudioPublisher importPublisher({
          SoundSilenceTrimmer? trimmer,
        }) => VideoAudioPublisher(
          nostrClient: nostrClient,
          relayPublisher: relayPublisher,
          authService: authService,
          blossomUploadService: blossom,
          soundSilenceTrimmer: trimmer ?? _passthroughTrimmer(),
        );

        test('publishes the video without an import that is silent', () async {
          final trimmer = _MockSoundSilenceTrimmer();
          when(
            () => trimmer.trim(
              path: any(named: 'path'),
              mimeType: any(named: 'mimeType'),
            ),
          ).thenAnswer((_) async => const SilentSound());

          final resolution = await importPublisher(trimmer: trimmer)
              .resolveForPublish(
                upload: upload,
                videoDTag: 'vine-1',
                allowAudioReuse: true,
                selectedAudio: importedSound(),
                audioShareAttribution: const AudioShareAttribution(
                  title: 'Take 1',
                  creatorName: 'Someone',
                  publicTags: [],
                  confirmedOwnWork: true,
                ),
              );

          expect(
            resolution,
            isA<VideoAudioResolved>()
                .having((r) => r.tags, 'tags', [
                  ['allow_audio_reuse', 'true'],
                ])
                .having((r) => r.reuseDegraded, 'reuseDegraded', isFalse),
          );
          verifyNever(
            () => blossom.uploadAudio(
              audioFile: any(named: 'audioFile'),
              mimeType: any(named: 'mimeType'),
            ),
          );
        });

        test('holds the import of a scheduled video', () async {
          _stubScheduledSigning(authService);

          final resolution = await importPublisher().resolveForPublish(
            upload: upload,
            videoDTag: 'vine-1',
            allowAudioReuse: true,
            selectedAudio: importedSound(),
            audioShareAttribution: const AudioShareAttribution(
              title: 'Take 1',
              creatorName: 'Someone',
              publicTags: [],
              confirmedOwnWork: true,
            ),
            scheduledCreatedAt: _scheduledCreatedAt,
          );

          expect(resolution, _holdsSound(savesToMySounds: true));
          verifyNever(() => relayPublisher.publishViaWebSocket(any()));
        });

        test('publishes the import when the attribution is complete', () async {
          final resolution = await importPublisher().resolveForPublish(
            upload: upload,
            videoDTag: 'vine-1',
            allowAudioReuse: true,
            selectedAudio: importedSound(),
            audioShareAttribution: const AudioShareAttribution(
              title: 'Take 1',
              creatorName: 'Someone',
              publicTags: [],
              confirmedOwnWork: true,
            ),
          );

          expect(resolution, isA<VideoAudioResolved>());
        });

        test(
          'surfaces an account restriction instead of blocking the import',
          () async {
            when(() => relayPublisher.publishViaWebSocket(any())).thenThrow(
              const AccountRestrictedPublishException(
                reason: 'blocked: pubkey is suspended',
                source: AccountRestrictionSource.webSocket,
              ),
            );

            await expectLater(
              importPublisher().resolveForPublish(
                upload: upload,
                videoDTag: 'vine-1',
                allowAudioReuse: true,
                selectedAudio: importedSound(),
                audioShareAttribution: const AudioShareAttribution(
                  title: 'Take 1',
                  creatorName: 'Someone',
                  publicTags: [],
                  confirmedOwnWork: true,
                ),
              ),
              throwsA(isA<AccountRestrictedPublishException>()),
            );
          },
        );

        test('blocks the import when the attribution is incomplete', () async {
          final resolution = await importPublisher().resolveForPublish(
            upload: upload,
            videoDTag: 'vine-1',
            allowAudioReuse: true,
            selectedAudio: importedSound(),
            audioShareAttribution: const AudioShareAttribution(
              title: '   ',
              creatorName: 'Someone',
              publicTags: [],
              confirmedOwnWork: true,
            ),
          );

          expect(resolution, isA<VideoAudioBlocked>());
          verifyNever(
            () => blossom.uploadAudio(
              audioFile: any(named: 'audioFile'),
              mimeType: any(named: 'mimeType'),
            ),
          );
        });
      });

      // The video's own rendered audio, published as the creator's original
      // sound when the creator opts into reuse.
      group('rendered audio', () {
        const wavPath = '/tmp/rendered-sound.wav';
        const videoPath = '/tmp/video.mp4';
        late Directory tempDir;
        late _MockExtraction extraction;
        late _MockBlossomUploadService blossom;
        late _MockSoundSilenceTrimmer trimmer;

        setUp(() {
          tempDir = Directory.systemTemp.createTempSync('rendered-audio-test');
          extraction = _MockExtraction();
          blossom = _MockBlossomUploadService();
          trimmer = _passthroughTrimmer();
          when(() => extraction.extractAudio(videoPath: videoPath)).thenAnswer(
            (_) async => AudioExtractionResult(
              audioFilePath: wavPath,
              duration: 6,
              fileSize: 4000,
              sha256Hash: 'e' * 64,
              mimeType: 'audio/wav',
            ),
          );
          when(
            () => extraction.cleanupAudioFile(any()),
          ).thenAnswer((_) async {});
          when(
            () => blossom.uploadAudio(
              audioFile: any(named: 'audioFile'),
              mimeType: any(named: 'mimeType'),
            ),
          ).thenAnswer(
            (_) async => const BlossomUploadResult(
              success: true,
              videoId: _soundEventId,
              fallbackUrl: 'https://cdn.example/sound.wav',
            ),
          );
          when(() => authService.isAuthenticated).thenReturn(true);
          when(
            () => authService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => _signedAudioEvent());
          when(
            () => relayPublisher.publishViaWebSocket(any()),
          ).thenAnswer((_) async => EventPublishOutcome.published);
        });

        tearDown(() => tempDir.deleteSync(recursive: true));

        VideoAudioPublisher renderedPublisher() => VideoAudioPublisher(
          nostrClient: nostrClient,
          relayPublisher: relayPublisher,
          authService: authService,
          blossomUploadService: blossom,
          audioExtractionService: extraction,
          soundSilenceTrimmer: trimmer,
        );

        void stubTrim(String path, SoundTrimResult result) => when(
          () => trimmer.trim(
            path: path,
            mimeType: any(named: 'mimeType'),
          ),
        ).thenAnswer((_) async => result);

        List<List<String>> signedTags() =>
            verify(
                  () => authService.createAndSignEvent(
                    kind: 1063,
                    content: any(named: 'content'),
                    tags: captureAny(named: 'tags'),
                  ),
                ).captured.single
                as List<List<String>>;

        test('holds the original sound of a scheduled video', () async {
          _stubScheduledSigning(authService);

          final resolution = await renderedPublisher().resolveForPublish(
            upload: upload.copyWith(localVideoPath: videoPath),
            videoDTag: 'vine-1',
            allowAudioReuse: true,
            scheduledCreatedAt: _scheduledCreatedAt,
          );

          expect(resolution, _holdsSound(savesToMySounds: true));
          verifyNever(() => relayPublisher.publishViaWebSocket(any()));
        });

        test('references the original sound it publishes', () async {
          final resolution = await renderedPublisher().resolveForPublish(
            upload: upload.copyWith(localVideoPath: videoPath),
            videoDTag: 'vine-1',
            allowAudioReuse: true,
          );

          expect(
            resolution,
            isA<VideoAudioResolved>()
                .having((r) => r.tags, 'tags', [
                  ['allow_audio_reuse', 'true'],
                  ['e', _soundEventId, AppConstants.defaultRelayUrl, 'audio'],
                ])
                .having((r) => r.reuseDegraded, 'reuseDegraded', isFalse),
          );
          verify(
            () => trimmer.trim(path: wavPath, mimeType: 'audio/wav'),
          ).called(1);
        });

        test(
          'publishes the video without a sound when its audio is silent',
          () async {
            stubTrim(wavPath, const SilentSound());

            final resolution = await renderedPublisher().resolveForPublish(
              upload: upload.copyWith(localVideoPath: videoPath),
              videoDTag: 'vine-1',
              allowAudioReuse: true,
            );

            expect(
              resolution,
              isA<VideoAudioResolved>()
                  .having((r) => r.tags, 'tags', [
                    ['allow_audio_reuse', 'true'],
                  ])
                  .having((r) => r.reuseDegraded, 'reuseDegraded', isFalse),
            );
            verifyNever(
              () => blossom.uploadAudio(
                audioFile: any(named: 'audioFile'),
                mimeType: any(named: 'mimeType'),
              ),
            );
            verifyNever(() => relayPublisher.publishViaWebSocket(any()));
            verify(() => extraction.cleanupAudioFile(wavPath)).called(1);
          },
        );

        test(
          'publishes the cut copy with its own hash, size and length',
          () async {
            final copy = File('${tempDir.path}/trimmed.wav')
              ..writeAsBytesSync(const [1, 2, 3]);
            final cut = AudibleSound(
              path: copy.path,
              mimeType: 'audio/wav',
              trimmedDuration: const Duration(milliseconds: 2400),
            );
            stubTrim(wavPath, cut);

            await renderedPublisher().resolveForPublish(
              upload: upload.copyWith(localVideoPath: videoPath),
              videoDTag: 'vine-1',
              allowAudioReuse: true,
            );

            final uploaded =
                verify(
                      () => blossom.uploadAudio(
                        audioFile: captureAny(named: 'audioFile'),
                        mimeType: 'audio/wav',
                      ),
                    ).captured.single
                    as File;
            expect(uploaded.path, copy.path);
            final tags = signedTags();
            expect(
              tags,
              anyElement(
                equals([
                  'x',
                  sha256.convert(const [1, 2, 3]).toString(),
                ]),
              ),
            );
            expect(tags, anyElement(equals(['size', '3'])));
            expect(tags, anyElement(equals(['duration', '2.4'])));
            verify(() => trimmer.deleteTrimmedCopy(cut)).called(1);
            verify(() => extraction.cleanupAudioFile(wavPath)).called(1);
          },
        );

        test('deletes the cut copy when its upload fails', () async {
          final cut = AudibleSound(
            path: '${tempDir.path}/trimmed.wav',
            mimeType: 'audio/wav',
            trimmedDuration: const Duration(milliseconds: 2400),
          );
          File(cut.path).writeAsBytesSync(const [1, 2, 3]);
          stubTrim(wavPath, cut);
          when(
            () => blossom.uploadAudio(
              audioFile: any(named: 'audioFile'),
              mimeType: any(named: 'mimeType'),
            ),
          ).thenAnswer((_) async => const BlossomUploadResult(success: false));

          final resolution = await renderedPublisher().resolveForPublish(
            upload: upload.copyWith(localVideoPath: videoPath),
            videoDTag: 'vine-1',
            allowAudioReuse: true,
          );

          expect(
            resolution,
            isA<VideoAudioResolved>().having(
              (r) => r.reuseDegraded,
              'reuseDegraded',
              isTrue,
            ),
          );
          verify(() => trimmer.deleteTrimmedCopy(cut)).called(1);
          verify(() => extraction.cleanupAudioFile(wavPath)).called(1);
        });

        test(
          "shares the rendered audio as the creator's own when the imported "
          'sound is silent',
          () async {
            final take = File('${tempDir.path}/take-1.m4a')
              ..writeAsBytesSync(const [1]);
            stubTrim(take.path, const SilentSound());
            const importCredit = AudioShareAttribution(
              title: 'Take 1',
              creatorName: 'Artist Y',
              creatorUrl: 'https://artist.example',
              sourceUrl: 'https://source.example/take-1',
              licenseName: 'CC BY 4.0',
              licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
              publicTags: ['synthwave'],
              confirmedOwnWork: false,
            );

            final resolution = await renderedPublisher().resolveForPublish(
              upload: upload.copyWith(localVideoPath: videoPath),
              videoDTag: 'vine-1',
              allowAudioReuse: true,
              selectedAudio: AudioEvent(
                id: '${AudioEvent.localImportMarker}_take-1',
                pubkey: AudioEvent.localImportMarker,
                createdAt: 0,
                url: take.path,
              ),
              audioShareAttribution: importCredit,
            );

            expect(
              resolution,
              isA<VideoAudioResolved>()
                  .having((r) => r.tags, 'tags', [
                    ['allow_audio_reuse', 'true'],
                    ['e', _soundEventId, AppConstants.defaultRelayUrl, 'audio'],
                  ])
                  .having((r) => r.reuseDegraded, 'reuseDegraded', isFalse),
            );
            final uploaded =
                verify(
                      () => blossom.uploadAudio(
                        audioFile: captureAny(named: 'audioFile'),
                        mimeType: any(named: 'mimeType'),
                      ),
                    ).captured.single
                    as File;
            expect(uploaded.path, wavPath);
            final [content as String, tags as List<List<String>>] = verify(
              () => authService.createAndSignEvent(
                kind: 1063,
                content: captureAny(named: 'content'),
                tags: captureAny(named: 'tags'),
              ),
            ).captured;
            expect(tags, contains(equals(['title', 'Plants'])));
            expect(tags, contains(equals(['p', _self])));
            final published = [content, ...tags.expand((tag) => tag)];
            for (final credit in [
              importCredit.title,
              importCredit.creatorName,
              importCredit.creatorUrl!,
              importCredit.sourceUrl!,
              importCredit.licenseName!,
              importCredit.licenseUrl!,
              ...importCredit.publicTags,
            ]) {
              expect(published, everyElement(isNot(contains(credit))));
            }
          },
        );

        test('publishes no original sound for a silent video', () async {
          stubTrim(wavPath, const SilentSound());

          final id = await renderedPublisher().publishOriginalSound(
            videoPath: videoPath,
            videoDTag: 'vine-1',
            videoTitle: 'Plants',
            ownerPubkey: _self,
          );

          expect(id, isNull);
          verifyZeroInteractions(blossom);
        });
      });
    });
  });
}
