// ABOUTME: Unit tests for building and resolving render audio tracks.
// ABOUTME: Covers timing, diagnostics, fail-on-unavailable, and empty fallback.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:models/models.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/services/video_editor/render_audio_fetcher.dart';
import 'package:openvine/services/video_editor/video_editor_audio_ducking.dart';
import 'package:openvine/services/video_editor/video_editor_audio_render.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show AudioLevelEnvelope, VideoSpeedRamp, VideoSpeedRampPoint;
import 'package:unified_logger/unified_logger.dart';

const _missingUrl = 'https://example.com/missing';

/// A fetcher whose every network request answers 404, standing in for a
/// sound whose blob is gone. No retries, so the test does not wait on the
/// backoff ladder.
RenderAudioFetcher _missingBlobFetcher(Directory tempDir) => RenderAudioFetcher(
  clientFactory: () =>
      MockClient((request) async => http.Response('gone', 404)),
  tempDirectory: tempDir,
  baseDelay: Duration.zero,
);

/// A fetcher that serves a small WAV body for every request.
RenderAudioFetcher _servingFetcher(Directory tempDir) => RenderAudioFetcher(
  clientFactory: () => MockClient(
    (request) async => http.Response.bytes(
      [...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WAVE'.codeUnits, 1, 2, 3, 4],
      200,
    ),
  ),
  tempDirectory: tempDir,
  baseDelay: Duration.zero,
);

AudioTrack _fileTrack({
  required String id,
  required String path,
  Duration startTime = const Duration(seconds: 1),
  Duration endTime = const Duration(seconds: 4),
  Duration audioStartTime = const Duration(milliseconds: 250),
  Duration audioEndTime = const Duration(seconds: 3),
  double volume = 0.5,
  bool loop = true,
}) {
  return AudioTrack(
    id: id,
    title: id,
    subtitle: 'test',
    duration: const Duration(seconds: 3),
    audio: EditorAudio.file(File(path)),
    startTime: startTime,
    endTime: endTime,
    audioStartTime: audioStartTime,
    audioEndTime: audioEndTime,
    volume: volume,
    loop: loop,
  );
}

AudioTrack _networkTrack(String id, {String url = _missingUrl}) {
  return AudioTrack(
    id: id,
    title: id,
    subtitle: 'test',
    duration: const Duration(seconds: 3),
    audio: EditorAudio.network(url),
    startTime: Duration.zero,
    endTime: const Duration(seconds: 3),
  );
}

void main() {
  late LogCaptureService capture;
  late Directory tempDir;

  setUp(() async {
    capture = LogCaptureService();
    await capture.clearAllLogs();
    tempDir = Directory.systemTemp.createTempSync('audio_render_test');
  });

  tearDown(() async {
    await capture.clearAllLogs();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  group('buildRenderAudioTracks', () {
    AudioEvent sound({
      Duration startOffset = Duration.zero,
      Duration startTime = Duration.zero,
      Duration? endTime,
    }) => AudioEvent(
      id: 'selected-sound',
      pubkey: 'a' * 64,
      createdAt: 1735689600,
      url: '/tmp/selected-sound.mp3',
      duration: 30,
      startOffset: startOffset,
      startTime: startTime,
      endTime: endTime,
    );

    test('recorder-selected sound starts at composition zero while preserving '
        'the chosen source offset', () {
      final tracks = buildRenderAudioTracks(
        metaTracks: null,
        selectedSound: sound(
          startOffset: const Duration(seconds: 12),
          startTime: const Duration(milliseconds: 1300),
          endTime: const Duration(seconds: 20),
        ),
        logName: 'recorder-render',
      );

      expect(tracks, hasLength(1));
      expect(tracks.single.startTime, Duration.zero);
      expect(tracks.single.endTime, const Duration(seconds: 30));
      expect(tracks.single.audioStartTime, const Duration(seconds: 12));
      final log = capture.getRecentLogs(limit: 1).single;
      expect(log.name, 'recorder-render');
      expect(log.level, LogLevel.warning);
      expect(log.message, contains('Prepared selected-sound fallback'));
      expect(
        log.message,
        contains('composition=[0ms, 30000ms], source=[12000ms, unbounded]'),
      );
    });

    test('an emptied timeline leaves the recorder-selected sound out', () {
      final tracks = buildRenderAudioTracks(
        metaTracks: const [],
        selectedSound: sound(),
        logName: 'emptied-timeline-render',
      );

      expect(tracks, isEmpty);
    });

    test('timeline timing wins over the recorder-selected fallback', () {
      final tracks = buildRenderAudioTracks(
        metaTracks: [
          sound(
            startTime: const Duration(milliseconds: 1300),
            endTime: const Duration(seconds: 20),
          ),
        ],
        selectedSound: sound(startOffset: const Duration(seconds: 12)),
        logName: 'timeline-render',
      );

      expect(tracks, hasLength(1));
      expect(tracks.single.startTime, const Duration(milliseconds: 1300));
      expect(tracks.single.endTime, const Duration(seconds: 20));
      expect(tracks.single.audioStartTime, Duration.zero);
      final log = capture.getRecentLogs(limit: 1).single;
      expect(log.name, 'timeline-render');
      expect(log.level, LogLevel.warning);
      expect(log.message, contains('Prepared timeline'));
      expect(
        log.message,
        contains('composition=[1300ms, 20000ms], source=[0ms, unbounded]'),
      );
    });
  });

  group('resolveRenderAudioTracks', () {
    test('returns an empty list for empty input', () async {
      final result = await resolveRenderAudioTracks(
        const <AudioTrack>[],
        logName: 'test',
      );

      expect(result, isEmpty);
    });

    test(
      'resolves a file-backed track to a VideoAudioTrack preserving timing, '
      'volume, and loop',
      () async {
        final result = await resolveRenderAudioTracks(
          [_fileTrack(id: 'a', path: '/tmp/a.mp3')],
          logName: 'test',
        );

        expect(result, hasLength(1));
        final track = result.single;
        expect(track.path, equals('/tmp/a.mp3'));
        expect(track.startTime, equals(const Duration(seconds: 1)));
        expect(track.endTime, equals(const Duration(seconds: 4)));
        expect(
          track.audioStartTime,
          equals(const Duration(milliseconds: 250)),
        );
        expect(track.audioEndTime, equals(const Duration(seconds: 3)));
        expect(track.volume, equals(0.5));
        expect(track.loop, isTrue);
      },
    );

    test(
      'fails the render when a sound cannot be fetched instead of shipping '
      'the video without it',
      () async {
        await expectLater(
          resolveRenderAudioTracks(
            [
              _fileTrack(id: 'good', path: '/tmp/good.mp3'),
              _networkTrack('bad'),
            ],
            logName: 'test',
            fetcher: _missingBlobFetcher(tempDir),
          ),
          throwsA(
            isA<VideoRenderFailedException>()
                .having(
                  (e) => e.reason,
                  'reason',
                  VideoRenderFailureReason.audioUnavailable,
                )
                .having(
                  (e) => e.cause,
                  'cause',
                  isA<RenderAudioFetchException>(),
                ),
          ),
        );
      },
    );

    test(
      'reports every materialized sound file for cleanup',
      () async {
        final tempFilePaths = <String>[];
        final result = await resolveRenderAudioTracks(
          [
            _networkTrack('song', url: 'https://example.com/song'),
            _fileTrack(id: 'local', path: '/tmp/local.mp3'),
          ],
          logName: 'test',
          fetcher: _servingFetcher(tempDir),
          tempFilePaths: tempFilePaths,
        );

        expect(result, hasLength(2));
        expect(result.first.path, endsWith('.wav'));
        expect(File(result.first.path).existsSync(), isTrue);
        expect(
          tempFilePaths,
          [result.first.path],
          reason: 'the static file belongs to the caller',
        );
      },
    );

    test('reports an in-memory sound file for cleanup', () async {
      final tempFilePaths = <String>[];
      final result = await resolveRenderAudioTracks(
        [
          AudioTrack(
            id: 'memory',
            title: 'memory',
            subtitle: 'test',
            duration: const Duration(seconds: 3),
            audio: EditorAudio.memory(Uint8List.fromList([1, 2, 3, 4])),
            startTime: Duration.zero,
            endTime: const Duration(seconds: 3),
          ),
        ],
        logName: 'test',
        tempFilePaths: tempFilePaths,
      );
      addTearDown(() {
        final file = File(result.single.path);
        if (file.existsSync()) file.deleteSync();
      });

      expect(tempFilePaths, [result.single.path]);
    });

    test(
      'clamps a track window that outlasts the video to the video duration',
      () async {
        // A full-length song (endTime 4s) muxed onto a ~1s stop-motion video
        // must not outlast the video track, or iOS freezes the last frame.
        final result = await resolveRenderAudioTracks(
          [
            _fileTrack(
              id: 'song',
              path: '/tmp/song.mp3',
              startTime: Duration.zero,
            ),
          ],
          logName: 'test',
          videoDuration: const Duration(seconds: 1),
        );

        expect(result.single.startTime, equals(Duration.zero));
        expect(result.single.endTime, equals(const Duration(seconds: 1)));
      },
    );

    test('keeps source offset separate from composition placement for a short '
        'stop-motion render', () async {
      final built = buildRenderAudioTracks(
        metaTracks: null,
        selectedSound: AudioEvent(
          id: 'stop-motion-sound',
          pubkey: 'b' * 64,
          createdAt: 1735689600,
          url: '/tmp/stop-motion-sound.mp3',
          duration: 30,
          startOffset: const Duration(seconds: 12),
        ),
        logName: 'test',
      );

      final result = await resolveRenderAudioTracks(
        built,
        logName: 'test',
        videoDuration: const Duration(milliseconds: 1400),
      );

      expect(result, hasLength(1));
      expect(result.single.startTime, Duration.zero);
      expect(result.single.endTime, const Duration(milliseconds: 1400));
      expect(result.single.audioStartTime, const Duration(seconds: 12));
    });

    test(
      'captures resolved timing without exposing the local source path',
      () async {
        await resolveRenderAudioTracks(
          [
            _fileTrack(
              id: 'diagnostic-track',
              path: '/private/user-name/selected-sound.mp3',
              startTime: Duration.zero,
              endTime: const Duration(seconds: 30),
              audioStartTime: const Duration(seconds: 12),
              audioEndTime: const Duration(seconds: 20),
            ),
          ],
          logName: 'test-audio-render',
          videoDuration: const Duration(milliseconds: 1400),
        );

        final log = capture.getRecentLogs(limit: 1).single;
        expect(log.name, 'test-audio-render');
        expect(log.level, LogLevel.warning);
        expect(log.category, LogCategory.video);
        expect(
          log.message,
          contains(
            'composition=[0ms, 1400ms], source=[12000ms, 20000ms], '
            'fade=[0ms, 0ms], speed=1.0, videoDuration=1400ms',
          ),
        );
        expect(log.message, isNot(contains('/private/user-name')));
      },
    );

    test('leaves a track shorter than the video untouched', () async {
      final result = await resolveRenderAudioTracks(
        [
          _fileTrack(
            id: 'short',
            path: '/tmp/short.mp3',
            endTime: const Duration(seconds: 2),
          ),
        ],
        logName: 'test',
        videoDuration: const Duration(seconds: 6),
      );

      expect(result.single.startTime, equals(const Duration(seconds: 1)));
      expect(result.single.endTime, equals(const Duration(seconds: 2)));
    });

    group('equalizer', () {
      test(
        "takes each track's equalizer from the timeline event with its id",
        () async {
          final result = await resolveRenderAudioTracks(
            [
              _fileTrack(id: 'eq', path: '/tmp/eq.mp3'),
              _fileTrack(id: 'plain', path: '/tmp/plain.mp3'),
            ],
            logName: 'test',
            audioEvents: [
              AudioEvent(id: 'plain', pubkey: 'pubkey', createdAt: 0),
              AudioEvent(
                id: 'eq',
                pubkey: 'pubkey',
                createdAt: 0,
                equalizer: const EqualizerSettings([
                  0,
                  -6,
                  0,
                  4,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                ]),
              ),
            ],
          );

          expect(
            result[0].equalizer?.bands.map((band) => band.gain),
            [0, -6, 0, 4, 0, 0, 0, 0, 0, 0],
          );
          expect(result[1].equalizer, isNull);
        },
      );
    });

    group('fade', () {
      AudioEvent event(String id, {Duration fadeIn = .zero, Duration? out}) =>
          AudioEvent(
            id: id,
            pubkey: 'pubkey',
            createdAt: 0,
            fadeInDuration: fadeIn,
            fadeOutDuration: out ?? Duration.zero,
          );

      test(
        "takes each track's fade from the timeline event with its id",
        () async {
          final result = await resolveRenderAudioTracks(
            [
              _fileTrack(id: 'faded', path: '/tmp/faded.mp3'),
              _fileTrack(id: 'plain', path: '/tmp/plain.mp3'),
            ],
            logName: 'test',
            audioEvents: [
              event('plain'),
              event(
                'faded',
                fadeIn: const Duration(milliseconds: 500),
                out: const Duration(seconds: 1),
              ),
            ],
          );

          expect(
            result[0].fadeInDuration,
            equals(const Duration(milliseconds: 500)),
          );
          expect(result[0].fadeOutDuration, equals(const Duration(seconds: 1)));
          expect(result[1].fadeInDuration, equals(Duration.zero));
          expect(result[1].fadeOutDuration, equals(Duration.zero));
        },
      );

      test('a track with no timeline event plays without a fade', () async {
        final result = await resolveRenderAudioTracks(
          [_fileTrack(id: 'selected-sound', path: '/tmp/sound.mp3')],
          logName: 'test',
          audioEvents: [event('other', fadeIn: const Duration(seconds: 1))],
        );

        expect(result.single.fadeInDuration, equals(Duration.zero));
        expect(result.single.fadeOutDuration, equals(Duration.zero));
      });
    });

    group('ducking', () {
      test('lowers a ducking track wherever the voice-over talks', () async {
        final ducking = VideoEditorAudioDucking(
          // Talks from 1 s to 2 s.
          measure: (tracks, {videoDuration}) async => AudioLevelEnvelope(
            Float32List(300)..fillRange(100, 200, 0.5),
            levelsPerSecond: 100,
          ),
        );
        const voiceId = '${AudioEvent.voiceOverIdPrefix}_1';

        final result = await resolveRenderAudioTracks(
          [
            _fileTrack(id: 'music', path: '/tmp/music.mp3'),
            _fileTrack(id: voiceId, path: '/tmp/voice.m4a'),
          ],
          logName: 'test',
          ducking: ducking,
          audioEvents: [
            AudioEvent(
              id: 'music',
              pubkey: 'pubkey',
              createdAt: 0,
              ducksUnderVoiceOver: true,
              duckingVolume: 0.2,
            ),
            AudioEvent(
              id: voiceId,
              pubkey: 'pubkey',
              createdAt: 0,
              url: '/tmp/voice.m4a',
            ),
          ],
        );

        final curve = result[0].volumeCurve!;
        expect(curve.volumeAt(const Duration(milliseconds: 1500)), 0.2);
        expect(curve.volumeAt(const Duration(seconds: 3)), 1);
        expect(result[1].volumeCurve, isNull);
      });
    });

    group('playbackSpeed', () {
      test(
        "takes each track's speed from the timeline event with its id and "
        'keeps its source offset in the source',
        () async {
          final result = await resolveRenderAudioTracks(
            [
              _fileTrack(id: 'fast', path: '/tmp/fast.mp3'),
              _fileTrack(id: 'plain', path: '/tmp/plain.mp3'),
            ],
            logName: 'test',
            audioEvents: [
              AudioEvent(id: 'plain', pubkey: 'pubkey', createdAt: 0),
              AudioEvent(
                id: 'fast',
                pubkey: 'pubkey',
                createdAt: 0,
                playbackSpeed: 2,
              ),
            ],
          );

          expect(result[0].playbackSpeed, equals(2.0));
          expect(
            result[0].audioStartTime,
            equals(const Duration(milliseconds: 250)),
          );
          expect(result[0].startTime, equals(const Duration(seconds: 1)));
          expect(result[1].playbackSpeed, equals(1.0));
        },
      );

      test('a track with no timeline event plays at normal speed', () async {
        final result = await resolveRenderAudioTracks(
          [_fileTrack(id: 'selected-sound', path: '/tmp/sound.mp3')],
          logName: 'test',
          audioEvents: [
            AudioEvent(
              id: 'other',
              pubkey: 'pubkey',
              createdAt: 0,
              playbackSpeed: 3,
            ),
          ],
        );

        expect(result.single.playbackSpeed, equals(1.0));
      });

      test(
        'hands over a ramp over exactly the stretch of the sound its window '
        'plays',
        () async {
          const ramp = VideoSpeedRamp([
            VideoSpeedRampPoint(position: 0, speed: 2),
            VideoSpeedRampPoint(position: 1, speed: 0.5),
          ]);
          final sound = AudioEvent(
            id: 'ramped',
            pubkey: 'pubkey',
            createdAt: 0,
            startOffset: const Duration(milliseconds: 250),
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 4),
          ).withSpeedRamp(ramp);

          final result = await resolveRenderAudioTracks(
            [_fileTrack(id: 'ramped', path: '/tmp/ramped.mp3')],
            logName: 'test',
            audioEvents: [sound],
          );

          final track = result.single;
          expect(track.speedRamp, equals(ramp));
          expect(track.playbackSpeed, equals(1.0));
          expect(
            track.audioStartTime,
            equals(const Duration(milliseconds: 250)),
          );
          expect(
            track.audioEndTime,
            equals(
              const Duration(milliseconds: 250) + sound.playedSourceSpan!,
            ),
          );
          // The ramp plays that stretch in the window's three seconds.
          expect(
            ramp
                .outputDuration(track.audioEndTime! - track.audioStartTime!)
                .inMilliseconds,
            closeTo(3000, 1),
          );
        },
      );
    });
  });

  group('renderAudioSources', () {
    AudioTrack assetTrack(String path) => AudioTrack(
      id: path,
      title: path,
      subtitle: 'test',
      duration: const Duration(seconds: 3),
      audio: EditorAudio.asset(path),
      startTime: Duration.zero,
      endTime: const Duration(seconds: 3),
    );

    test('names a local file by its path and a library sound by its URL', () {
      final sources = renderAudioSources([
        _fileTrack(id: 'voice', path: '/documents/voice.m4a'),
        _networkTrack('library', url: 'https://example.com/sound.mp3'),
      ]);

      expect(sources, const [
        C2paEditSource(
          path: '/documents/voice.m4a',
          kind: C2paSourceKind.audio,
        ),
        C2paEditSource(
          path: 'https://example.com/sound.mp3',
          kind: C2paSourceKind.audio,
        ),
      ]);
    });

    test('names a bundled sound by its asset path', () {
      final sources = renderAudioSources([assetTrack('assets/sounds/pop.mp3')]);

      expect(sources, const [
        C2paEditSource(
          path: 'assets/sounds/pop.mp3',
          kind: C2paSourceKind.audio,
        ),
      ]);
    });

    test('names nothing when the render has no sound tracks', () {
      expect(renderAudioSources(const []), isEmpty);
    });
  });

  group('clampAudioWindowToVideo', () {
    test('returns the window unchanged when videoDuration is null', () {
      final result = clampAudioWindowToVideo(
        startTime: const Duration(seconds: 1),
        endTime: const Duration(seconds: 9),
        videoDuration: null,
      );

      expect(result?.startTime, equals(const Duration(seconds: 1)));
      expect(result?.endTime, equals(const Duration(seconds: 9)));
    });

    test('leaves a null endTime null (means "play to end of video")', () {
      final result = clampAudioWindowToVideo(
        startTime: Duration.zero,
        endTime: null,
        videoDuration: const Duration(seconds: 1),
      );

      expect(result, isNotNull);
      expect(result?.endTime, isNull);
    });

    test('drops a track whose whole window starts past the video', () {
      // Clamping both ends would collapse this to a zero-length
      // [1s, 1s] window, which VideoAudioTrack asserts against.
      final result = clampAudioWindowToVideo(
        startTime: const Duration(seconds: 5),
        endTime: const Duration(seconds: 9),
        videoDuration: const Duration(seconds: 1),
      );

      expect(result, isNull);
    });

    test('drops a track starting exactly at the video end', () {
      final result = clampAudioWindowToVideo(
        startTime: const Duration(seconds: 1),
        endTime: const Duration(seconds: 9),
        videoDuration: const Duration(seconds: 1),
      );

      expect(result, isNull);
    });

    test('keeps a window that still has video left to play over', () {
      final result = clampAudioWindowToVideo(
        startTime: const Duration(milliseconds: 500),
        endTime: const Duration(seconds: 9),
        videoDuration: const Duration(seconds: 1),
      );

      expect(result?.startTime, equals(const Duration(milliseconds: 500)));
      expect(result?.endTime, equals(const Duration(seconds: 1)));
    });
  });
}
