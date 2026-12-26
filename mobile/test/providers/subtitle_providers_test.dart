// ABOUTME: Tests for subtitle providers triple fetch strategy.
// ABOUTME: Verifies parsing embedded content (REST API), Blossom VTT fetch,
// ABOUTME: and relay query fallback.

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoStats;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/subtitle_providers.dart';
import 'package:openvine/services/subtitle_fetcher.dart';
import 'package:openvine/services/subtitle_language_preference_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockHttpClient extends Mock implements http.Client {}

class _TrackingSubtitlePreferences extends SubtitleLanguagePreferenceService {
  int registrations = 0;
  int removals = 0;

  @override
  void addListener(VoidCallback listener) {
    registrations++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    removals++;
    super.removeListener(listener);
  }
}

void main() {
  const testPubkey =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

  late _MockNostrClient mockNostrClient;
  late _MockHttpClient mockHttpClient;
  late List<Duration> requestedDelays;
  late SharedPreferences prefs;

  setUp(() async {
    mockNostrClient = _MockNostrClient();
    mockHttpClient = _MockHttpClient();
    requestedDelays = [];
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(Uri.parse('https://media.divine.video/fallback/vtt'));
  });

  ProviderContainer createContainer({
    SubtitleLanguagePreferenceService? service,
  }) {
    return ProviderContainer(
      overrides: [
        if (service != null)
          subtitleLanguagePreferenceServiceProvider.overrideWithValue(service),
        nostrServiceProvider.overrideWith(
          () => _FakeNostrService(mockNostrClient),
        ),
        subtitleHttpClientProvider.overrideWithValue(mockHttpClient),
        subtitlePollDelayProvider.overrideWithValue((duration) async {
          requestedDelays.add(duration);
        }),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
  }

  group('subtitleCues', () {
    test('returns empty list when no subtitle data available', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final cues = await container.read(
        subtitleCuesProvider(videoId: 'test-id').future,
      );

      expect(cues, isEmpty);
    });

    test('requests the target language when the source differs', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      Uri? requested;
      when(() => mockHttpClient.get(any())).thenAnswer((invocation) async {
        requested = invocation.positionalArguments.first as Uri;
        return http.Response(
          'WEBVTT\n\n1\n00:00:00.000 --> 00:00:01.000\nTranslated\n',
          200,
          headers: {
            'content-language': 'en',
            'x-divine-machine-translated': 'true',
          },
        );
      });

      final cues = await container.read(
        subtitleCuesProvider(
          videoId: 'test-id',
          sha256: 'a' * 64,
          sourceLang: 'ja',
          textTrackRefs: ['https://media.divine.video/${'a' * 64}/vtt'],
        ).future,
      );

      expect(cues.single.text, equals('Translated'));
      expect(requested, isNotNull);
      expect(requested!.queryParameters['lang'], equals('en'));
    });

    test(
      'refreshes an active track when target and keep-original change',
      () async {
        final service = _TrackingSubtitlePreferences();
        final container = createContainer(service: service);
        addTearDown(() {
          container.dispose();
          expect(service.removals, 1);
        });
        when(() => mockHttpClient.get(any())).thenAnswer((invocation) async {
          final url = invocation.positionalArguments.first as Uri;
          final lang = url.queryParameters['lang']!;
          return http.Response(
            'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\n$lang\n',
            200,
            headers: {
              'content-language': lang,
              'x-divine-machine-translated': 'true',
            },
          );
        });
        final provider = subtitleCuesProvider(
          videoId: 'test-id',
          sha256: 'a' * 64,
          sourceLang: 'ja',
          textTrackContent:
              'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nOriginal\n',
        );
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);
        expect((await container.read(provider.future)).single.text, 'en');
        await service.setTargetLanguage('es');
        expect((await container.read(provider.future)).single.text, 'es');
        await service.setKeepOriginalLanguages({'ja'});
        expect((await container.read(provider.future)).single.text, 'Original');
        expect(service.registrations, 1);
        expect(service.removals, 0);
      },
    );

    test('does not translate when the source matches the app locale', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      const vttContent =
          'WEBVTT\n\n1\n00:00:00.500 --> 00:00:03.200\nOriginal\n';
      final cues = await container.read(
        subtitleCuesProvider(
          videoId: 'test-id',
          textTrackContent: vttContent,
          sourceLang: 'en',
        ).future,
      );

      expect(cues.single.text, equals('Original'));
    });

    test('parses embedded textTrackContent directly (REST API path)', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      const vttContent =
          'WEBVTT\n\n1\n00:00:00.500 --> 00:00:03.200\n'
          'Hello world\n\n2\n00:00:03.500 --> 00:00:06.000\nSecond cue\n';

      final cues = await container.read(
        subtitleCuesProvider(
          videoId: 'test-id',
          textTrackContent: vttContent,
        ).future,
      );

      expect(cues, hasLength(2));
      expect(cues[0].text, equals('Hello world'));
      expect(cues[0].start, equals(500));
      expect(cues[0].end, equals(3200));
      expect(cues[1].text, equals('Second cue'));

      // Should NOT query the relay
      verifyNever(
        () => mockNostrClient.readEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          useCache: any(named: 'useCache'),
        ),
      );
    });

    test('queries NostrClient when only textTrackRef available', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      const vttFromRelay =
          'WEBVTT\n\n1\n00:00:01.000 --> 00:00:02.000\n'
          'From relay\n';

      when(
        () => mockNostrClient.readEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [
            Event(
              testPubkey,
              39307,
              [
                ['d', 'subtitles:test-vine-id'],
                ['m', 'text/vtt'],
              ],
              vttFromRelay,
              createdAt: 1757385263,
            ),
          ],
          endedBy: QueryEnd.complete,
        ),
      );

      final cues = await container.read(
        subtitleCuesProvider(
          videoId: 'test-id',
          textTrackRef: '39307:$testPubkey:subtitles:test-vine-id',
        ).future,
      );

      expect(cues, hasLength(1));
      expect(cues[0].text, equals('From relay'));
      expect(cues[0].start, equals(1000));
      expect(cues[0].end, equals(2000));

      verify(
        () => mockNostrClient.readEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
        ),
      ).called(1);
    });

    test('fetches VTT directly when textTrackRef is an HTTP URL', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      when(
        () =>
            mockHttpClient.get(Uri.parse('https://example.com/subtitles.vtt')),
      ).thenAnswer(
        (_) async => http.Response(
          'WEBVTT\n\n1\n00:00:00.000 --> 00:00:01.500\nFrom URL\n',
          200,
        ),
      );

      final cues = await container.read(
        subtitleCuesProvider(
          videoId: 'test-id',
          textTrackRef: 'https://example.com/subtitles.vtt',
        ).future,
      );

      expect(cues, hasLength(1));
      expect(cues.first.text, equals('From URL'));

      verify(
        () =>
            mockHttpClient.get(Uri.parse('https://example.com/subtitles.vtt')),
      ).called(1);
      verifyNever(
        () => mockNostrClient.readEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          useCache: any(named: 'useCache'),
        ),
      );
    });

    test('plays the signed caption file when the REST copy is older', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      // The subtitle event the embedded copy comes from is replaced after
      // the video names its new file, and that publish can fail (#11250).
      const editedVtt = 'WEBVTT\n\n1\n00:00:00.000 --> 00:00:01.000\nEdited\n';
      final editedUrl = Uri.parse(
        'https://media.divine.video/${sha256.convert(utf8.encode(editedVtt))}',
      );
      const relayRef = '39307:$testPubkey:subtitles:test-vine-id';
      final video = VideoStats.fromJson({
        'id': 'test-id',
        'pubkey': testPubkey,
        'created_at': 1700000000,
        'd_tag': 'test-vine-id',
        'text_track_ref': relayRef,
        'text_track_content':
            'WEBVTT\n\n1\n00:00:00.000 --> 00:00:01.000\nOld\n',
        'tags': [
          ['text-track', editedUrl.toString(), '', 'captions', 'en'],
          const ['text-track', relayRef, '', 'captions', 'en'],
        ],
      }).toVideoEvent();
      when(
        () => mockHttpClient.get(editedUrl),
      ).thenAnswer((_) async => http.Response(editedVtt, 200));

      final cues = await container.read(
        subtitleCuesProvider(
          videoId: video.id,
          textTrackRef: video.textTrackRef,
          textTrackRefs: video.textTrackRefs,
          textTrackContent: video.textTrackContent,
        ).future,
      );

      expect(cues.single.text, equals('Edited'));
    });

    test(
      'prefers embedded content over relay fetch when both present',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);

        const embeddedVtt =
            'WEBVTT\n\n1\n00:00:00.500 --> 00:00:01.000\n'
            'Embedded\n';

        final cues = await container.read(
          subtitleCuesProvider(
            videoId: 'test-id',
            textTrackRef: '39307:$testPubkey:subtitles:test-vine-id',
            textTrackContent: embeddedVtt,
          ).future,
        );

        expect(cues, hasLength(1));
        expect(cues[0].text, equals('Embedded'));

        // Should NOT query relay since embedded content is available
        verifyNever(
          () => mockNostrClient.readEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            useCache: any(named: 'useCache'),
          ),
        );
      },
    );

    test(
      'returns empty list when relay query finds no subtitle event',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);

        when(
          () => mockNostrClient.readEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
          ),
        );

        final cues = await container.read(
          subtitleCuesProvider(
            videoId: 'test-id',
            textTrackRef: '39307:$testPubkey:subtitles:test-vine-id',
          ).future,
        );

        expect(cues, isEmpty);
      },
    );

    test('parses VTT content from relay event content field', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      const vttContent =
          'WEBVTT\n\n'
          '1\n00:00:00.000 --> 00:00:01.500\nFirst line\n\n'
          '2\n00:00:02.000 --> 00:00:03.500\nSecond line\n';

      when(
        () => mockNostrClient.readEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [
            Event(
              testPubkey,
              39307,
              [
                ['d', 'subtitles:test-vine-id'],
              ],
              vttContent,
              createdAt: 1757385263,
            ),
          ],
          endedBy: QueryEnd.complete,
        ),
      );

      final cues = await container.read(
        subtitleCuesProvider(
          videoId: 'test-id',
          textTrackRef: '39307:$testPubkey:subtitles:test-vine-id',
        ).future,
      );

      expect(cues, hasLength(2));
      expect(cues[0].text, equals('First line'));
      expect(cues[0].start, equals(0));
      expect(cues[0].end, equals(1500));
      expect(cues[1].text, equals('Second line'));
      expect(cues[1].start, equals(2000));
      expect(cues[1].end, equals(3500));
    });

    test('returns empty list for malformed textTrackRef', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final cues = await container.read(
        subtitleCuesProvider(
          videoId: 'test-id',
          textTrackRef: 'invalid-ref',
        ).future,
      );

      expect(cues, isEmpty);

      // Should NOT attempt to query relay with bad coordinates
      verifyNever(
        () => mockNostrClient.readEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          useCache: any(named: 'useCache'),
        ),
      );
    });

    test('returns empty for empty textTrackContent string', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final cues = await container.read(
        subtitleCuesProvider(videoId: 'test-id', textTrackContent: '').future,
      );

      expect(cues, isEmpty);
    });
  });

  group('subtitleCues Blossom VTT path', () {
    test('retries Blossom fetch on 202 using Retry-After', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      var callCount = 0;
      when(() => mockHttpClient.get(any())).thenAnswer((_) async {
        callCount += 1;
        if (callCount == 1) {
          return http.Response(
            '{"status":"cooling_down"}',
            202,
            headers: {'retry-after': '5'},
          );
        }
        return http.Response(
          'WEBVTT\n\n1\n00:00:00.000 --> 00:00:01.000\nReady now\n',
          200,
        );
      });

      final cues = await container.read(
        subtitleCuesProvider(videoId: 'test-id', sha256: 'abc123').future,
      );

      expect(cues, hasLength(1));
      expect(cues.first.text, equals('Ready now'));
      expect(callCount, equals(2));
      expect(requestedDelays, equals([const Duration(seconds: 5)]));
    });

    test(
      'a fetch whose container is disposed mid-flight ends without a failure',
      () async {
        // An account switch disposes the container while a Blossom request is
        // in flight. Closing the container's HTTP client fails that request;
        // nothing is left to read the result, so it is not logged as a fetch
        // failure (#10290).
        final container = createContainer();
        final pending = Completer<http.Response>();
        var requests = 0;
        when(() => mockHttpClient.get(any())).thenAnswer((_) {
          requests++;
          return pending.future;
        });
        await LogCaptureService().clearAllLogs();

        final subscription = container.listen(
          subtitleTrackProvider(videoId: 'test-id', sha256: 'abc123').future,
          (_, _) {},
        );
        final track = subscription.read();
        await pumpEventQueue();
        expect(requests, equals(1));

        container.dispose();
        pending.completeError(
          http.ClientException(
            'HTTP request failed. Client is already closed.',
          ),
        );
        await track.catchError(
          (Object _) => const SubtitleFetchResult(
            SubtitleFetchStatus.unavailable,
          ),
        );
        await pumpEventQueue();

        final warnings = LogCaptureService().getRecentLogs(
          minLevel: LogLevel.warning,
        );
        expect(
          warnings.map((entry) => entry.message),
          isNot(contains(contains('VTT fetch failed'))),
        );
      },
    );

    test('prefers relay textTrackRef over auto-gen sha256 Blossom', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      when(
        () => mockHttpClient.get(any()),
      ).thenAnswer((_) async => http.Response('missing', 404));
      when(
        () => mockNostrClient.readEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [
            Event(
              testPubkey,
              39307,
              [
                ['d', 'subtitles:test-vine-id'],
              ],
              'WEBVTT\n\n1\n00:00:01.000 --> 00:00:02.000\nFrom relay ref\n',
              createdAt: 1757385263,
            ),
          ],
          endedBy: QueryEnd.complete,
        ),
      );

      final cues = await container.read(
        subtitleCuesProvider(
          videoId: 'test-id',
          sha256: 'abc123',
          textTrackRef: '39307:$testPubkey:subtitles:test-vine-id',
        ).future,
      );

      expect(cues, hasLength(1));
      expect(cues.first.text, equals('From relay ref'));
    });

    test(
      'falls back to auto-gen sha256 Blossom during playback when explicit '
      'refs fail',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);

        when(() => mockHttpClient.get(any())).thenAnswer((invocation) async {
          final url = invocation.positionalArguments.first as Uri;
          if (url.toString() == 'https://media.divine.video/abc123/vtt') {
            return http.Response(
              'WEBVTT\n\n1\n00:00:00.000 --> 00:00:01.000\nAuto transcript\n',
              200,
            );
          }
          return http.Response('missing', 404);
        });
        when(
          () => mockNostrClient.readEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.deadline,
          ),
        );

        final track = await container.read(
          subtitleTrackProvider(
            videoId: 'test-id',
            sha256: 'abc123',
            textTrackRefs: const [
              'https://media.divine.video/missing-edit.vtt',
              '39307:$testPubkey:subtitles:test-vine-id',
            ],
          ).future,
        );

        expect(track.status, SubtitleFetchStatus.available);
        expect(track.source, SubtitleFetchSource.autoTranscript);
        expect(track.cues.single.text, equals('Auto transcript'));
      },
    );

    test(
      'returns empty when relay ref misses and Blossom sha256 404s',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);

        when(
          () => mockHttpClient.get(any()),
        ).thenAnswer((_) async => http.Response('missing', 404));
        when(
          () => mockNostrClient.readEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
          ),
        );

        final cues = await container.read(
          subtitleCuesProvider(
            videoId: 'test-id',
            sha256: 'abc123',
            textTrackRef: '39307:$testPubkey:subtitles:test-vine-id',
          ).future,
        );

        expect(cues, isEmpty);
      },
    );

    test('parses Blossom VTT immediately on 200', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      when(() => mockHttpClient.get(any())).thenAnswer(
        (_) async => http.Response(
          'WEBVTT\n\n1\n00:00:00.000 --> 00:00:01.000\nImmediate\n',
          200,
        ),
      );

      final cues = await container.read(
        subtitleCuesProvider(videoId: 'test-id', sha256: 'abc123').future,
      );

      expect(cues, hasLength(1));
      expect(cues.first.text, equals('Immediate'));
      verifyNever(
        () => mockNostrClient.readEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          useCache: any(named: 'useCache'),
        ),
      );
    });

    test('stops polling after bounded 202 retries', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      var callCount = 0;
      when(() => mockHttpClient.get(any())).thenAnswer((_) async {
        callCount += 1;
        return http.Response(
          '{"status":"in_progress"}',
          202,
          headers: {'retry-after': '5'},
        );
      });

      final cues = await container.read(
        subtitleCuesProvider(videoId: 'test-id', sha256: 'abc123').future,
      );

      expect(cues, isEmpty);
      expect(callCount, equals(4));
      expect(requestedDelays, hasLength(3));
    });

    test(
      'prefers embedded textTrackContent over Blossom sha256 fetch',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);

        const embeddedVtt =
            'WEBVTT\n\n1\n00:00:00.500 --> 00:00:01.000\n'
            'Embedded\n';

        final cues = await container.read(
          subtitleCuesProvider(
            videoId: 'test-id',
            textTrackContent: embeddedVtt,
            sha256: 'abc123def456abc123def456abc123def456abc123def456abc123def456abcd',
          ).future,
        );

        expect(cues, hasLength(1));
        expect(cues[0].text, equals('Embedded'));
      },
    );

    test('returns empty list when sha256 is empty string', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final cues = await container.read(
        subtitleCuesProvider(videoId: 'test-id', sha256: '').future,
      );

      expect(cues, isEmpty);
    });
  });
}

/// Fake Notifier that returns a pre-configured mock NostrClient.
class _FakeNostrService extends NostrService {
  _FakeNostrService(this._mockClient);
  final NostrClient _mockClient;

  @override
  NostrClient build() => _mockClient;
}
