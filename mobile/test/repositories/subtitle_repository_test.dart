// ABOUTME: Tests for SubtitleRepository: the orchestration layer that
// ABOUTME: uploads VTT to Blossom, publishes a 39307, and republishes the
// ABOUTME: video with both refs.

import 'dart:convert';
import 'dart:typed_data';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show generatePrivateKey, getPublicKey;
import 'package:openvine/repositories/subtitle_repository.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/subtitle_fetcher.dart';
import 'package:openvine/services/subtitle_service.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:videos_repository/videos_repository.dart'
    show
        LatestVideoRevisionAbsent,
        LatestVideoRevisionFound,
        LatestVideoRevisionUnknown,
        VideosRepository;

import '../helpers/test_pubkeys.dart';

class _MockBlossom extends Mock implements BlossomUploadService {}

class _MockPublisher extends Mock implements VideoEventPublisher {}

class _MockAuth extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockHttpClient extends Mock implements http.Client {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockPersonalEventCache extends Mock
    implements PersonalEventCacheService {}

final _video = VideoEvent(
  id: 'vid1',
  pubkey: 'pk1',
  createdAt: 1,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(0),
  vineId: 'my-vine-id',
  addressableDTag: 'my-vine-id',
);

final VideoEvent _updatedVideo = _video.copyWith(
  id: 'vid2',
  textTrackRef: 'https://media.divine.video/hash',
  textTrackRefs: const [
    'https://media.divine.video/hash',
    '39307:pk1:subtitles:my-vine-id',
  ],
);

const _cues = [SubtitleCue(start: 0, end: 1000, text: 'hi')];

void main() {
  setUpAll(() {
    registerFallbackValue(_video);
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(Uri.parse('https://media.divine.video/fallback.vtt'));
    registerFallbackValue(<String>[]);
  });

  group(SubtitleRepository, () {
    late _MockBlossom blossom;
    late _MockPublisher publisher;
    late _MockAuth auth;
    late _MockNostrClient nostrClient;
    late _MockHttpClient httpClient;
    late _MockVideosRepository videos;
    late _MockPersonalEventCache personalEventCache;
    late SubtitleRepository repo;

    setUp(() {
      blossom = _MockBlossom();
      publisher = _MockPublisher();
      auth = _MockAuth();
      nostrClient = _MockNostrClient();
      httpClient = _MockHttpClient();
      videos = _MockVideosRepository();
      personalEventCache = _MockPersonalEventCache();
      repo = SubtitleRepository(
        blossomUploadService: blossom,
        videoEventPublisher: publisher,
        videosRepository: videos,
        personalEventCache: personalEventCache,
        authService: auth,
        nostrClient: nostrClient,
        httpClient: httpClient,
        pollDelay: (_) async {},
      );
      when(() => auth.currentPublicKeyHex).thenReturn('pk1');
      when(
        () => videos.fetchLatestVideoRevision(
          any(),
          notOlderThan: any(named: 'notOlderThan'),
        ),
      ).thenAnswer(
        (_) async => LatestVideoRevisionFound(
          // Event needs a hex key; the read matches the address, not this.
          Event('a' * 64, 34236, [
            ['d', 'my-vine-id'],
          ], ''),
        ),
      );
    });

    test('loadCues falls back to legacy singular textTrackRef', () async {
      when(() => httpClient.get(any())).thenAnswer(
        (_) async => http.Response(
          'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\ncorrected\n',
          200,
        ),
      );

      final result = await repo.loadCues(
        VideoEvent(
          id: 'vid1',
          pubkey: 'pk1',
          createdAt: 1,
          content: '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(0),
          textTrackRef: 'https://media.divine.video/fallback.vtt',
        ),
      );

      expect(result.status, SubtitleFetchStatus.available);
      expect(result.cues, hasLength(1));
      expect(result.cues.single.text, equals('corrected'));
    });

    test(
      'loadCues prefers refs over stale embedded textTrackContent',
      () async {
        when(() => httpClient.get(any())).thenAnswer(
          (_) async => http.Response(
            'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nedited\n',
            200,
          ),
        );

        final result = await repo.loadCues(
          VideoEvent(
            id: 'vid1',
            pubkey: 'pk1',
            createdAt: 1,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(0),
            textTrackRef: 'https://media.divine.video/edited.vtt',
            textTrackContent:
                'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nstale\n',
          ),
        );

        expect(result.cues, hasLength(1));
        expect(result.cues.single.text, equals('edited'));
      },
    );

    test(
      'loadCues reports empty when Blossom serves a cue-less track',
      () async {
        // media.divine.video answers 200 with a header-only VTT once
        // transcription has finished on a video with no speech. That is a
        // finished track, not one that is still being generated.
        when(
          () => httpClient.get(any()),
        ).thenAnswer((_) async => http.Response('WEBVTT\n\n', 200));

        final result = await repo.loadCues(
          VideoEvent(
            id: 'vid1',
            pubkey: 'pk1',
            createdAt: 1,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(0),
            sha256: 'abc123',
          ),
        );

        expect(result.status, SubtitleFetchStatus.empty);
        expect(result.cues, isEmpty);
      },
    );

    group('loadCues protecting edited captions (#9003)', () {
      const videoHash =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      const editedVttUrl =
          'https://media.divine.video/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const relayRef = '39307:$syntheticTestPubkey:subtitles:my-vine-id';
      const autoTranscriptVtt =
          'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nautomatic transcript\n';
      const editedVtt =
          'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\ncreator edit\n';

      test(
        'returns unavailable and never fetches automatic transcript when '
        'explicit text-track refs fail',
        () async {
          when(() => httpClient.get(Uri.parse(editedVttUrl))).thenAnswer(
            (_) async => http.Response('', 503),
          );
          when(
            () => httpClient.get(
              Uri.parse('https://media.divine.video/$videoHash/vtt'),
            ),
          ).thenAnswer((_) async => http.Response(autoTranscriptVtt, 200));
          when(
            () => nostrClient.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
              extraRelays: any(named: 'extraRelays'),
            ),
          ).thenAnswer((_) async => const CurrentVersionAbsent());

          final result = await repo.loadCues(
            _video.copyWith(
              sha256: videoHash,
              textTrackRef: editedVttUrl,
              textTrackRefs: const [editedVttUrl, relayRef],
            ),
          );

          expect(result.status, SubtitleFetchStatus.unavailable);
          expect(result.cues, isEmpty);
          verifyNever(
            () => httpClient.get(
              Uri.parse('https://media.divine.video/$videoHash/vtt'),
            ),
          );
        },
      );

      test(
        'loads edited track from 39307 relay when Blossom URL fails and relay '
        'read completes cleanly',
        () async {
          when(() => httpClient.get(Uri.parse(editedVttUrl))).thenAnswer(
            (_) async => http.Response('', 503),
          );
          when(
            () => nostrClient.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
              extraRelays: any(named: 'extraRelays'),
            ),
          ).thenAnswer(
            (_) async => CurrentVersionFound(
              Event(syntheticTestPubkey, 39307, const [], editedVtt),
            ),
          );

          final result = await repo.loadCues(
            _video.copyWith(
              sha256: videoHash,
              textTrackRef: editedVttUrl,
              textTrackRefs: const [editedVttUrl, relayRef],
            ),
          );

          expect(result.status, SubtitleFetchStatus.available);
          expect(result.source, SubtitleFetchSource.ref);
          expect(result.ref, equals(relayRef));
          expect(result.cues.single.text, equals('creator edit'));
        },
      );

      test(
        'loads the singular textTrackRef when textTrackRefs holds only empty '
        'strings',
        () async {
          when(
            () => httpClient.get(Uri.parse(editedVttUrl)),
          ).thenAnswer((_) async => http.Response(editedVtt, 200));
          when(
            () => httpClient.get(
              Uri.parse('https://media.divine.video/$videoHash/vtt'),
            ),
          ).thenAnswer((_) async => http.Response(autoTranscriptVtt, 200));

          final result = await repo.loadCues(
            _video.copyWith(
              sha256: videoHash,
              textTrackRef: editedVttUrl,
              textTrackRefs: const [''],
            ),
          );

          expect(result.cues.single.text, equals('creator edit'));
          verifyNever(
            () => httpClient.get(
              Uri.parse('https://media.divine.video/$videoHash/vtt'),
            ),
          );
        },
      );

      test(
        'loads automatic transcript when video has no explicit text-track refs',
        () async {
          when(
            () => httpClient.get(
              Uri.parse('https://media.divine.video/$videoHash/vtt'),
            ),
          ).thenAnswer((_) async => http.Response(autoTranscriptVtt, 200));

          final result = await repo.loadCues(
            _video.copyWith(sha256: videoHash),
          );

          expect(result.status, SubtitleFetchStatus.available);
          expect(result.source, SubtitleFetchSource.autoTranscript);
          expect(result.cues.single.text, equals('automatic transcript'));
        },
      );
    });

    test('does not publish the fallback if the account changes after the video save', () async {
      when(() => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')))
          .thenAnswer(
            (_) async => const BlossomUploadResult(
              success: true,
              url: 'https://media.divine.video/hash',
              videoId: 'hash',
            ),
          );
      when(
        () => publisher.republishWithSubtitles(
          existingEvent: any(named: 'existingEvent'),
          textTrackRef: any(named: 'textTrackRef'),
          extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
          textTrackLang: any(named: 'textTrackLang'),
          readBeforeUpload: any(named: 'readBeforeUpload'),
        ),
      ).thenAnswer((_) async {
        when(() => auth.currentPublicKeyHex).thenReturn('other-account');
        return _updatedVideo;
      });

      await expectLater(
        repo.publishEditedSubtitles(video: _video, cues: _cues),
        throwsA(isA<SubtitleEditException>()),
      );
      verifyNever(
        () => publisher.publishSubtitleEvent(
          video: any(named: 'video'),
          vttContent: any(named: 'vttContent'),
          blossomUrl: any(named: 'blossomUrl'),
          lang: any(named: 'lang'),
        ),
      );
    });

    test('uploads VTT, republishes the video with both refs, then publishes '
        '39307', () async {
      when(
        () => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')),
      ).thenAnswer(
        (_) async => const BlossomUploadResult(
          success: true,
          url: 'https://media.divine.video/hash',
          videoId: 'hash',
        ),
      );
      when(
        () => publisher.publishSubtitleEvent(
          video: any(named: 'video'),
          vttContent: any(named: 'vttContent'),
          blossomUrl: any(named: 'blossomUrl'),
          lang: any(named: 'lang'),
        ),
      ).thenAnswer((_) async => '39307:pk1:subtitles:my-vine-id');
      when(
        () => publisher.republishWithSubtitles(
          existingEvent: any(named: 'existingEvent'),
          textTrackRef: any(named: 'textTrackRef'),
          extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
          textTrackLang: any(named: 'textTrackLang'),
          readBeforeUpload: any(named: 'readBeforeUpload'),
        ),
      ).thenAnswer((_) async => _updatedVideo);

      final updated = await repo.publishEditedSubtitles(
        video: _video,
        cues: _cues,
        burnedIn: true,
      );

      expect(updated, _updatedVideo);
      final uploaded = verify(
        () => blossom.uploadSubtitleVtt(bytes: captureAny(named: 'bytes')),
      ).captured.single;
      expect(
        SubtitleService.isBurnedIn(utf8.decode(uploaded as Uint8List)),
        isTrue,
      );

      // The video names the subtitle event before it is replaced, so a video
      // republish that fails leaves the captions every revision serves alone.
      verifyInOrder([
        () => publisher.republishWithSubtitles(
          existingEvent: any(named: 'existingEvent'),
          textTrackRef: 'https://media.divine.video/hash',
          extraTextTrackRefs: const ['39307:pk1:subtitles:my-vine-id'],
          readBeforeUpload: any(named: 'readBeforeUpload'),
        ),
        () => publisher.publishSubtitleEvent(
          video: _updatedVideo,
          vttContent: any(named: 'vttContent'),
          blossomUrl: 'https://media.divine.video/hash',
        ),
      ]);
    });

    test('reads the burned-in mark again when the editor could not', () async {
      const trackUrl = 'https://media.divine.video/edited.vtt';
      when(() => httpClient.get(Uri.parse(trackUrl))).thenAnswer(
        (_) async => http.Response(
          SubtitleService.generateVtt(_cues, burnedIn: true),
          200,
        ),
      );
      when(
        () => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')),
      ).thenAnswer((_) async => const BlossomUploadResult(success: false));

      await expectLater(
        repo.publishEditedSubtitles(
          video: _video.copyWith(
            textTrackRef: trackUrl,
            textTrackRefs: const [trackUrl],
          ),
          cues: const [SubtitleCue(start: 0, end: 1000, text: 'written anew')],
          burnedIn: null,
        ),
        throwsA(isA<SubtitleEditException>()),
      );

      final uploaded = verify(
        () => blossom.uploadSubtitleVtt(bytes: captureAny(named: 'bytes')),
      ).captured.single;
      final vtt = utf8.decode(uploaded as Uint8List);
      expect(vtt, contains('written anew'));
      expect(SubtitleService.isBurnedIn(vtt), isTrue);
    });

    test('keeps the region in the selected caption language when the copy '
        'in hand has no raw tags', () async {
      // A copy restored from a cache keeps only the base language.
      when(
        () => videos.fetchLatestVideoRevision(
          any(),
          notOlderThan: any(named: 'notOlderThan'),
        ),
      ).thenAnswer(
        (_) async => LatestVideoRevisionFound(
          Event('a' * 64, 34236, [
            ['d', 'my-vine-id'],
            [
              'text-track',
              'https://media.divine.video/portuguese.vtt',
              '',
              'captions',
              'pt-BR',
            ],
          ], ''),
        ),
      );
      when(
        () => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')),
      ).thenAnswer(
        (_) async => const BlossomUploadResult(
          success: true,
          url: 'https://media.divine.video/hash',
          videoId: 'hash',
        ),
      );
      when(
        () => publisher.publishSubtitleEvent(
          video: any(named: 'video'),
          vttContent: any(named: 'vttContent'),
          blossomUrl: any(named: 'blossomUrl'),
          lang: any(named: 'lang'),
        ),
      ).thenAnswer((_) async => '39307:pk1:subtitles:my-vine-id');
      when(
        () => publisher.republishWithSubtitles(
          existingEvent: any(named: 'existingEvent'),
          textTrackRef: any(named: 'textTrackRef'),
          extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
          textTrackLang: any(named: 'textTrackLang'),
          readBeforeUpload: any(named: 'readBeforeUpload'),
        ),
      ).thenAnswer((_) async => _updatedVideo);

      await repo.publishEditedSubtitles(
        video: _video.copyWith(
          textTrackRef: 'https://media.divine.video/portuguese.vtt',
          textTrackLang: 'pt',
        ),
        cues: _cues,
      );

      verify(
        () => publisher.publishSubtitleEvent(
          video: any(named: 'video'),
          vttContent: any(named: 'vttContent'),
          blossomUrl: any(named: 'blossomUrl'),
          lang: 'pt-BR',
        ),
      ).called(1);
      verify(
        () => publisher.republishWithSubtitles(
          existingEvent: any(named: 'existingEvent'),
          textTrackRef: any(named: 'textTrackRef'),
          extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
          textTrackLang: 'pt-BR',
          readBeforeUpload: any(named: 'readBeforeUpload'),
        ),
      ).called(1);
    });

    group('edited caption language', () {
      const portuguese = 'https://media.divine.video/portuguese.vtt';
      List<String> track(String ref, String type, String language) => [
        'text-track',
        ref,
        '',
        type,
        language,
      ];
      final openedFromCache = _video.copyWith(
        textTrackRef: portuguese,
        textTrackLang: 'pt',
      );

      /// Saves from [video] while the newest revision carries [tracks], and
      /// returns the language the republish was given.
      Future<String?> savedLanguage(
        VideoEvent video,
        List<List<String>> tracks, {
        String? loadedRef,
      }) async {
        when(() => auth.currentPublicKeyHex).thenReturn(video.pubkey);
        when(
          () => videos.fetchLatestVideoRevision(
            any(),
            notOlderThan: any(named: 'notOlderThan'),
          ),
        ).thenAnswer(
          (_) async => LatestVideoRevisionFound(
            Event(
              syntheticTestPubkey,
              34236,
              [
                ['d', 'my-vine-id'],
                ...tracks,
              ],
              '',
              createdAt: 2,
            ),
          ),
        );
        when(
          () => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')),
        ).thenAnswer(
          (_) async => const BlossomUploadResult(
            success: true,
            url: 'https://media.divine.video/hash',
            videoId: 'hash',
          ),
        );
        when(
          () => publisher.republishWithSubtitles(
            existingEvent: any(named: 'existingEvent'),
            textTrackRef: any(named: 'textTrackRef'),
            extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            readBeforeUpload: any(named: 'readBeforeUpload'),
          ),
        ).thenAnswer((_) async => _updatedVideo);
        when(
          () => publisher.publishSubtitleEvent(
            video: any(named: 'video'),
            vttContent: any(named: 'vttContent'),
            blossomUrl: any(named: 'blossomUrl'),
            lang: any(named: 'lang'),
          ),
        ).thenAnswer((_) async => '39307:pk1:subtitles:my-vine-id');

        await repo.publishEditedSubtitles(
          video: video,
          cues: _cues,
          loadedRef: loadedRef,
        );

        return verify(
              () => publisher.republishWithSubtitles(
                existingEvent: any(named: 'existingEvent'),
                textTrackRef: any(named: 'textTrackRef'),
                extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
                textTrackLang: captureAny(named: 'textTrackLang'),
                readBeforeUpload: any(named: 'readBeforeUpload'),
              ),
            ).captured.single
            as String?;
      }

      group('when the editor loaded a fallback track', () {
        const spanish = 'https://media.divine.video/spanish.vtt';
        const english = 'https://media.divine.video/english.vtt';
        final openedInSpanish = _video.copyWith(
          textTrackRef: spanish,
          textTrackLang: 'es',
        );

        test('saves it in its own language', () async {
          expect(
            await savedLanguage(openedInSpanish, [
              track(spanish, 'captions', 'es'),
              track(english, 'captions', 'en'),
            ], loadedRef: english),
            'en',
          );
        });

        test('saves an unnamed one as English, not as the first '
            "track's language", () async {
          expect(
            await savedLanguage(openedInSpanish, [
              track(spanish, 'captions', 'es'),
              track(english, 'captions', ''),
            ], loadedRef: english),
            'en',
          );
        });
      });

      // A save whose subtitle event failed, or an edit on another device,
      // replaced the track the copy in hand names.
      test('takes the only caption track in the base language once the '
          'selected one was replaced', () async {
        expect(
          await savedLanguage(openedFromCache, [
            track(
              'https://media.divine.video/chapters.vtt',
              'chapters',
              'pt-PT',
            ),
            track(
              'https://media.divine.video/replacement.vtt',
              ' Captions ',
              'pt-BR',
            ),
          ]),
          'pt-BR',
        );
      });

      test('ignores a chapter tag sharing the selected caption ref', () async {
        expect(
          await savedLanguage(openedFromCache, [
            track(portuguese, 'chapters', 'pt-PT'),
            track(portuguese, 'captions', 'pt-BR'),
          ]),
          'pt-BR',
        );
      });

      test(
        "takes the opened copy's own language when its raw tags name it",
        () async {
          expect(
            await savedLanguage(
              openedFromCache.copyWith(
                nostrEventTags: [track(portuguese, 'captions', 'pt-PT')],
              ),
              [
                track(
                  'https://media.divine.video/brazil.vtt',
                  'captions',
                  'pt-BR',
                ),
                track(
                  'https://media.divine.video/portugal.vtt',
                  'captions',
                  'pt-PT',
                ),
              ],
            ),
            'pt-PT',
          );
        },
      );

      test(
        'keeps the base language when several caption tracks share it',
        () async {
          expect(
            await savedLanguage(openedFromCache, [
              track(
                'https://media.divine.video/brazil.vtt',
                'captions',
                'pt-BR',
              ),
              track(
                'https://media.divine.video/portugal.vtt',
                'captions',
                'pt-PT',
              ),
            ]),
            'pt',
          );
        },
      );

      group('when the editor loaded an untagged primary track', () {
        const untagged = 'https://media.divine.video/untagged.vtt';
        final primary = track(untagged, 'captions', '');
        final spanish = track(
          'https://media.divine.video/spanish.vtt',
          'subtitles',
          'es',
        );
        final opened = VideoEvent.fromNostrEvent(
          Event(
            syntheticTestPubkey,
            34236,
            [
              ['d', 'my-vine-id'],
              primary,
              spanish,
            ],
            '',
            createdAt: 1,
          ),
          permissive: true,
        );

        test('does not borrow the next track’s language', () async {
          expect(
            await savedLanguage(opened, [
              primary,
              spanish,
            ], loadedRef: untagged),
            'en',
          );
        });

        test(
          'does not borrow its language when the primary track moved',
          () async {
            expect(
              await savedLanguage(opened, [spanish], loadedRef: untagged),
              'en',
            );
          },
        );
      });
    });

    test('throws SubtitleEditException when vineId is null', () async {
      final noId = VideoEvent(
        id: 'v',
        pubkey: 'pk1',
        createdAt: 1,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(0),
      );
      expect(
        () => repo.publishEditedSubtitles(video: noId, cues: _cues),
        throwsA(isA<SubtitleEditException>()),
      );
    });

    test('throws SubtitleEditException when Blossom upload fails', () async {
      when(
        () => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')),
      ).thenAnswer(
        (_) async => const BlossomUploadResult(
          success: false,
          errorMessage: 'network error',
        ),
      );
      expect(
        () => repo.publishEditedSubtitles(video: _video, cues: _cues),
        throwsA(isA<SubtitleEditException>()),
      );
    });

    test('throws SubtitleEditException when not authenticated', () async {
      when(() => auth.currentPublicKeyHex).thenReturn(null);
      expect(
        () => repo.publishEditedSubtitles(video: _video, cues: _cues),
        throwsA(isA<SubtitleEditException>()),
      );
    });

    group('after the Blossom upload', () {
      setUp(() {
        when(
          () => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')),
        ).thenAnswer(
          (_) async => const BlossomUploadResult(
            success: true,
            url: 'https://media.divine.video/hash',
            videoId: 'hash',
          ),
        );
      });

      test('publishes no subtitle event when the video republish '
          'fails', () async {
        when(
          () => publisher.republishWithSubtitles(
            existingEvent: any(named: 'existingEvent'),
            textTrackRef: any(named: 'textTrackRef'),
            extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            readBeforeUpload: any(named: 'readBeforeUpload'),
          ),
        ).thenAnswer((_) async => null);

        await expectLater(
          repo.publishEditedSubtitles(video: _video, cues: _cues),
          throwsA(isA<SubtitleEditException>()),
        );

        verifyNever(
          () => publisher.publishSubtitleEvent(
            video: any(named: 'video'),
            vttContent: any(named: 'vttContent'),
            blossomUrl: any(named: 'blossomUrl'),
            lang: any(named: 'lang'),
          ),
        );
      });

      group('the republish reads the relays again', () {
        /// Saves from [video] while the relays hold [newest], and returns the
        /// video the republish was told to read no older than, and the signed
        /// revision it was handed to fall back to.
        Future<({VideoEvent floor, Object? handed})> floorOfSecondRead(
          VideoEvent video,
          Event newest,
        ) async {
          when(
            () => videos.fetchLatestVideoRevision(
              any(),
              notOlderThan: any(named: 'notOlderThan'),
            ),
          ).thenAnswer((_) async => LatestVideoRevisionFound(newest));
          when(
            () => publisher.republishWithSubtitles(
              existingEvent: any(named: 'existingEvent'),
              textTrackRef: any(named: 'textTrackRef'),
              extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
              textTrackLang: any(named: 'textTrackLang'),
              readBeforeUpload: any(named: 'readBeforeUpload'),
            ),
          ).thenAnswer((_) async => _updatedVideo);
          when(
            () => publisher.publishSubtitleEvent(
              video: any(named: 'video'),
              vttContent: any(named: 'vttContent'),
              blossomUrl: any(named: 'blossomUrl'),
              lang: any(named: 'lang'),
            ),
          ).thenAnswer((_) async => '39307:pk1:subtitles:my-vine-id');

          await repo.publishEditedSubtitles(video: video, cues: _cues);

          final captured = verify(
            () => publisher.republishWithSubtitles(
              existingEvent: captureAny(named: 'existingEvent'),
              textTrackRef: any(named: 'textTrackRef'),
              extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
              textTrackLang: any(named: 'textTrackLang'),
              readBeforeUpload: captureAny(named: 'readBeforeUpload'),
            ),
          ).captured;
          return (floor: captured[0] as VideoEvent, handed: captured[1]);
        }

        test('no older than the revision this save was built on', () async {
          final newer = Event(
            'a' * 64,
            34236,
            [
              ['d', 'my-vine-id'],
            ],
            'revision from another device',
            createdAt: 1700000500,
          );

          final (:floor, handed: _) = await floorOfSecondRead(_video, newer);

          expect(floor.id, newer.id);
          expect(floor.eventCreatedAt, newer.createdAt);
        });

        test('hands it the revision this save was built on, so the read '
            'after the upload can fall back to it', () async {
          final newer = Event(
            'a' * 64,
            34236,
            [
              ['d', 'my-vine-id'],
            ],
            'revision from another device',
            createdAt: 1700000500,
          );

          final (floor: _, :handed) = await floorOfSecondRead(_video, newer);

          expect(handed, same(newer));
        });

        test('no older than the opened event when its copy has no Nostr '
            'timestamp', () async {
          final relayCopy = Event(
            'a' * 64,
            34236,
            [
              ['d', 'my-vine-id'],
            ],
            '',
            createdAt: 1700000500,
          );
          // A REST row can carry the event's ID with only a display date.
          final opened = _video.copyWith(id: relayCopy.id);
          expect(opened.eventCreatedAt, isNull);

          final (:floor, handed: _) = await floorOfSecondRead(
            opened,
            relayCopy,
          );

          expect(floor.id, relayCopy.id);
          expect(floor.eventCreatedAt, relayCopy.createdAt);
        });
      });

      test('builds on the signed opened copy the cache holds when no '
          'revision is read', () async {
        final privateKey = generatePrivateKey();
        final owner = getPublicKey(privateKey);
        final held = Event(
          owner,
          34236,
          [
            ['d', 'my-vine-id'],
            ['url', 'https://media.divine.video/video.mp4'],
          ],
          'held copy',
          createdAt: 1700000000,
        )..sign(privateKey);
        when(() => auth.currentPublicKeyHex).thenReturn(owner);
        when(
          () => videos.fetchLatestVideoRevision(
            any(),
            notOlderThan: any(named: 'notOlderThan'),
          ),
        ).thenAnswer((_) async => const LatestVideoRevisionUnknown());
        when(() => personalEventCache.getEventById(held.id)).thenReturn(held);
        when(
          () => publisher.republishWithSubtitles(
            existingEvent: any(named: 'existingEvent'),
            textTrackRef: any(named: 'textTrackRef'),
            extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
            textTrackLang: any(named: 'textTrackLang'),
            readBeforeUpload: any(named: 'readBeforeUpload'),
          ),
        ).thenAnswer((_) async => _updatedVideo);
        when(
          () => publisher.publishSubtitleEvent(
            video: any(named: 'video'),
            vttContent: any(named: 'vttContent'),
            blossomUrl: any(named: 'blossomUrl'),
            lang: any(named: 'lang'),
          ),
        ).thenAnswer((_) async => '39307:$owner:subtitles:my-vine-id');

        await repo.publishEditedSubtitles(
          video: VideoEvent.fromNostrEvent(held),
          cues: _cues,
        );

        final republished =
            verify(
                  () => publisher.republishWithSubtitles(
                    existingEvent: captureAny(named: 'existingEvent'),
                    textTrackRef: any(named: 'textTrackRef'),
                    extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
                    textTrackLang: any(named: 'textTrackLang'),
                    readBeforeUpload: any(named: 'readBeforeUpload'),
                  ),
                ).captured.single
                as VideoEvent;
        expect(republished.id, held.id);
        expect(republished.eventCreatedAt, held.createdAt);
      });

      group('fails the save when the subtitle event', () {
        // A reader using the subtitle event can still play the old captions
        // when the subtitle publish fails after the video is accepted.
        setUp(() {
          when(
            () => publisher.republishWithSubtitles(
              existingEvent: any(named: 'existingEvent'),
              textTrackRef: any(named: 'textTrackRef'),
              extraTextTrackRefs: any(named: 'extraTextTrackRefs'),
              textTrackLang: any(named: 'textTrackLang'),
              readBeforeUpload: any(named: 'readBeforeUpload'),
            ),
          ).thenAnswer((_) async => _updatedVideo);
        });

        test('is not published after the video republish', () async {
          when(
            () => publisher.publishSubtitleEvent(
              video: any(named: 'video'),
              vttContent: any(named: 'vttContent'),
              blossomUrl: any(named: 'blossomUrl'),
              lang: any(named: 'lang'),
            ),
          ).thenAnswer((_) async => null);

          await expectLater(
            repo.publishEditedSubtitles(video: _video, cues: _cues),
            throwsA(isA<SubtitleEditException>()),
          );
        });

        test('publish throws after the video republish', () async {
          when(
            () => publisher.publishSubtitleEvent(
              video: any(named: 'video'),
              vttContent: any(named: 'vttContent'),
              blossomUrl: any(named: 'blossomUrl'),
              lang: any(named: 'lang'),
            ),
          ).thenThrow(StateError('signer unavailable'));

          await expectLater(
            repo.publishEditedSubtitles(video: _video, cues: _cues),
            throwsA(isA<StateError>()),
          );
        });
      });
    });

    group('refuses before uploading anything', () {
      for (final (reason, revision) in [
        (
          'no revision is read and no signed copy of the opened one is held',
          const LatestVideoRevisionUnknown(),
        ),
        ('the read finds the video gone', const LatestVideoRevisionAbsent()),
      ]) {
        test('when $reason', () async {
          when(
            () => videos.fetchLatestVideoRevision(
              any(),
              notOlderThan: any(named: 'notOlderThan'),
            ),
          ).thenAnswer((_) async => revision);

          await expectLater(
            repo.publishEditedSubtitles(video: _video, cues: _cues),
            throwsA(isA<SubtitleEditException>()),
          );

          verify(
            () => videos.fetchLatestVideoRevision(
              '34236:pk1:my-vine-id',
              notOlderThan: any(named: 'notOlderThan'),
            ),
          ).called(1);
          verifyNever(
            () => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')),
          );
          verifyNever(
            () => publisher.publishSubtitleEvent(
              video: any(named: 'video'),
              vttContent: any(named: 'vttContent'),
              blossomUrl: any(named: 'blossomUrl'),
              lang: any(named: 'lang'),
            ),
          );
        });
      }

      test('when the video is a normal video', () async {
        // One 39307 address serves both kinds at a d tag, so the edit would
        // replace the captions a short video there serves.
        await expectLater(
          repo.publishEditedSubtitles(
            video: _video.copyWith(
              eventKind: NIP71VideoKinds.addressableNormalVideo,
            ),
            cues: _cues,
          ),
          throwsA(isA<SubtitleEditException>()),
        );

        verifyNever(
          () => videos.fetchLatestVideoRevision(
            any(),
            notOlderThan: any(named: 'notOlderThan'),
          ),
        );
        verifyNever(
          () => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')),
        );
      });

      test("when the video is not the signed-in account's", () async {
        when(() => auth.currentPublicKeyHex).thenReturn('someone-else');

        await expectLater(
          repo.publishEditedSubtitles(video: _video, cues: _cues),
          throwsA(isA<SubtitleEditException>()),
        );

        verifyNever(
          () => videos.fetchLatestVideoRevision(
            any(),
            notOlderThan: any(named: 'notOlderThan'),
          ),
        );
        verifyNever(
          () => blossom.uploadSubtitleVtt(bytes: any(named: 'bytes')),
        );
      });
    });
  });
}
