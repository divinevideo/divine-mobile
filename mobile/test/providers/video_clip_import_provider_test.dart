// ABOUTME: Tests the wiring that finds the published post an imported clip is,
// ABOUTME: and whether it is a verified archived Vine, from those events' REST rows.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/viewer_auth_result.dart';
import 'package:openvine/providers/video_clip_import_provider.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/media_auth_interceptor.dart';
import 'package:openvine/services/published_clip_source_resolver.dart';
import 'package:openvine/services/video_clip_import_service.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockProfileReader extends Mock implements ProfileReader {}

class _MockClipLibraryService extends Mock implements ClipLibraryService {}

class _MockClipProvenanceVerifier extends Mock
    implements ClipProvenanceVerifier {}

class _MockMediaCacheManager extends Mock implements MediaCacheManager {}

class _MockMediaAuthInterceptor extends Mock implements MediaAuthInterceptor {}

const _fileHash =
    '791b379f2921ae2e8f474e6ba3429dcbd270da0ce35e6b70207db32ed6bba7d4';

/// A portrait post of the file, signed by the holder of [privateKey].
Event _post(String privateKey, {List<List<String>> extraTags = const []}) =>
    Event(
      getPublicKey(privateKey),
      NIP71VideoKinds.addressableShortVideo,
      [
        ['d', _fileHash],
        [
          'imeta',
          'url https://media.divine.video/$_fileHash',
          'm video/mp4',
          'dim 720x1280',
          'x $_fileHash',
        ],
        ...extraTags,
      ],
      '',
      createdAt: 1794000000,
    )..sign(privateKey);

const _verifiedId =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _notVerifiedId =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _uncheckedId =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const _missingId =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

VideoStats _row(
  String id, {
  required bool verifiedArchive,
  bool provenanceAvailable = true,
}) => VideoStats.fromJson({
  'id': id,
  'pubkey': 'e' * 64,
  'created_at': 1458771798,
  'kind': 34236,
  'd_tag': id,
  'verified_archive': verifiedArchive,
  'archive_provenance_available': provenanceAvailable,
});

