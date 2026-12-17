import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/src/utils/source_loader.dart';

import '../../helpers/fake_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('setSourceWithFallbacks', () {
    final logs = <String>[];

    setUp(logs.clear);

    group('Bunny canary', () {
      const path =
          '/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/720p.mp4';
      const bunny = 'https://media-bunny.divine.video$path';
      const canonical = 'https://media.divine.video$path';

      for (final code in [
        'auth_required',
        'forbidden',
        'not_found',
        'http_client_error',
        'http_server_error',
        'unknown',
        'media_processing',
      ]) {
        test('stops before canonical playback on Bunny $code', () async {
          final clips = <VideoClip>[];
          final failure = PlatformException(code: code);
          final controller = _RecordingControllerWithFailures(
            clips.add,
            failures: [failure],
          );
          addTearDown(controller.dispose);
          await expectLater(
            setSourceWithFallbacks(
              index: 0,
              controller: controller,
              sources: [bunny, canonical],
              log: logs.add,
              trimToCommonTrackEnd: true,
              applyTypedFailoverPolicy: true,
            ),
            throwsA(same(failure)),
          );
          expect(clips.map((clip) => clip.uri), [bunny]);
        });
      }

      for (final failure in [
        PlatformException(code: 'network_error'),
        PlatformException(code: 'timeout'),
        PlatformException(code: 'service_unavailable'),
        Exception('HTTP 503'),
      ]) {
        test('falls back to the same canonical asset on $failure', () async {
          final clips = <VideoClip>[];
          final recordedFailures = <String>[];
          final controller = _RecordingControllerWithFailures(
            clips.add,
            failures: [failure],
          );
          addTearDown(controller.dispose);
          final result = await setSourceWithFallbacks(
            index: 0,
            controller: controller,
            sources: [bunny, canonical],
            log: logs.add,
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
            onFailoverSourceFailure: recordedFailures.add,
          );
          expect(result, (canonical, 1));
          expect(clips.map((clip) => clip.uri), [bunny, canonical]);
          expect(recordedFailures, isEmpty);
        });
      }

      test('never sends viewer headers to Bunny', () async {
        final clips = <VideoClip>[];
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [PlatformException(code: 'service_unavailable')],
        );
        addTearDown(controller.dispose);

        await setSourceWithFallbacks(
          index: 0,
          controller: controller,
          sources: [bunny, canonical],
          log: logs.add,
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
          httpHeadersForSource: (_) => {'Authorization': 'Nostr viewer'},
        );

        expect(clips.map((clip) => clip.uri), [bunny, canonical]);
        expect(clips.first.httpHeaders, isEmpty);
        expect(clips.last.httpHeaders, {'Authorization': 'Nostr viewer'});
      });

      for (final failure in [
        PlatformException(
          code: 'COMPOSITION_ERROR',
          message: 'provider=canonical code=not_found',
          details: const {'errorCode': 'not_found'},
        ),
        Exception('HTTP 404'),
      ]) {
        test('stops before Bunny after a canonical denial: $failure', () async {
          final clips = <VideoClip>[];
          final controller = _RecordingControllerWithFailures(
            clips.add,
            failures: [failure],
          );
          addTearDown(controller.dispose);
          final hls = canonical.replaceFirst('/720p.mp4', '/hls/master.m3u8');

          await expectLater(
            setSourceWithFallbacks(
              index: 0,
              controller: controller,
              sources: [hls, bunny, canonical],
              log: logs.add,
              trimToCommonTrackEnd: true,
              applyTypedFailoverPolicy: true,
            ),
            throwsA(same(failure)),
          );
          expect(clips.map((clip) => clip.uri), [hls]);
        });
      }

      test('retains rendition fallback without a Bunny source', () async {
        final clips = <VideoClip>[];
        final hls = canonical.replaceFirst('/720p.mp4', '/hls/master.m3u8');
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [PlatformException(code: 'not_found')],
        );
        addTearDown(controller.dispose);

        final result = await setSourceWithFallbacks(
          index: 0,
          controller: controller,
          sources: [hls, canonical],
          log: logs.add,
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
        );
        expect(result, (canonical, 1));
        expect(clips.map((clip) => clip.uri), [hls, canonical]);
      });

      test('reports exhausted sources without logging pilot URLs', () async {
        final clips = <VideoClip>[];
        final lastFailure = Exception('Connection ended for $canonical');
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [
            PlatformException(code: 'network_error'),
            lastFailure,
          ],
        );
        addTearDown(controller.dispose);

        await expectLater(
          setSourceWithFallbacks(
            index: 0,
            controller: controller,
            sources: [bunny, canonical],
            log: logs.add,
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
          ),
          throwsA(same(lastFailure)),
        );

        expect(clips.map((clip) => clip.uri), [bunny, canonical]);
        expect(logs, contains(contains('Bunny canary sources exhausted')));
        expect(logs, everyElement(isNot(contains(path))));
      });

      test('still stops on Bunny HTTP 416 without falling back', () async {
        final clips = <VideoClip>[];
        final failure = PlatformException(
          code: 'COMPOSITION_ERROR',
          message: 'HTTP 416',
          details: const <String, Object?>{'errorCode': 'http_client_error'},
        );
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [failure],
        );
        addTearDown(controller.dispose);

        await expectLater(
          setSourceWithFallbacks(
            index: 0,
            controller: controller,
            sources: [bunny, canonical],
            log: logs.add,
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
          ),
          throwsA(same(failure)),
        );
        expect(clips.map((clip) => clip.uri), [bunny]);
      });
    });

    group('B2 original canary', () {
      const b2 =
          'https://media-b2.divine.video/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const canonical =
          'https://media.divine.video/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/720p.mp4';

      for (final code in [
        'forbidden',
        'http_client_error',
        'not_found',
        'http_server_error',
        'unknown',
        'decoder_error',
        'parse_error',
      ]) {
        test('does not bypass B2 $code through a canonical source', () async {
          final clips = <VideoClip>[];
          final failure = PlatformException(code: code);
          final controller = _RecordingControllerWithFailures(
            clips.add,
            failures: [failure],
          );
          addTearDown(controller.dispose);
          await expectLater(
            setSourceWithFallbacks(
              index: 0,
              controller: controller,
              sources: [b2, canonical],
              log: logs.add,
              trimToCommonTrackEnd: true,
              applyTypedFailoverPolicy: true,
            ),
            throwsA(same(failure)),
          );
          expect(clips.map((clip) => clip.uri), [b2]);
        });
      }

      for (final code in ['network_error', 'timeout', 'service_unavailable']) {
        test('falls back from a B2 $code to canonical playback', () async {
          final clips = <VideoClip>[];
          final controller = _RecordingControllerWithFailures(
            clips.add,
            failures: [PlatformException(code: code)],
          );
          addTearDown(controller.dispose);
          final result = await setSourceWithFallbacks(
            index: 0,
            controller: controller,
            sources: [b2, canonical],
            log: logs.add,
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
          );
          expect(result, (canonical, 1));
          expect(clips.map((clip) => clip.uri), [b2, canonical]);
        });
      }
      test(
        'stops on canonical policy denial after B2 is unavailable',
        () async {
          final clips = <VideoClip>[];
          final denial = PlatformException(code: 'forbidden');
          final controller = _RecordingControllerWithFailures(
            clips.add,
            failures: [
              PlatformException(code: 'service_unavailable'),
              denial,
            ],
          );
          addTearDown(controller.dispose);
          await expectLater(
            setSourceWithFallbacks(
              index: 0,
              controller: controller,
              sources: [b2, canonical, '$canonical/alternate'],
              log: logs.add,
              trimToCommonTrackEnd: true,
              applyTypedFailoverPolicy: true,
            ),
            throwsA(same(denial)),
          );
          expect(clips.map((clip) => clip.uri), [b2, canonical]);
        },
      );

      test('logs the B2 attempt and canonical fallback separately', () async {
        final clips = <VideoClip>[];
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [PlatformException(code: 'service_unavailable')],
        );
        addTearDown(controller.dispose);
        final result = await setSourceWithFallbacks(
          index: 0,
          controller: controller,
          sources: [b2, canonical],
          log: logs.add,
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
        );
        expect(result, (canonical, 1));
        expect(clips.map((clip) => clip.uri), [b2, canonical]);
        expect(logs, contains(contains('B2 canary attempt')));
        expect(logs, contains(contains('B2 canary fallback')));
      });

      test('does not label a rendition fallback as a B2 fallback', () async {
        final clips = <VideoClip>[];
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [PlatformException(code: 'not_found')],
        );
        addTearDown(controller.dispose);
        final result = await setSourceWithFallbacks(
          index: 0,
          controller: controller,
          sources: [canonical, b2],
          log: logs.add,
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
        );
        expect(result, (b2, 1));
        expect(logs, contains(contains('B2 canary attempt')));
        expect(logs, isNot(contains(contains('B2 canary fallback'))));
      });

      test(
        'fails over canonical rendition HTTP 416 to HLS on a B2 ladder',
        () async {
          final clips = <VideoClip>[];
          final recordedFailures = <String>[];
          final hls = canonical.replaceFirst('/720p.mp4', '/hls/master.m3u8');
          final raw = canonical.replaceFirst('/720p.mp4', '');
          final controller = _RecordingControllerWithFailures(
            clips.add,
            failures: [
              PlatformException(
                code: 'COMPOSITION_ERROR',
                message: 'HTTP 416',
                details: const <String, Object?>{
                  'errorCode': 'http_client_error',
                },
              ),
            ],
          );
          addTearDown(controller.dispose);

          final result = await setSourceWithFallbacks(
            index: 0,
            controller: controller,
            sources: [canonical, hls, b2, raw],
            log: logs.add,
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
            onFailoverSourceFailure: recordedFailures.add,
          );

          expect(result, (hls, 1));
          expect(clips.map((clip) => clip.uri), [canonical, hls]);
          expect(recordedFailures, [canonical]);
        },
      );

      test('still blocks failover when B2 itself returns HTTP 416', () async {
        final clips = <VideoClip>[];
        final failure = PlatformException(
          code: 'COMPOSITION_ERROR',
          message: 'HTTP 416',
          details: const <String, Object?>{'errorCode': 'http_client_error'},
        );
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [failure],
        );
        addTearDown(controller.dispose);

        await expectLater(
          setSourceWithFallbacks(
            index: 0,
            controller: controller,
            sources: [b2, canonical],
            log: logs.add,
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
          ),
          throwsA(same(failure)),
        );
        expect(clips.map((clip) => clip.uri), [b2]);
      });

      for (final message in [
        'HTTP 401',
        'HTTP 403',
        'HTTP 404',
        'HTTP 410',
        'HTTP 502',
        'HTTP 500',
      ]) {
        test('stops on an untyped B2 $message response', () async {
          final clips = <VideoClip>[];
          final failure = Exception(message);
          final controller = _RecordingControllerWithFailures(
            clips.add,
            failures: [failure],
          );
          addTearDown(controller.dispose);
          await expectLater(
            setSourceWithFallbacks(
              index: 0,
              controller: controller,
              sources: [b2, canonical],
              log: logs.add,
              trimToCommonTrackEnd: true,
              applyTypedFailoverPolicy: true,
            ),
            throwsA(same(failure)),
          );
          expect(clips.map((clip) => clip.uri), [b2]);
        });
      }
    });

    group('outer CDN original policy', () {
      const b2 =
          'https://media-b2-cdn.divine.video/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const canonical =
          'https://media.divine.video/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      for (final (code, fallsBack) in [
        ('not_found', false),
        ('http_server_error', false),
        ('service_unavailable', true),
        ('network_error', true),
      ]) {
        test(
          '$code ${fallsBack ? "permits" : "blocks"} canonical failover',
          () async {
            final clips = <VideoClip>[];
            final failure = PlatformException(code: code);
            final controller = _RecordingControllerWithFailures(
              clips.add,
              failures: [failure],
            );
            addTearDown(controller.dispose);
            final result = setSourceWithFallbacks(
              index: 0,
              controller: controller,
              sources: [b2, canonical],
              log: logs.add,
              trimToCommonTrackEnd: true,
              applyTypedFailoverPolicy: true,
            );
            if (fallsBack) {
              expect(await result, (canonical, 1));
            } else {
              await expectLater(result, throwsA(same(failure)));
            }
            expect(
              clips.map((clip) => clip.uri),
              fallsBack ? [b2, canonical] : [b2],
            );
          },
        );
      }
    });

    test('returns (source, 0) when first source succeeds', () async {
      final controller = FakeController();
      addTearDown(controller.dispose);

      final result = await setSourceWithFallbacks(
        index: 0,
        controller: controller,
        sources: ['urlA', 'urlB'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
      );

      expect(result, equals(('urlA', 0)));
      expect(controller.lastSource?.httpHeaders, isEmpty);
      // No cap requested — the package must not invent one of its own.
      expect(controller.lastSource?.end, isNull);
      expect(logs, isEmpty);
    });

    test('caps every source in the chain at maxPlaybackDuration', () async {
      final clips = <VideoClip>[];
      final controller = _RecordingControllerWithOneFailure(clips.add);
      addTearDown(controller.dispose);

      const cap = Duration(seconds: 7);
      final result = await setSourceWithFallbacks(
        index: 0,
        controller: controller,
        sources: ['optimizedUrl', 'rawUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
        maxPlaybackDuration: cap,
      );

      expect(result, equals(('rawUrl', 1)));
      expect(clips.map((clip) => clip.end), equals([cap, cap]));
    });

    test('keeps the cap on a source retried after HTTP 202', () async {
      final clips = <VideoClip>[];
      final controller = _RecordingControllerWithFailures(
        clips.add,
        failures: [Exception('CoreMediaErrorDomain error -12667 - HTTP 202')],
      );
      addTearDown(controller.dispose);

      const cap = Duration(seconds: 7);
      final result = await setSourceWithFallbacks(
        index: 0,
        controller: controller,
        sources: ['processingUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
        maxPlaybackDuration: cap,
        delay: (_) async {},
      );

      expect(result, equals(('processingUrl', 0)));
      expect(clips.map((clip) => clip.end), equals([cap, cap]));
    });

    test("forwards the caller's loop-seam choice to every source", () async {
      final controller = FakeController();
      addTearDown(controller.dispose);

      await setSourceWithFallbacks(
        index: 0,
        controller: controller,
        sources: ['urlA'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
      );

      expect(
        controller.lastSource?.trimToCommonTrackEnd,
        isTrue,
        reason:
            'The parameter is required, so this pins forwarding, not policy. '
            'That the feed itself opts in is pinned by the loop-seam policy '
            'group in infinite_video_feed_test.dart.',
      );
    });

    test('leaves every source untrimmed when the caller opts out', () async {
      final clips = <VideoClip>[];
      // One 202 first, so the assertion covers the retried clip as well as the
      // first attempt — the flag has to reach both construction sites.
      final controller = _RecordingControllerWithFailures(
        clips.add,
        failures: [Exception('CoreMediaErrorDomain error -12667 - HTTP 202')],
      );
      addTearDown(controller.dispose);

      await setSourceWithFallbacks(
        index: 0,
        controller: controller,
        sources: ['processingUrl'],
        log: logs.add,
        trimToCommonTrackEnd: false,
        applyTypedFailoverPolicy: true,
        delay: (_) async {},
      );

      expect(
        clips.map((clip) => clip.trimToCommonTrackEnd),
        equals([false, false]),
        reason:
            'A caller measuring playback against the container duration loses '
            'the tail of its axis if the clip is clamped to the shorter track.',
      );
    });

    test('passes headers for the selected source', () async {
      final controller = FakeController();
      addTearDown(controller.dispose);

      final result = await setSourceWithFallbacks(
        index: 0,
        controller: controller,
        sources: ['urlA'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
        httpHeadersForSource: (source) =>
            source == 'urlA' ? {'Authorization': 'Nostr token'} : null,
      );

      expect(result, equals(('urlA', 0)));
      expect(
        controller.lastSource?.httpHeaders,
        equals({'Authorization': 'Nostr token'}),
      );
    });

    test('returns (nextSource, 1) and logs when first source fails', () async {
      final controller = _FakeControllerWithOneFailure();
      addTearDown(controller.dispose);

      final result = await setSourceWithFallbacks(
        index: 1,
        controller: controller,
        sources: ['badUrl', 'goodUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
      );

      expect(result, equals(('goodUrl', 1)));
      expect(logs, hasLength(1));
      expect(logs.first, contains('badUrl'));
    });

    test('notifies each failed source before failover succeeds', () async {
      final controller = _FakeControllerWithOneFailure();
      addTearDown(controller.dispose);
      final failedSources = <String>[];

      final result = await setSourceWithFallbacks(
        index: 1,
        controller: controller,
        sources: ['badUrl', 'goodUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
        onSourceLoadFailure: failedSources.add,
      );

      expect(result, equals(('goodUrl', 1)));
      expect(failedSources, equals(['badUrl']));
    });

    test('fails over when Android reports NOT_READY for a source', () async {
      final clips = <VideoClip>[];
      final controller = _RecordingControllerWithFailures(
        clips.add,
        failures: [
          PlatformException(
            code: 'NOT_READY',
            message: 'setClips timed out before player reached STATE_READY',
          ),
        ],
      );
      addTearDown(controller.dispose);

      final result = await setSourceWithFallbacks(
        index: 1,
        controller: controller,
        sources: ['slowOptimizedUrl', 'rawUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
      );

      expect(result, equals(('rawUrl', 1)));
      expect(
        clips.map((clip) => clip.uri),
        equals(['slowOptimizedUrl', 'rawUrl']),
      );
      expect(logs, hasLength(1));
      expect(logs.single, contains('failedSource=slowOptimizedUrl'));
      expect(logs.single, contains('retrySource=rawUrl'));
    });

    test('fails over typed media-processing errors immediately', () async {
      final clips = <VideoClip>[];
      final controller = _RecordingControllerWithFailures(
        clips.add,
        failures: [
          PlatformException(
            code: 'PLAYER_ERROR',
            details: const <String, Object?>{'errorCode': 'media_processing'},
          ),
        ],
      );
      addTearDown(controller.dispose);

      final delays = <Duration>[];
      final result = await setSourceWithFallbacks(
        index: 2,
        controller: controller,
        sources: ['processingUrl', 'rawUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
        delay: (duration) async => delays.add(duration),
      );

      // The processing source is not the last resort, so we do not stall on it:
      // the queued fallback is preferred immediately.
      expect(result, equals(('rawUrl', 1)));
      expect(
        clips.map((clip) => clip.uri),
        equals(['processingUrl', 'rawUrl']),
      );
      expect(delays, isEmpty);
      expect(logs.where((line) => line.contains('Source processing')), isEmpty);
      expect(logs.any((line) => line.contains('retrySource=rawUrl')), isTrue);
    });

    test('retries typed media-processing error on the last source', () async {
      final clips = <VideoClip>[];
      final controller = _RecordingControllerWithFailures(
        clips.add,
        failures: [
          PlatformException(
            code: 'PLAYER_ERROR',
            details: const <String, Object?>{'errorCode': 'media_processing'},
          ),
        ],
      );
      addTearDown(controller.dispose);

      final delays = <Duration>[];
      final result = await setSourceWithFallbacks(
        index: 2,
        controller: controller,
        sources: ['processingUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
        delay: (duration) async => delays.add(duration),
      );

      expect(result, equals(('processingUrl', 0)));
      expect(clips.map((clip) => clip.uri), ['processingUrl', 'processingUrl']);
      expect(delays, [const Duration(seconds: 1)]);
      expect(logs.single, contains('Source processing'));
    });

    test('records media-processing source failure before failover', () async {
      final controller = _RecordingControllerWithFailures(
        (_) {},
        failures: [Exception('CoreMediaErrorDomain error -12667 - HTTP 202')],
      );
      addTearDown(controller.dispose);
      final recordedFailures = <String>[];

      await setSourceWithFallbacks(
        index: 2,
        controller: controller,
        sources: ['processingUrl', 'rawUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
        onFailoverSourceFailure: recordedFailures.add,
      );

      expect(recordedFailures, equals(['processingUrl']));
    });

    for (final errorCode in [
      NativePlayerErrorCode.httpClientError,
      NativePlayerErrorCode.httpServerError,
      NativePlayerErrorCode.ioError,
      NativePlayerErrorCode.parseError,
    ]) {
      test('fails over typed ${errorCode.name} failures', () async {
        final clips = <VideoClip>[];
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [
            PlatformException(
              code: 'PLAYER_ERROR',
              message: errorCode.name,
              details: <String, Object?>{
                'errorCode': switch (errorCode) {
                  NativePlayerErrorCode.httpClientError => 'http_client_error',
                  NativePlayerErrorCode.httpServerError => 'http_server_error',
                  NativePlayerErrorCode.ioError => 'io_error',
                  NativePlayerErrorCode.parseError => 'parse_error',
                  _ => throw StateError('unsupported test case'),
                },
              },
            ),
          ],
        );
        addTearDown(controller.dispose);
        final recordedFailures = <String>[];

        await setSourceWithFallbacks(
          index: 2,
          controller: controller,
          sources: ['derivedMp4', 'hlsUrl'],
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
          log: logs.add,
          onFailoverSourceFailure: recordedFailures.add,
        );

        expect(clips.map((clip) => clip.uri), equals(['derivedMp4', 'hlsUrl']));
        expect(recordedFailures, equals(['derivedMp4']));
      });
    }

    for (final errorCode in [
      NativePlayerErrorCode.networkError,
      NativePlayerErrorCode.timeout,
      NativePlayerErrorCode.decoderError,
    ]) {
      test('does not fail over typed ${errorCode.name} failures', () async {
        final clips = <VideoClip>[];
        final error = PlatformException(
          code: 'PLAYER_ERROR',
          message: errorCode.name,
          details: <String, Object?>{
            'errorCode': switch (errorCode) {
              NativePlayerErrorCode.networkError => 'network_error',
              NativePlayerErrorCode.timeout => 'timeout',
              NativePlayerErrorCode.decoderError => 'decoder_error',
              _ => throw StateError('unsupported test case'),
            },
          },
        );
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [error],
        );
        addTearDown(controller.dispose);

        await expectLater(
          () => setSourceWithFallbacks(
            index: 2,
            controller: controller,
            sources: ['derivedMp4', 'hlsUrl'],
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
            log: logs.add,
          ),
          throwsA(same(error)),
        );

        expect(clips.map((clip) => clip.uri), equals(['derivedMp4']));
        expect(logs.single, contains('Source failed without failover'));
      });
    }

    test('allows non-feed callers to retain typed source fallback', () async {
      final clips = <VideoClip>[];
      final controller = _RecordingControllerWithFailures(
        clips.add,
        failures: [
          PlatformException(
            code: 'PLAYER_ERROR',
            details: const <String, Object?>{'errorCode': 'decoder_error'},
          ),
        ],
      );
      addTearDown(controller.dispose);

      final result = await setSourceWithFallbacks(
        index: 2,
        controller: controller,
        sources: ['derivedMp4', 'hlsUrl'],
        trimToCommonTrackEnd: true,
        log: logs.add,
        applyTypedFailoverPolicy: false,
      );

      expect(result, equals(('hlsUrl', 1)));
      expect(clips.map((clip) => clip.uri), equals(['derivedMp4', 'hlsUrl']));
    });

    test('uses source headers when retrying after HTTP 202', () async {
      final clips = <VideoClip>[];
      final controller = _RecordingControllerWithFailures(
        clips.add,
        failures: [Exception('CoreMediaErrorDomain error -12667 - HTTP 202')],
      );
      addTearDown(controller.dispose);

      const headers = {'Authorization': 'Nostr token'};
      final result = await setSourceWithFallbacks(
        index: 2,
        controller: controller,
        sources: ['processingUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
        httpHeadersForSource: (_) => headers,
        delay: (_) async {},
      );

      expect(result, equals(('processingUrl', 0)));
      expect(clips, hasLength(2));
      expect(clips[0].httpHeaders, equals(headers));
      expect(clips[1].httpHeaders, equals(headers));
    });

    test(
      'retries the last source across the HTTP 202 budget then gives up',
      () async {
        final clips = <VideoClip>[];
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: List<Exception>.filled(
            6,
            Exception('CoreMediaErrorDomain error -12667 - HTTP 202'),
          ),
        );
        addTearDown(controller.dispose);

        await expectLater(
          () => setSourceWithFallbacks(
            index: 2,
            controller: controller,
            sources: ['processingUrl'],
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
            log: logs.add,
            delay: (_) async {},
          ),
          throwsA(isA<Exception>()),
        );

        // The last source is the only resort, so it is retried across the full
        // 202 budget (initial attempt + 5 delayed retries) before giving up.
        expect(
          clips.map((clip) => clip.uri),
          equals(List<String>.filled(6, 'processingUrl')),
        );
        expect(
          logs.where((line) => line.contains('Source processing')),
          hasLength(5),
        );
        expect(logs.any((line) => line.contains('All sources failed')), isTrue);
      },
    );

    test(
      'applies the same headers to every source in the fallover chain',
      () async {
        final clips = <VideoClip>[];
        final controller = _RecordingControllerWithOneFailure(clips.add);
        addTearDown(controller.dispose);

        const headers = {'Authorization': 'Nostr token'};
        final result = await setSourceWithFallbacks(
          index: 0,
          controller: controller,
          sources: ['optimizedUrl', 'hlsUrl'],
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
          log: logs.add,
          // Mirrors _httpHeadersByIndex: one hash-bound header set returned for
          // every resolved source, so the fallback authenticates too.
          httpHeadersForSource: (_) => headers,
        );

        expect(result, equals(('hlsUrl', 1)));
        expect(clips, hasLength(2));
        expect(clips[0].uri, 'optimizedUrl');
        expect(clips[0].httpHeaders, equals(headers));
        expect(clips[1].uri, 'hlsUrl');
        expect(clips[1].httpHeaders, equals(headers));
      },
    );

    test(
      'keeps auth terminal when typed failover policy is disabled',
      () async {
        final clips = <VideoClip>[];
        final authError = PlatformException(
          code: 'COMPOSITION_ERROR',
          message: 'NSURLErrorDomain error -1013',
          details: const <String, Object?>{'errorCode': 'auth_required'},
        );
        final controller = _RecordingControllerWithFailures(
          clips.add,
          failures: [authError],
        );
        addTearDown(controller.dispose);

        await expectLater(
          () => setSourceWithFallbacks(
            index: 0,
            controller: controller,
            sources: ['optimizedUrl', 'hlsUrl'],
            trimToCommonTrackEnd: true,
            log: logs.add,
            applyTypedFailoverPolicy: false,
          ),
          throwsA(same(authError)),
        );

        expect(clips.map((clip) => clip.uri), equals(['optimizedUrl']));
        expect(logs, hasLength(1));
        expect(logs.single, contains('Source failed without failover'));
        expect(
          logs.single,
          contains('code=NativePlayerErrorCode.authRequired'),
        );
      },
    );

    test(
      'preserves the original stack trace for non-failover errors',
      () async {
        final error = PlatformException(
          code: 'PLAYER_ERROR',
          details: const <String, Object?>{'errorCode': 'network_error'},
        );
        final originalStackTrace = StackTrace.current;
        final controller = _StackTraceController(
          error: error,
          stackTrace: originalStackTrace,
        );
        addTearDown(controller.dispose);

        Object? caughtError;
        StackTrace? caughtStackTrace;
        try {
          await setSourceWithFallbacks(
            index: 0,
            controller: controller,
            sources: ['optimizedUrl', 'hlsUrl'],
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
            log: logs.add,
          );
        } on Object catch (error, stackTrace) {
          caughtError = error;
          caughtStackTrace = stackTrace;
        }

        expect(caughtError, same(error));
        expect(
          caughtStackTrace.toString(),
          equals(originalStackTrace.toString()),
        );
      },
    );

    test('uses headers returned for the successful failover source', () async {
      final clips = <VideoClip>[];
      final controller = _RecordingControllerWithOneFailure(clips.add);
      addTearDown(controller.dispose);

      const headers = {'Authorization': 'Nostr token'};
      final result = await setSourceWithFallbacks(
        index: 0,
        controller: controller,
        sources: ['anonymousUrl', 'authedUrl'],
        trimToCommonTrackEnd: true,
        applyTypedFailoverPolicy: true,
        log: logs.add,
        httpHeadersForSource: (source) =>
            source == 'authedUrl' ? headers : null,
      );

      expect(result, equals(('authedUrl', 1)));
      expect(clips, hasLength(2));
      expect(clips[0].uri, 'anonymousUrl');
      expect(clips[0].httpHeaders, isEmpty);
      expect(clips[1].uri, 'authedUrl');
      expect(clips[1].httpHeaders, equals(headers));
    });

    test('aborts stale fallback without logging all sources failed', () async {
      var isCurrent = true;
      final controller = _DisposedDuringFallbackController(
        onDisposedFallback: () => isCurrent = false,
      );
      addTearDown(controller.dispose);

      await expectLater(
        () => setSourceWithFallbacks(
          index: 0,
          controller: controller,
          sources: ['derivedMp4', 'hls', 'raw'],
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
          log: logs.add,
          isLoadCurrent: () => isCurrent,
        ),
        throwsA(isA<SourceLoadAborted>()),
      );

      expect(controller.attempts, equals(2));
      expect(logs, hasLength(1));
      expect(logs.single, contains('failedSource=derivedMp4'));
      expect(logs.single, contains('retrySource=hls'));
      expect(logs.any((line) => line.contains('All sources failed')), isFalse);
    });

    test(
      'aborts when the controller goes stale after a source opens',
      () async {
        var isCurrent = true;
        final controller = _StaleAfterSuccessController(
          onOpened: () => isCurrent = false,
        );
        addTearDown(controller.dispose);

        await expectLater(
          () => setSourceWithFallbacks(
            index: 3,
            controller: controller,
            sources: ['derivedMp4', 'hls', 'raw'],
            trimToCommonTrackEnd: true,
            applyTypedFailoverPolicy: true,
            log: logs.add,
            isLoadCurrent: () => isCurrent,
          ),
          throwsA(
            isA<SourceLoadAborted>()
                .having((e) => e.index, 'index', 3)
                .having((e) => e.source, 'source', 'derivedMp4')
                .having(
                  (e) => e.toString(),
                  'message',
                  contains(
                    'Source load aborted for stale controller index 3 '
                    'source=derivedMp4',
                  ),
                ),
          ),
        );

        // Only the first source is attempted; the post-open staleness check
        // aborts before returning a record or trying any fallback.
        expect(controller.attempts, equals(1));
        expect(logs, isEmpty);
      },
    );

    test('rethrows when all sources fail', () async {
      final controller = FakeController()
        ..setSourceError = Exception('always fails');
      addTearDown(controller.dispose);

      await expectLater(
        () => setSourceWithFallbacks(
          index: 0,
          controller: controller,
          sources: ['url1', 'url2'],
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
          log: logs.add,
        ),
        throwsA(isA<Exception>()),
      );
    });

    test('throws StateError when sources list is empty', () async {
      final controller = FakeController();
      addTearDown(controller.dispose);

      await expectLater(
        () => setSourceWithFallbacks(
          index: 0,
          controller: controller,
          sources: [],
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
          log: logs.add,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test(
      'returns single source when only one provided and it succeeds',
      () async {
        final controller = FakeController();
        addTearDown(controller.dispose);

        final result = await setSourceWithFallbacks(
          index: 5,
          controller: controller,
          sources: ['onlyUrl'],
          trimToCommonTrackEnd: true,
          applyTypedFailoverPolicy: true,
          log: logs.add,
        );

        expect(result, equals(('onlyUrl', 0)));
      },
    );
  });
}

/// A [FakeController] that fails only on the first [setSource] call.
class _FakeControllerWithOneFailure extends FakeController {
  var _failed = false;

  @override
  Future<void> setSource(VideoClip clip) async {
    if (!_failed) {
      _failed = true;
      throw Exception('first source error');
    }
  }
}

/// A [FakeController] that records every clip and fails only on the first
/// [setSource] call, so a fallover chain can be asserted clip-by-clip.
class _RecordingControllerWithOneFailure extends FakeController {
  _RecordingControllerWithOneFailure(this._record);

  final void Function(VideoClip) _record;
  var _failed = false;

  @override
  Future<void> setSource(VideoClip clip) async {
    _record(clip);
    if (!_failed) {
      _failed = true;
      throw Exception('first source error');
    }
  }
}

class _RecordingControllerWithFailures extends FakeController {
  _RecordingControllerWithFailures(this._record, {required this.failures});

  final void Function(VideoClip) _record;
  final List<Exception> failures;
  int attempts = 0;

  @override
  Future<void> setSource(VideoClip clip) async {
    _record(clip);
    if (attempts < failures.length) {
      throw failures[attempts++];
    }
    attempts++;
  }
}

class _StackTraceController extends FakeController {
  _StackTraceController({required this.error, required this.stackTrace});

  final Object error;
  final StackTrace stackTrace;

  @override
  Future<void> setSource(VideoClip clip) async {
    Error.throwWithStackTrace(error, stackTrace);
  }
}

class _DisposedDuringFallbackController extends FakeController {
  _DisposedDuringFallbackController({required this.onDisposedFallback});

  final VoidCallback onDisposedFallback;
  int attempts = 0;

  @override
  Future<void> setSource(VideoClip clip) async {
    attempts++;
    if (attempts == 1) {
      throw Exception('first source error');
    }

    onDisposedFallback();
    throw StateError('Controller has been disposed.');
  }
}

/// A [FakeController] whose first [setSource] succeeds but marks the load
/// stale (e.g. the feed window scrolled past) before the caller can register
/// the opened source.
class _StaleAfterSuccessController extends FakeController {
  _StaleAfterSuccessController({required this.onOpened});

  final VoidCallback onOpened;
  int attempts = 0;

  @override
  Future<void> setSource(VideoClip clip) async {
    attempts++;
    onOpened();
  }
}
