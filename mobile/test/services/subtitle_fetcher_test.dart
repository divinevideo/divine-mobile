// ABOUTME: Tests for the shared fetchSubtitleCues fallback chain.
// ABOUTME: Verifies embedded content, ordered HTTP refs, and relay ref fallback.

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show Event, Filter, QueryEnd, QueryResult;
import 'package:openvine/services/subtitle_fetcher.dart';
import 'package:openvine/services/subtitle_service.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostr extends Mock implements NostrClient {}

class _FakeClient extends http.BaseClient {
  _FakeClient(this.handler);
  final Future<http.Response> Function(http.Request) handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final res = await handler(request as http.Request);
    return http.StreamedResponse(
      Stream.value(res.bodyBytes),
      res.statusCode,
      headers: res.headers,
    );
  }
}

const _vtt = 'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nhello\n';
const _editedVtt = 'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nedited\n';

/// The Blossom URL of [vtt]: its file named by the SHA-256 of its bytes.
String _blossomUrlOf(String vtt) =>
    'https://media.divine.video/${sha256.convert(utf8.encode(vtt))}';

const _unicodeVtt =
    'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nGöbekli\n\n'
    '00:00:01.000 --> 00:00:02.000\n你好 🌿\n';

void main() {
  group(embeddedCaptionsMatchRef, () {
    test('matches the file a Blossom ref names', () {
      expect(embeddedCaptionsMatchRef(_vtt, _blossomUrlOf(_vtt)), isTrue);
    });

    test('matches a Blossom ref with a file extension', () {
      expect(
        embeddedCaptionsMatchRef(_vtt, '${_blossomUrlOf(_vtt)}.vtt'),
        isTrue,
      );
    });

    test('does not match a Blossom ref naming another file', () {
      expect(
        embeddedCaptionsMatchRef(_vtt, _blossomUrlOf(_editedVtt)),
        isFalse,
      );
    });

    for (final (name, ref) in [
      ('no ref', null),
      ('a subtitle event address', '39307:${'a' * 64}:subtitles:clip'),
      ('a transcript URL', 'https://media.divine.video/${'a' * 64}/vtt'),
      ('a named file', 'https://media.divine.video/edited.vtt'),
    ]) {
      test('cannot check $name, so treats it as matching', () {
        expect(embeddedCaptionsMatchRef(_vtt, ref), isTrue);
      });
    }
  });

  group('fetchSubtitleCues', () {
    group('embedded captions older than the first ref', () {
      // A subtitle save republishes the video before the subtitle event the
      // embedded captions come from, so the event can lag the video (#11250).
      test('plays the file the first ref names', () async {
        final requests = <Uri>[];
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient((request) async {
            requests.add(request.url);
            return http.Response(_editedVtt, 200);
          }),
          nostrClient: null,
          delay: (_) async {},
          textTrackContent: _vtt,
          textTrackRefs: [_blossomUrlOf(_editedVtt)],
        );

        expect(result.cues.single.text, 'edited');
        expect(requests.single, Uri.parse(_blossomUrlOf(_editedVtt)));
      });

      test('falls back to them when the file is unavailable', () async {
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient((_) async => http.Response('', 404)),
          nostrClient: null,
          delay: (_) async {},
          textTrackContent: _vtt,
          textTrackRefs: [_blossomUrlOf(_editedVtt)],
        );

        expect(result.cues.single.text, 'hello');
      });

      test('are played without a request when they match it', () async {
        final requests = <Uri>[];
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient((request) async {
            requests.add(request.url);
            return http.Response(_vtt, 200);
          }),
          nostrClient: null,
          delay: (_) async {},
          textTrackContent: _editedVtt,
          textTrackRefs: [_blossomUrlOf(_editedVtt)],
        );

        expect(result.cues.single.text, 'edited');
        expect(requests, isEmpty);
      });
    });

    test(
      'requests a verified translation before embedded content and refs',
      () async {
        final requests = <Uri>[];
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient((request) async {
            requests.add(request.url);
            return http.Response(
              _vtt.replaceAll('hello', 'translated'),
              200,
              headers: {
                'content-language': 'es',
                'x-divine-machine-translated': 'true',
              },
            );
          }),
          nostrClient: null,
          delay: (_) async {},
          textTrackContent: _vtt,
          textTrackRefs: ['https://media.divine.video/${'a' * 64}/vtt'],
          sha256: 'a' * 64,
          lang: 'es',
        );
        expect(result.cues.single.text, 'translated');
        expect(result.isMachineTranslated, isTrue);
        expect(requests.single.queryParameters['lang'], 'es');
      },
    );

    for (final status in [202, 404, 503]) {
      test(
        'falls back to embedded original without polling on translation $status',
        () async {
          final requests = <Uri>[];
          final delays = <Duration>[];
          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((request) async {
              requests.add(request.url);
              return http.Response('', status, headers: {'retry-after': '15'});
            }),
            nostrClient: null,
            delay: (duration) async {
              delays.add(duration);
            },
            textTrackContent: _vtt,
            sha256: 'a' * 64,
            lang: 'es',
          );
          expect(result.cues.single.text, 'hello');
          expect(requests.single.queryParameters['lang'], 'es');
          expect(delays, isEmpty);
        },
      );
    }

    for (final headers in <Map<String, String>>[
      {},
      {'content-language': 'es'},
      {'content-language': 'fr', 'x-divine-machine-translated': 'true'},
    ]) {
      test(
        'rejects translation without matching attribution $headers',
        () async {
          final result = await fetchSubtitleCues(
            httpClient: _FakeClient(
              (_) async => http.Response(
                _vtt.replaceAll('hello', 'unverified'),
                200,
                headers: headers,
              ),
            ),
            nostrClient: null,
            delay: (_) async {},
            textTrackContent: _vtt,
            sha256: 'a' * 64,
            lang: 'es',
          );
          expect(result.cues.single.text, 'hello');
          expect(result.isMachineTranslated, isFalse);
        },
      );
    }

    test(
      'keeps the embedded original when the translation request throws',
      () async {
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient(
            (_) async => throw http.ClientException('offline'),
          ),
          nostrClient: null,
          delay: (_) async {},
          textTrackContent: _vtt,
          sha256: 'a' * 64,
          lang: 'es',
        );
        expect(result.cues.single.text, 'hello');
        expect(result.isMachineTranslated, isFalse);
      },
    );

    test('falls back through refs to the plain Blossom original', () async {
      final requests = <Uri>[];
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((request) async {
          requests.add(request.url);
          return request.url.hasQuery || request.url.host == 'example.com'
              ? http.Response('', 404)
              : http.Response(_vtt, 200);
        }),
        nostrClient: null,
        delay: (_) async {},
        textTrackRefs: const ['https://example.com/creator.vtt'],
        sha256: 'a' * 64,
        lang: 'es',
      );
      expect(result.cues.single.text, 'hello');
      expect(result.isMachineTranslated, isFalse);
      expect(requests.map((url) => url.queryParameters['lang']), [
        'es',
        null,
        null,
      ]);
      expect(requests[1].host, 'example.com');
      expect(result.ref, isNull);
    });

    test('names the fallback ref that served the cues', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient(
          (request) async => request.url.path.endsWith('es.vtt')
              ? http.Response('', 404)
              : http.Response(_vtt, 200),
        ),
        nostrClient: null,
        delay: (_) async {},
        textTrackRefs: const [
          'https://example.com/es.vtt',
          'https://example.com/en.vtt',
        ],
      );

      expect(result.cues.single.text, 'hello');
      expect(result.ref, 'https://example.com/en.vtt');
    });

    test('keeps the burned-in mark of a track served by a ref', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient(
          (_) async => http.Response(
            SubtitleService.generateVtt(
              const [SubtitleCue(start: 0, end: 1000, text: 'hello')],
              burnedIn: true,
            ),
            200,
          ),
        ),
        nostrClient: null,
        delay: (_) async {},
        textTrackRefs: const ['https://example.com/en.vtt'],
      );

      expect(result.cues.single.text, 'hello');
      expect(result.isBurnedIn, isTrue);
    });

    group('without cues still says that the picture shows the captions', () {
      final marked = SubtitleService.generateVtt(const [
        SubtitleCue(start: 0, end: 1000, text: 'older'),
      ], burnedIn: true);

      test('when the track holds none', () async {
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient(
            (_) async => http.Response(
              SubtitleService.generateVtt(const [], burnedIn: true),
              200,
            ),
          ),
          nostrClient: null,
          delay: (_) async {},
          textTrackRefs: const ['https://example.com/en.vtt'],
        );

        expect(result.status, SubtitleFetchStatus.empty);
        expect(result.isBurnedIn, isTrue);
      });

      test('when the tracks fail and only an older copy is embedded', () async {
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient((_) async => http.Response('', 503)),
          nostrClient: null,
          delay: (_) async {},
          textTrackContent: marked,
          textTrackRefs: ['https://example.com/${'a' * 64}.vtt'],
          sourcePreference: SubtitleSourcePreference.refsFirst,
          allowAutoTranscriptFallback: false,
        );

        expect(result.status, SubtitleFetchStatus.unavailable);
        expect(result.cues, isEmpty);
        expect(result.isBurnedIn, isTrue);
      });
    });

    test('names the subtitle event address that served the cues', () async {
      final address = '39307:${'a' * 64}:subtitles:clip';
      registerFallbackValue(<Filter>[]);
      final nostr = _MockNostr();
      when(
        () => nostr.readEvents(
          any(),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [Event('a' * 64, 39307, const [], _vtt)],
          endedBy: QueryEnd.complete,
        ),
      );

      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((_) async => http.Response('', 404)),
        nostrClient: nostr,
        delay: (_) async {},
        textTrackRefs: [address],
      );

      expect(result.cues.single.text, 'hello');
      expect(result.ref, address);
      expect(result.source, SubtitleFetchSource.ref);
    });

    test('decodes HTTP ref VTT as UTF-8 without a charset', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient(
          (_) async => http.Response.bytes(
            utf8.encode(_unicodeVtt),
            200,
            headers: const {'content-type': 'text/vtt'},
          ),
        ),
        nostrClient: null,
        delay: (_) async {},
        textTrackRefs: const ['https://media.divine.video/edited.vtt'],
      );

      expect(result.status, SubtitleFetchStatus.available);
      expect(result.cues.map((cue) => cue.text), equals(['Göbekli', '你好 🌿']));
    });

    test('decodes Blossom VTT as UTF-8 without a charset', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient(
          (_) async => http.Response.bytes(
            utf8.encode(_unicodeVtt),
            200,
            headers: const {'content-type': 'text/vtt'},
          ),
        ),
        nostrClient: null,
        delay: (_) async {},
        sha256: 'abc123',
      );

      expect(result.status, SubtitleFetchStatus.available);
      expect(result.cues.map((cue) => cue.text), equals(['Göbekli', '你好 🌿']));
    });

    test('requests the Blossom transcript with the language query', () async {
      Uri? requested;
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((request) async {
          requested = request.url;
          return http.Response(
            _vtt,
            200,
            headers: {
              'content-language': 'es',
              'x-divine-machine-translated': 'true',
            },
          );
        }),
        nostrClient: null,
        delay: (_) async {},
        sha256: 'abc123',
        lang: 'es',
      );

      expect(result.status, SubtitleFetchStatus.available);
      expect(requested?.queryParameters['lang'], equals('es'));
    });

    test('omits the language query when lang is null', () async {
      Uri? requested;
      await fetchSubtitleCues(
        httpClient: _FakeClient((request) async {
          requested = request.url;
          return http.Response(_vtt, 200);
        }),
        nostrClient: null,
        delay: (_) async {},
        sha256: 'abc123',
      );

      expect(requested, isNotNull);
      expect(requested!.queryParameters.containsKey('lang'), isFalse);
    });

    test('parses embedded textTrackContent first (no network)', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((_) async => throw StateError('no network')),
        nostrClient: null,
        delay: (_) async {},
        textTrackContent: _vtt,
      );
      expect(result.status, SubtitleFetchStatus.available);
      expect(result.cues, hasLength(1));
      expect(result.cues.first.text, equals('hello'));
    });

    test('can prefer refs before embedded textTrackContent', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient(
          (_) async => http.Response(
            'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nedited\n',
            200,
          ),
        ),
        nostrClient: null,
        delay: (_) async {},
        textTrackContent: 'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nstale\n',
        textTrackRefs: const ['https://media.divine.video/edited.vtt'],
        sourcePreference: SubtitleSourcePreference.refsFirst,
      );

      expect(result.cues, hasLength(1));
      expect(result.cues.first.text, equals('edited'));
    });

    test(
      'falls back to second ref when first http ref is unavailable',
      () async {
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient((req) async {
            if (req.url.toString() == 'https://media.divine.video/dead') {
              return http.Response('', 404);
            }
            if (req.url.toString() == 'https://media.divine.video/live') {
              return http.Response(_vtt, 200);
            }
            return http.Response('', 500);
          }),
          nostrClient: null,
          delay: (_) async {},
          textTrackRefs: const [
            'https://media.divine.video/dead',
            'https://media.divine.video/live',
          ],
        );
        expect(result.cues, hasLength(1));
        expect(result.cues.first.text, equals('hello'));
      },
    );

    test('keeps trying later sources after a cue-less ref', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((req) async {
          if (req.url.toString() == 'https://media.divine.video/silent.vtt') {
            return http.Response('WEBVTT\n\n', 200);
          }
          if (req.url.toString() == 'https://media.divine.video/abc123/vtt') {
            return http.Response(_vtt, 200);
          }
          return http.Response('', 404);
        }),
        nostrClient: null,
        delay: (_) async {},
        textTrackRefs: const ['https://media.divine.video/silent.vtt'],
        sha256: 'abc123',
      );

      expect(result.status, SubtitleFetchStatus.available);
      expect(result.cues.first.text, equals('hello'));
    });

    test('reports empty when a served track holds no cues', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((_) async => http.Response('WEBVTT\n\n', 200)),
        nostrClient: null,
        delay: (_) async {},
        sha256: 'abc123',
      );

      expect(result.status, SubtitleFetchStatus.empty);
      expect(result.cues, isEmpty);
    });

    test('a non-VTT 200 body is not a served track', () async {
      // A gateway error page parses to zero cues exactly like a silent
      // video's track does. Calling it empty would tell the creator no
      // speech was detected when the fetch actually failed.
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient(
          (_) async => http.Response('<!DOCTYPE html><html>502</html>', 200),
        ),
        nostrClient: null,
        delay: (_) async {},
        sha256: 'abc123',
      );

      expect(result.status, SubtitleFetchStatus.unavailable);
    });

    test('a non-VTT ref does not hide a later real track', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((req) async {
          if (req.url.toString() == 'https://media.divine.video/broken.vtt') {
            return http.Response('{"error":"not found"}', 200);
          }
          return http.Response(_vtt, 200);
        }),
        nostrClient: null,
        delay: (_) async {},
        textTrackRefs: const ['https://media.divine.video/broken.vtt'],
        sha256: 'abc123',
      );

      expect(result.status, SubtitleFetchStatus.available);
      expect(result.cues.first.text, equals('hello'));
    });

    group('warns about a ref that served no track', () {
      Future<Iterable<String>> warningsFor(
        List<String> refs,
        http.Response response,
      ) async {
        await LogCaptureService().clearAllLogs();
        await fetchSubtitleCues(
          httpClient: _FakeClient((_) async => response),
          nostrClient: null,
          delay: (_) async {},
          textTrackRefs: refs,
        );
        return LogCaptureService()
            .getRecentLogs()
            .where((entry) => entry.level == LogLevel.warning)
            .map((entry) => entry.message);
      }

      test('when a direct ref answers neither 200 nor 202', () async {
        final warnings = await warningsFor(
          const ['https://example.com/gone.vtt'],
          http.Response('', 404),
        );

        expect(
          warnings,
          contains(
            'Direct VTT fetch for https://example.com/gone.vtt '
            'answered 404',
          ),
        );
      });

      test('when a direct ref serves a body that is not WebVTT', () async {
        final warnings = await warningsFor(
          const ['https://example.com/page.vtt'],
          http.Response('<html></html>', 200),
        );

        expect(
          warnings,
          contains('Direct VTT at https://example.com/page.vtt is not WebVTT'),
        );
      });

      test('when a ref is neither a URL nor an event address', () async {
        final warnings = await warningsFor(
          const ['naddr1unreadable'],
          http.Response('', 404),
        );

        expect(
          warnings,
          contains('Skipping unrecognised text-track ref naddr1unreadable'),
        );
      });
    });

    test('a direct ref answering 202 reports processing', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((_) async => http.Response('', 202)),
        nostrClient: null,
        delay: (_) async {},
        textTrackRefs: const ['https://media.divine.video/pending.vtt'],
      );

      expect(result.status, SubtitleFetchStatus.processing);
    });

    test('reports processing while Blossom keeps answering 202', () async {
      var calls = 0;
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((_) async {
          calls++;
          return http.Response('', 202, headers: const {'retry-after': '1'});
        }),
        nostrClient: null,
        delay: (_) async {},
        sha256: 'abc123',
      );

      expect(result.status, SubtitleFetchStatus.processing);
      expect(calls, greaterThan(1));
    });

    test(
      'processing outranks empty when both sources are consulted',
      () async {
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient((req) async {
            if (req.url.toString() == 'https://media.divine.video/silent.vtt') {
              return http.Response('WEBVTT\n\n', 200);
            }
            return http.Response('', 202, headers: const {'retry-after': '1'});
          }),
          nostrClient: null,
          delay: (_) async {},
          textTrackRefs: const ['https://media.divine.video/silent.vtt'],
          sha256: 'abc123',
        );

        expect(result.status, SubtitleFetchStatus.processing);
      },
    );

    test('reports unavailable when all sources fail', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient((_) async => http.Response('', 404)),
        nostrClient: null,
        delay: (_) async {},
        textTrackRefs: const ['https://media.divine.video/missing'],
      );
      expect(result.status, SubtitleFetchStatus.unavailable);
      expect(result.cues, isEmpty);
    });

    test('reports unavailable when no sources provided', () async {
      final result = await fetchSubtitleCues(
        httpClient: _FakeClient(
          (_) async => throw StateError('should not be called'),
        ),
        nostrClient: null,
        delay: (_) async {},
      );
      expect(result.status, SubtitleFetchStatus.unavailable);
      expect(result.cues, isEmpty);
    });

    test(
      'fetches from sha256 Blossom path when no refs and sha256 provided',
      () async {
        final result = await fetchSubtitleCues(
          httpClient: _FakeClient((req) async {
            if (req.url.toString() == 'https://media.divine.video/abc123/vtt') {
              return http.Response(_vtt, 200);
            }
            return http.Response('', 404);
          }),
          nostrClient: null,
          delay: (_) async {},
          sha256: 'abc123',
        );
        expect(result.cues, hasLength(1));
        expect(result.cues.first.text, equals('hello'));
      },
    );

    group('cancellation (#10290)', () {
      // The owner of the HTTP client cancels by going away: an account switch
      // disposes the container mid-fetch and closes its client.
      test('tries no further ref once cancelled', () async {
        var cancelled = false;
        final requests = <Uri>[];
        await fetchSubtitleCues(
          httpClient: _FakeClient((request) async {
            requests.add(request.url);
            cancelled = true;
            return http.Response('missing', 404);
          }),
          nostrClient: null,
          delay: (_) async {},
          textTrackRefs: [
            'https://example.com/first.vtt',
            'https://example.com/second.vtt',
          ],
          isCancelled: () => cancelled,
        );

        expect(requests, [Uri.parse('https://example.com/first.vtt')]);
      });

      test('does not fall through to Blossom once cancelled', () async {
        var cancelled = false;
        final requests = <Uri>[];
        await fetchSubtitleCues(
          httpClient: _FakeClient((request) async {
            requests.add(request.url);
            cancelled = true;
            return http.Response('missing', 404);
          }),
          nostrClient: null,
          delay: (_) async {},
          textTrackRefs: ['https://example.com/only.vtt'],
          sha256: 'a' * 64,
          isCancelled: () => cancelled,
        );

        expect(requests, [Uri.parse('https://example.com/only.vtt')]);
      });

      test(
        'records a failure its cancellation caused at debug, not as a warning',
        () async {
          // Support still sees it in an exported log; it just does not read as
          // a subtitle outage.
          var cancelled = false;
          await LogCaptureService().clearAllLogs();

          await fetchSubtitleCues(
            httpClient: _FakeClient((request) async {
              cancelled = true;
              throw http.ClientException('Client is already closed.');
            }),
            nostrClient: null,
            delay: (_) async {},
            textTrackRefs: ['https://example.com/only.vtt'],
            isCancelled: () => cancelled,
          );

          final failures = LogCaptureService().getRecentLogs().where(
            (entry) => entry.message.contains('VTT fetch failed'),
          );
          expect(failures, isNotEmpty);
          expect(
            failures.map((entry) => entry.level),
            everyElement(LogLevel.debug),
          );
        },
      );

      test('stops polling Blossom once cancelled', () async {
        var cancelled = false;
        var requests = 0;
        await fetchSubtitleCues(
          httpClient: _FakeClient((request) async {
            requests++;
            return http.Response(
              '{"status":"processing"}',
              202,
              headers: {'retry-after': '1'},
            );
          }),
          nostrClient: null,
          delay: (_) async => cancelled = true,
          sha256: 'a' * 64,
          isCancelled: () => cancelled,
        );

        expect(requests, equals(1));
      });
    });

    group('protecting referenced tracks (#9003)', () {
      const videoHash =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      final relayRef = '39307:${'a' * 64}:subtitles:clip';

      setUpAll(() {
        registerFallbackValue(<Filter>[]);
      });

      void stubCurrentVersion(_MockNostr nostr, CurrentVersionRead read) {
        when(
          () => nostr.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
            extraRelays: any(named: 'extraRelays'),
          ),
        ).thenAnswer((_) async => read);
      }

      test(
        'does not fall back to automatic transcript when explicit refs fail '
        'and relay read completes empty',
        () async {
          final requests = <Uri>[];
          final nostr = _MockNostr();
          stubCurrentVersion(nostr, const CurrentVersionAbsent());

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((request) async {
              requests.add(request.url);
              if (request.url.path == '/$videoHash/vtt') {
                return http.Response(_vtt, 200);
              }
              return http.Response('', 404);
            }),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackRefs: [_blossomUrlOf(_editedVtt), relayRef],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.unavailable);
          expect(result.cues, isEmpty);
          expect(
            requests,
            equals([Uri.parse(_blossomUrlOf(_editedVtt))]),
            reason: 'must never fetch /$videoHash/vtt when edited refs fail',
          );
          verify(
            () => nostr.readCurrentVersion(
              kind: 39307,
              pubkey: 'a' * 64,
              dTag: 'subtitles:clip',
              extraRelays: ['wss://relay.divine.video'],
            ),
          ).called(1);
        },
      );

      for (final noRelay in [false, true]) {
        test(
          'rejects a relay read that could not finish (noRelay: $noRelay) '
          'and does not fall back to automatic transcript',
          () async {
            final requests = <Uri>[];
            final nostr = _MockNostr();
            stubCurrentVersion(nostr, CurrentVersionFailed(noRelay: noRelay));

            final result = await fetchSubtitleCues(
              httpClient: _FakeClient((request) async {
                requests.add(request.url);
                if (request.url.path == '/$videoHash/vtt') {
                  return http.Response(_vtt, 200);
                }
                return http.Response('', 503);
              }),
              nostrClient: nostr,
              delay: (_) async {},
              textTrackRefs: [_blossomUrlOf(_editedVtt), relayRef],
              sha256: videoHash,
              sourcePreference: SubtitleSourcePreference.refsFirst,
              allowAutoTranscriptFallback: false,
            );

            expect(result.status, SubtitleFetchStatus.unavailable);
            expect(result.cues, isEmpty);
            expect(requests, equals([Uri.parse(_blossomUrlOf(_editedVtt))]));
          },
        );
      }

      test(
        'does not fall back to automatic transcript or unverified embedded '
        'captions when relay read throws',
        () async {
          final requests = <Uri>[];
          final nostr = _MockNostr();
          when(
            () => nostr.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
              dTag: any(named: 'dTag'),
              extraRelays: any(named: 'extraRelays'),
            ),
          ).thenThrow(Exception('relay offline'));

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((request) async {
              requests.add(request.url);
              return http.Response(_vtt, 200);
            }),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackContent: _vtt,
            textTrackRefs: [relayRef],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.unavailable);
          expect(result.cues, isEmpty);
          expect(requests, isEmpty);
        },
      );

      test(
        'does not fall back to stale embedded content whose hash mismatches '
        'the primary Blossom ref, even when that ref serves cleanly',
        () async {
          // The ref answers with an empty track, so no read failed: only the
          // hash check can keep the older embedded captions out.
          const emptyTrack = 'WEBVTT\n\n';
          final result = await fetchSubtitleCues(
            httpClient: _FakeClient(
              (_) async => http.Response(emptyTrack, 200),
            ),
            nostrClient: null,
            delay: (_) async {},
            textTrackContent: _vtt,
            textTrackRefs: [_blossomUrlOf(emptyTrack)],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.empty);
          expect(result.cues, isEmpty);
        },
      );

      test(
        'accepts embedded content when its hash matches the primary Blossom '
        'ref and network sources fail',
        () async {
          final nostr = _MockNostr();
          stubCurrentVersion(nostr, const CurrentVersionFailed(noRelay: false));

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((_) async => http.Response('', 503)),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackContent: _editedVtt,
            textTrackRefs: [_blossomUrlOf(_editedVtt), relayRef],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.available);
          expect(result.source, SubtitleFetchSource.embedded);
          expect(result.cues.single.text, equals('edited'));
        },
      );

      test(
        'opens current embedded captions when every relay confirms the 39307 '
        'ref holds no event',
        () async {
          final nostr = _MockNostr();
          stubCurrentVersion(nostr, const CurrentVersionAbsent());

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((_) async => http.Response('', 404)),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackContent: _vtt,
            textTrackRefs: [relayRef],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.available);
          expect(result.source, SubtitleFetchSource.embedded);
          expect(result.cues.single.text, equals('hello'));
        },
      );

      test(
        'reports unavailable, not empty, when an empty track follows a ref '
        'that could not be read',
        () async {
          final nostr = _MockNostr();
          stubCurrentVersion(
            nostr,
            CurrentVersionFound(Event('a' * 64, 39307, const [], 'WEBVTT\n\n')),
          );

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((_) async => http.Response('', 503)),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackRefs: [_blossomUrlOf(_editedVtt), relayRef],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.unavailable);
          expect(result.cues, isEmpty);
        },
      );

      test(
        'loads the edited 39307 event when the HTTP ref fails and the relay '
        'read completes cleanly',
        () async {
          final nostr = _MockNostr();
          stubCurrentVersion(
            nostr,
            CurrentVersionFound(Event('a' * 64, 39307, const [], _editedVtt)),
          );

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((_) async => http.Response('', 503)),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackRefs: [_blossomUrlOf(_editedVtt), relayRef],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.available);
          expect(result.source, SubtitleFetchSource.ref);
          expect(result.ref, equals(relayRef));
          expect(result.cues.single.text, equals('edited'));
        },
      );

      test(
        'still loads the automatic transcript when the video has no explicit '
        'text-track refs',
        () async {
          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((request) async {
              if (request.url.path == '/$videoHash/vtt') {
                return http.Response(_vtt, 200);
              }
              return http.Response('', 404);
            }),
            nostrClient: null,
            delay: (_) async {},
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.available);
          expect(result.source, SubtitleFetchSource.autoTranscript);
          expect(result.ref, isNull);
          expect(result.cues.single.text, equals('hello'));
        },
      );

      test(
        'treats empty-string refs as no refs, so the automatic transcript '
        'still opens',
        () async {
          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((request) async {
              if (request.url.path == '/$videoHash/vtt') {
                return http.Response(_vtt, 200);
              }
              return http.Response('', 404);
            }),
            nostrClient: null,
            delay: (_) async {},
            textTrackRefs: const [''],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.source, SubtitleFetchSource.autoTranscript);
          expect(result.cues.single.text, equals('hello'));
        },
      );

      test(
        'keeps falling back to automatic transcript when '
        'allowAutoTranscriptFallback is true (playback)',
        () async {
          final nostr = _MockNostr();
          when(
            () => nostr.readEvents(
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

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((request) async {
              if (request.url.path == '/$videoHash/vtt') {
                return http.Response(_vtt, 200);
              }
              return http.Response('', 404);
            }),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackRefs: [_blossomUrlOf(_editedVtt), relayRef],
            sha256: videoHash,
          );

          expect(result.status, SubtitleFetchStatus.available);
          expect(result.source, SubtitleFetchSource.autoTranscript);
          expect(result.cues.single.text, equals('hello'));
        },
      );

      test(
        'playback still plays the 39307 event a partial relay read returned',
        () async {
          final nostr = _MockNostr();
          when(
            () => nostr.readEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer(
            (_) async => QueryResult(
              events: [Event('a' * 64, 39307, const [], _editedVtt)],
              endedBy: QueryEnd.settledEarly,
            ),
          );

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((request) async {
              if (request.url.path == '/$videoHash/vtt') {
                return http.Response(_vtt, 200);
              }
              return http.Response('', 404);
            }),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackRefs: [relayRef],
            sha256: videoHash,
          );

          expect(result.source, SubtitleFetchSource.ref);
          expect(result.ref, equals(relayRef));
          expect(result.cues.single.text, equals('edited'));
        },
      );

      test(
        'rejects unverified embedded textTrackContent when a non-hash HTTP '
        'text-track ref fails',
        () async {
          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((_) async => http.Response('', 503)),
            nostrClient: null,
            delay: (_) async {},
            textTrackContent: _vtt,
            textTrackRefs: const ['https://example.com/captions.vtt'],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.unavailable);
          expect(result.cues, isEmpty);
        },
      );

      test(
        'rejects unverified embedded textTrackContent for a 39307-only ref '
        'after an incomplete relay read',
        () async {
          final nostr = _MockNostr();
          stubCurrentVersion(nostr, const CurrentVersionFailed(noRelay: false));

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((_) async => http.Response('', 404)),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackContent: _vtt,
            textTrackRefs: [relayRef],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.unavailable);
          expect(result.cues, isEmpty);
        },
      );

      test(
        'does not short-circuit to unverified embedded textTrackContent when '
        'allowAutoTranscriptFallback is false with default embeddedFirst',
        () async {
          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((_) async => http.Response('', 503)),
            nostrClient: null,
            delay: (_) async {},
            textTrackContent: _vtt,
            textTrackRefs: const ['https://example.com/captions.vtt'],
            sha256: videoHash,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.unavailable);
          expect(result.cues, isEmpty);
        },
      );

      test(
        'playback omits Filter.limit and resolves multi-event 39307 reads by '
        'newest createdAt and NIP-01 lowest id on equal createdAt',
        () async {
          final nostr = _MockNostr();
          List<Filter>? capturedFilters;

          final older = Event(
            'a' * 64,
            39307,
            const [],
            _vtt,
            createdAt: 1700000100,
          );
          final rivalA = Event(
            'a' * 64,
            39307,
            const [],
            'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nrival-a\n',
            createdAt: 1700000200,
          );
          final rivalB = Event(
            'a' * 64,
            39307,
            const [],
            'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nrival-b\n',
            createdAt: 1700000200,
          );
          final expectedWinner = rivalA.id.compareTo(rivalB.id) < 0
              ? rivalA
              : rivalB;
          final expectedLoser = identical(expectedWinner, rivalA)
              ? rivalB
              : rivalA;
          final expectedText = identical(expectedWinner, rivalA)
              ? 'rival-a'
              : 'rival-b';

          when(
            () => nostr.readEvents(
              any(),
              tempRelays: any(named: 'tempRelays'),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              useCache: any(named: 'useCache'),
            ),
          ).thenAnswer((invocation) async {
            capturedFilters =
                invocation.positionalArguments.first as List<Filter>;
            // Place the higher-id rival before the lower-id winner so the
            // tie-breaker must actively compare ids rather than keep first.
            return QueryResult(
              events: [older, expectedLoser, expectedWinner],
              endedBy: QueryEnd.complete,
            );
          });

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((_) async => http.Response('', 404)),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackRefs: [relayRef],
            sha256: videoHash,
          );

          expect(capturedFilters, isNotNull);
          expect(capturedFilters!.single.limit, isNull);
          expect(capturedFilters!.single.kinds, equals([39307]));
          expect(capturedFilters!.single.authors, equals(['a' * 64]));
          expect(capturedFilters!.single.d, equals(['subtitles:clip']));
          expect(result.status, SubtitleFetchStatus.available);
          expect(result.source, SubtitleFetchSource.ref);
          expect(result.cues.single.text, equals(expectedText));
        },
      );

      test(
        'rejects unverified embedded textTrackContent when a 39307 relay '
        'event contains non-WebVTT content',
        () async {
          final nostr = _MockNostr();
          stubCurrentVersion(
            nostr,
            CurrentVersionFound(
              Event('a' * 64, 39307, const [], 'not valid vtt'),
            ),
          );

          final result = await fetchSubtitleCues(
            httpClient: _FakeClient((_) async => http.Response('', 404)),
            nostrClient: nostr,
            delay: (_) async {},
            textTrackContent: _vtt,
            textTrackRefs: [relayRef],
            sha256: videoHash,
            sourcePreference: SubtitleSourcePreference.refsFirst,
            allowAutoTranscriptFallback: false,
          );

          expect(result.status, SubtitleFetchStatus.unavailable);
          expect(result.cues, isEmpty);
        },
      );
    });
  });
}