void main() {
  group('cachedVideoDownloader', () {
    const url = 'https://media.divine.video/$_fileHash';
    const key = 'event_original';
    const headers = {'Authorization': 'Nostr token'};
    final downloaded = File('/cache/video.mp4');
    late _MockMediaCacheManager cache;
    late _MockMediaAuthInterceptor auth;

    setUp(() {
      cache = _MockMediaCacheManager();
      auth = _MockMediaAuthInterceptor();
      when(() => cache.getCachedFileSync(any())).thenReturn(null);
      when(
        () => cache.cacheFile(any(), key: any(named: 'key')),
      ).thenAnswer((_) async => null);
      when(
        () => cache.cacheFile(
          any(),
          key: any(named: 'key'),
          authHeaders: headers,
        ),
      ).thenAnswer((_) async => downloaded);
    });

    void stubAuth(ViewerAuthResult result) => when(
      () => auth.createAutoAuthHeadersForAdultMedia(
        sha256Hash: _fileHash,
        serverUrl: 'https://media.divine.video',
      ),
    ).thenAnswer((_) async => result);

    Future<File?> download(String url) => cachedVideoDownloader(
      mediaCache: cache,
      authInterceptor: () => auth,
    )(url: url, cacheKey: key);

    test('downloads without authorization when the server allows it', () async {
      when(
        () => cache.cacheFile(url, key: key),
      ).thenAnswer((_) async => downloaded);

      expect(await download(url), same(downloaded));
      verifyZeroInteractions(auth);
    });

    test(
      "tries a refused Divine file again with the viewer's authorization",
      () async {
        stubAuth(const ViewerAuthAuthorized(headers));

        expect(await download(url), same(downloaded));
      },
    );

    test('gives up on a download that stalls', () {
      when(
        () => cache.cacheFile(url, key: key),
      ).thenAnswer((_) => Completer<File?>().future);

      fakeAsync((async) {
        Object? result = 'still waiting';
        unawaited(download(url).then((file) => result = file));

        async.elapse(videoDownloadTimeLimit - const Duration(seconds: 1));
        expect(result, 'still waiting');

        async.elapse(const Duration(seconds: 1));
        expect(result, isNull);
      });
      verifyZeroInteractions(auth);
    });

    test('gives up on a refused file the viewer may not see', () async {
      stubAuth(const ViewerAuthUnavailable());

      expect(await download(url), isNull);
    });

    test('never sends an authorization to another server', () async {
      expect(
        await download('https://media.divine.video.example/$_fileHash'),
        isNull,
      );
      verifyZeroInteractions(auth);
    });

    test('never sends an authorization over an unencrypted link', () async {
      expect(await download('http://media.divine.video/$_fileHash'), isNull);
      verifyZeroInteractions(auth);
    });
  });

  group('publishedVideoLookup', () {
    const address = '34236:owner:$_fileHash';
    late _MockVideosRepository repository;

    setUp(() => repository = _MockVideosRepository());

    void stubRevision(LatestVideoRevision revision) => when(
      () => repository.fetchLatestVideoRevision(address),
    ).thenAnswer((_) async => revision);

    test('gives the newest revision with its tags', () async {
      final post = _post(
        generatePrivateKey(),
        extraTags: const [
          ['allow_video_reuse', 'false'],
        ],
      );
      stubRevision(LatestVideoRevisionFound(post));

      final video = await publishedVideoLookup(repository)(address);

      expect(video?.id, equals(post.id));
      expect(video?.videoReuseConsent, equals(ReuseConsent.declined));
    });

    test('is null when there is no video at the address', () async {
      stubRevision(const LatestVideoRevisionAbsent());

      expect(await publishedVideoLookup(repository)(address), isNull);
    });

    test('throws when nobody could tell', () async {
      stubRevision(const LatestVideoRevisionUnknown());

      await expectLater(
        publishedVideoLookup(repository)(address),
        throwsA(isA<PublishedClipSourceLookupException>()),
      );
    });
  });

  group("a declined post the viewer's feed settings hide", () {
    late VideoClipImportService service;

    setUp(() async {
      final privateKey = generatePrivateKey();
      final creator = getPublicKey(privateKey);
      final post = _post(
        privateKey,
        extraTags: const [
          ['allow_video_reuse', 'false'],
        ],
      );

      SharedPreferences.setMockInitialValues({
        FeedAspectRatioPreferenceService.prefsKey:
            FeedAspectRatioPreference.squareOnly.name,
      });
      final shape = FeedAspectRatioPreferenceService(
        await SharedPreferences.getInstance(),
      );
      addTearDown(shape.dispose);
      expect(shape.shouldHideVideo(VideoEvent.fromNostrEvent(post)), isTrue);

      final funnelcake = _MockFunnelcakeApiClient();
      when(() => funnelcake.isAvailable).thenReturn(true);
      when(
        () => funnelcake.getVideoEvent(_fileHash),
      ).thenAnswer((_) async => post);
      final videosRepository = VideosRepository(
        nostrClient: _MockNostrClient(),
        funnelcakeApiClient: funnelcake,
        visibilityPolicy: VideoVisibilityPolicy(
          isAuthorBlocked: (_) => true,
          resolveLabels: (_) => (hide: true, warnLabels: const []),
          isShapeHidden: shape.shouldHideVideo,
        ),
      );

      // A creator with no kind 0 has blocked nothing on their account.
      final profiles = _MockProfileReader();
      when(
        () => profiles.readRawProfileFromRelays(
          pubkey: creator,
          onlyRelayUrl: any(named: 'onlyRelayUrl'),
        ),
      ).thenAnswer((_) async => (profile: null, conclusive: true));

      final library = _MockClipLibraryService();
      when(library.getAllClips).thenAnswer((_) async => []);
      when(() => library.getClipById(any())).thenAnswer((_) async => null);

      service = VideoClipImportService(
        clipLibraryService: library,
        getDocumentsPath: () async => '/documents',
        downloadVideo: ({required url, required cacheKey}) async => null,
        extractThumbnail: ({
          required videoPath,
          required targetTimestamp,
        }) async => null,
        extractLastFrame: ({
          required videoPath,
          required videoDuration,
        }) async => null,
        provenanceVerifier: _MockClipProvenanceVerifier(),
        readVideoMetadata: (_) => throw StateError('nothing may be copied'),
        hashFile: (_) async => _fileHash,
        publishedSourceResolver: PublishedClipSourceResolver(
          mediaServer: Uri.parse('https://media.divine.video'),
          videoAtAddress: publishedVideoLookup(videosRepository),
          videosByFileHash: videosRepository.getVideosByFileHash,
          archiveVerdicts: archiveVerdictsLookup(videosRepository),
          httpClientFactory: () => MockClient(
            (_) async => http.Response(jsonEncode({'owner': creator}), 200),
          ),
        ),
        remixConsentRepository: RemixConsentRepository(
          profileRepository: profiles,
          readVideoReusePolicy: videosRepository.refreshAudioReusePolicy,
          defaultRelayUrl: 'wss://relay.divine.test',
          connectedRelayUrls: () => const [],
        ),
      );
    });

    final refused = isA<VideoClipImportFailure>().having(
      (result) => result.reason,
      'reason',
      VideoClipImportFailureReason.remixBlocked,
    );

    test('is refused when imported from the gallery', () async {
      final result = await service.importGalleryClip(
        source: File('/picked.mp4'),
        c2paManifestId: 'urn:c2pa:manifest',
      );

      expect(result, refused);
    });

    test('is refused when someone else forwards it', () async {
      final result = await service.importReceivedClip(
        source: File('/received.mp4'),
        messageId: 'a' * 64,
        senderPubkey: getPublicKey(generatePrivateKey()),
        c2paManifestId: 'urn:c2pa:manifest',
      );

      expect(result, refused);
    });
  });

  group('archiveVerdictsLookup', () {
    late _MockVideosRepository repository;

    setUp(() => repository = _MockVideosRepository());

    test('gives each row its verdict in one lookup', () async {
      when(() => repository.getVideoStatsByIds(any())).thenAnswer(
        (_) async => {
          _verifiedId: _row(_verifiedId, verifiedArchive: true),
          _notVerifiedId: _row(_notVerifiedId, verifiedArchive: false),
          _uncheckedId: _row(
            _uncheckedId,
            verifiedArchive: false,
            provenanceAvailable: false,
          ),
        },
      );

      final verdicts = await archiveVerdictsLookup(repository)(const [
        _verifiedId,
        _notVerifiedId,
        _uncheckedId,
        _missingId,
      ]);

      expect(verdicts, {
        _verifiedId: ArchiveVerdict.verified,
        _notVerifiedId: ArchiveVerdict.notVerified,
        _uncheckedId: ArchiveVerdict.unchecked,
      });
      verify(
        () => repository.getVideoStatsByIds(const [
          _verifiedId,
          _notVerifiedId,
          _uncheckedId,
          _missingId,
        ]),
      ).called(1);
    });

    test('has no verdicts when the API is not configured', () async {
      when(
        () => repository.getVideoStatsByIds(any()),
      ).thenAnswer((_) async => null);

      expect(
        await archiveVerdictsLookup(repository)(const [_verifiedId]),
        isEmpty,
      );
    });

    test('lets a failed request through to the caller', () async {
      final failure = Exception('the API did not answer');
      when(() => repository.getVideoStatsByIds(any())).thenThrow(failure);

      await expectLater(
        archiveVerdictsLookup(repository)(const [_verifiedId]),
        throwsA(same(failure)),
      );
    });
  });
}
