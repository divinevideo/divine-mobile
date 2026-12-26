// ABOUTME: Tests for AudioClipPlayer clipped audio playback wrapper
// ABOUTME: Validates setClip, playback controls, completionStream, dispose

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sound_service/sound_service.dart';

class _MockAudioPlayer extends Mock implements AudioPlayer {}

class _MockRemoteAudioCache extends Mock implements RemoteAudioCache {}

class _MockHttpClient extends Mock implements HttpClient {}

class _MockHttpClientRequest extends Mock implements HttpClientRequest {}

class _FakeAudioSource extends Fake implements AudioSource {}

class _FakeHttpHeaders extends Fake implements HttpHeaders {
  @override
  String? value(String name) => null;
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpClientResponse(this._bytes);

  final List<int> _bytes;

  @override
  int get statusCode => HttpStatus.ok;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(_bytes).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeAudioSource());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  group(AudioClipPlayer, () {
    late AudioClipPlayer player;
    late _MockAudioPlayer mockAudioPlayer;

    setUp(() {
      mockAudioPlayer = _MockAudioPlayer();

      when(() => mockAudioPlayer.playing).thenReturn(false);
      when(
        () => mockAudioPlayer.playerStateStream,
      ).thenAnswer((_) => const Stream<PlayerState>.empty());
      when(
        () => mockAudioPlayer.setAudioSource(any()),
      ).thenAnswer((_) async => const Duration(seconds: 10));
      when(() => mockAudioPlayer.play()).thenAnswer((_) async {});
      when(() => mockAudioPlayer.pause()).thenAnswer((_) async {});
      when(() => mockAudioPlayer.stop()).thenAnswer((_) async {});
      when(() => mockAudioPlayer.seek(any())).thenAnswer((_) async {});
      when(() => mockAudioPlayer.dispose()).thenAnswer((_) async {});

      player = AudioClipPlayer(audioPlayer: mockAudioPlayer);
    });

    tearDown(() async {
      await player.dispose();
    });

    group('isPlaying', () {
      test('returns false when not playing', () {
        when(() => mockAudioPlayer.playing).thenReturn(false);

        expect(player.isPlaying, isFalse);
      });

      test('returns true when playing', () {
        when(() => mockAudioPlayer.playing).thenReturn(true);

        expect(player.isPlaying, isTrue);
      });
    });

    group('completionStream', () {
      test('emits when processing state is completed', () async {
        final controller = StreamController<PlayerState>();
        when(
          () => mockAudioPlayer.playerStateStream,
        ).thenAnswer((_) => controller.stream);

        final emissions = <void>[];
        final sub = player.completionStream.listen(emissions.add);

        controller
          ..add(PlayerState(false, ProcessingState.ready))
          ..add(PlayerState(true, ProcessingState.ready))
          ..add(PlayerState(false, ProcessingState.completed));

        await Future<void>.delayed(Duration.zero);

        expect(emissions, hasLength(1));

        await sub.cancel();
        await controller.close();
      });

      test('does not emit for non-completed states', () async {
        final controller = StreamController<PlayerState>();
        when(
          () => mockAudioPlayer.playerStateStream,
        ).thenAnswer((_) => controller.stream);

        final emissions = <void>[];
        final sub = player.completionStream.listen(emissions.add);

        controller
          ..add(PlayerState(false, ProcessingState.idle))
          ..add(PlayerState(true, ProcessingState.loading))
          ..add(PlayerState(true, ProcessingState.buffering))
          ..add(PlayerState(true, ProcessingState.ready));

        await Future<void>.delayed(Duration.zero);

        expect(emissions, isEmpty);

        await sub.cancel();
        await controller.close();
      });
    });

    group('setClip', () {
      const remoteClip = AudioSourceConfig.network(
        'https://example.com/audio',
        start: Duration(seconds: 1),
        end: Duration(seconds: 5),
      );

      ClippingAudioSource capturedSource() =>
          verify(
                () => mockAudioPlayer.setAudioSource(captureAny()),
              ).captured.single
              as ClippingAudioSource;

      test('plays a network sound from the file the cache keeps', () async {
        final cache = _MockRemoteAudioCache();
        when(
          () => cache.fileFor(any()),
        ).thenAnswer((_) async => File('/cache/sound.mp4'));
        player = AudioClipPlayer(
          audioPlayer: mockAudioPlayer,
          remoteAudioCache: cache,
        );

        await player.setClip(remoteClip);

        final source = capturedSource();
        expect(source.child.uri.toFilePath(), '/cache/sound.mp4');
        expect(source.start, const Duration(seconds: 1));
        expect(source.end, const Duration(seconds: 5));
        verify(
          () => cache.fileFor(Uri.parse('https://example.com/audio')),
        ).called(1);
      });

      // Divine's media URLs end in a bare hash. Saved under that name, a song
      // stayed silent on iOS: AVFoundation answers "Cannot Open" for a local
      // file without an extension.
      test('gives a sound whose URL has no extension the one of its content '
          'and downloads it once', () async {
        final directory = Directory.systemTemp.createTempSync('clip_player_');
        addTearDown(() => directory.deleteSync(recursive: true));
        final client = _MockHttpClient();
        final request = _MockHttpClientRequest();
        when(() => client.getUrl(any())).thenAnswer((_) async => request);
        when(request.close).thenAnswer(
          (_) async => _FakeHttpClientResponse([
            0, 0, 0, 28, ...ascii.encode('ftypM4A '), 0, 0, 0, 0, //
          ]),
        );
        player = AudioClipPlayer(
          audioPlayer: mockAudioPlayer,
          remoteAudioCache: RemoteAudioCache(
            httpClientFactory: () => client,
            directory: directory,
          ),
        );
        const url =
            'https://media.example.com/'
            '46ac0b4bffbd8cea1f556668956bc116c79dd1731d3f288d399133790516dd59';

        await player.setClip(
          const AudioSourceConfig.network(url, end: Duration(seconds: 2)),
        );
        await player.setClip(
          const AudioSourceConfig.network(url, end: Duration(seconds: 3)),
        );

        final sources = verify(
          () => mockAudioPlayer.setAudioSource(captureAny()),
        ).captured.cast<ClippingAudioSource>();
        expect(sources, hasLength(2));
        for (final source in sources) {
          expect(source.child.uri.scheme, 'file');
          expect(source.child.uri.path, endsWith('.mp4'));
        }
        verify(() => client.getUrl(any())).called(1);
      });

      test('throws when the sound cannot be downloaded', () async {
        final cache = _MockRemoteAudioCache();
        when(() => cache.fileFor(any())).thenThrow(
          RemoteAudioDownloadException(
            Uri.parse('https://example.com/audio'),
            statusCode: HttpStatus.notFound,
          ),
        );
        player = AudioClipPlayer(
          audioPlayer: mockAudioPlayer,
          remoteAudioCache: cache,
        );

        await expectLater(
          player.setClip(remoteClip),
          throwsA(isA<RemoteAudioDownloadException>()),
        );
        verifyNever(() => mockAudioPlayer.setAudioSource(any()));
      });

      test('loads nothing when disposed during the download', () async {
        final cache = _MockRemoteAudioCache();
        final download = Completer<File>();
        when(() => cache.fileFor(any())).thenAnswer((_) => download.future);
        player = AudioClipPlayer(
          audioPlayer: mockAudioPlayer,
          remoteAudioCache: cache,
        );

        final loading = player.setClip(remoteClip);
        await player.dispose();
        download.complete(File('/cache/sound.mp4'));
        await loading;

        verify(() => cache.fileFor(any())).called(1);
        verifyNever(() => mockAudioPlayer.setAudioSource(any()));
      });

      test('plays the URL itself where nothing can be downloaded', () async {
        player = AudioClipPlayer(
          audioPlayer: mockAudioPlayer,
          downloadRemoteAudio: false,
        );

        await player.setClip(remoteClip);

        expect(
          capturedSource().child.uri,
          Uri.parse('https://example.com/audio'),
        );
      });

      test('sets asset audio source', () async {
        await player.setClip(
          const AudioSourceConfig.asset(
            'assets/sounds/clip.mp3',
            start: Duration.zero,
            end: Duration(seconds: 3),
          ),
        );

        verify(() => mockAudioPlayer.setAudioSource(any())).called(1);
      });

      test('sets file audio source', () async {
        await player.setClip(
          const AudioSourceConfig.file(
            '/path/to/audio.mp3',
            start: Duration(seconds: 2),
            end: Duration(seconds: 8),
          ),
        );

        verify(() => mockAudioPlayer.setAudioSource(any())).called(1);
      });

      // Regression coverage for #4395: a caller that mis-classifies a
      // local file path as network audio must hit an actionable
      // ArgumentError before anything is downloaded.
      test('rejects a network URL that is not http(s)', () async {
        final cache = _MockRemoteAudioCache();
        player = AudioClipPlayer(
          audioPlayer: mockAudioPlayer,
          remoteAudioCache: cache,
        );

        await expectLater(
          player.setClip(
            const AudioSourceConfig.network('/var/mobile/extracted_audio.wav'),
          ),
          throwsA(isA<ArgumentError>()),
        );

        verifyNever(() => cache.fileFor(any()));
      });

      test('never downloads a local file', () async {
        final cache = _MockRemoteAudioCache();
        player = AudioClipPlayer(
          audioPlayer: mockAudioPlayer,
          remoteAudioCache: cache,
        );

        await player.setClip(
          const AudioSourceConfig.file(
            '/var/mobile/extracted_audio.wav',
            start: Duration.zero,
            end: Duration(seconds: 2),
          ),
        );

        verify(() => mockAudioPlayer.setAudioSource(any())).called(1);
        verifyNever(() => cache.fileFor(any()));
      });
    });

    group('streaming', () {
      final uri = Uri.parse('https://example.com/audio');
      const clip = AudioSourceConfig.network(
        'https://example.com/audio',
        start: Duration(seconds: 1),
        end: Duration(seconds: 5),
      );
      final file = File('/cache/sound.mp4');
      final stopped = PlayerException(0, 'Source error', 0);

      late _MockRemoteAudioCache cache;
      late StreamController<PlayerException> errors;
      late StreamController<ProcessingState> states;
      late StreamController<Duration> positions;
      late List<Duration?> startedAt;
      late List<UriAudioSource> loaded;
      late bool hangs;

      void reach(ProcessingState state) {
        when(() => mockAudioPlayer.processingState).thenReturn(state);
        states.add(state);
      }

      setUp(() {
        cache = _MockRemoteAudioCache();
        errors = StreamController.broadcast();
        states = StreamController.broadcast();
        positions = StreamController.broadcast();
        startedAt = [];
        loaded = [];
        hangs = false;
        when(() => cache.cachedFileFor(uri)).thenReturn(null);
        when(
          () => mockAudioPlayer.setAudioSource(
            any(),
            initialPosition: any(named: 'initialPosition'),
          ),
        ).thenAnswer((invocation) async {
          final source =
              invocation.positionalArguments.single as ClippingAudioSource;
          startedAt.add(
            invocation.namedArguments[#initialPosition] as Duration?,
          );
          loaded.add(source.child);
          return hangs ? Completer<Duration?>().future : null;
        });
        when(
          () => mockAudioPlayer.setAutomaticallyWaitsToMinimizeStalling(any()),
        ).thenAnswer((_) async {});
        when(() => mockAudioPlayer.setSpeed(any())).thenAnswer((_) async {});
        when(() => mockAudioPlayer.speed).thenReturn(1);
        when(
          () => mockAudioPlayer.position,
        ).thenReturn(const Duration(seconds: 2));
        when(
          () => mockAudioPlayer.processingState,
        ).thenReturn(ProcessingState.ready);
        when(
          () => mockAudioPlayer.errorStream,
        ).thenAnswer((_) => errors.stream);
        when(
          () => mockAudioPlayer.processingStateStream,
        ).thenAnswer((_) => states.stream);
        when(
          () => mockAudioPlayer.positionStream,
        ).thenAnswer((_) => positions.stream);
        player = AudioClipPlayer(
          audioPlayer: mockAudioPlayer,
          remoteAudioCache: cache,
          streamUnlessCached: true,
        );
        addTearDown(errors.close);
        addTearDown(states.close);
        addTearDown(positions.close);
      });

      test('plays a sound from its URL without downloading it first', () async {
        await player.setClip(clip);

        expect(loaded.single.uri, uri);
        verifyNever(() => cache.fileFor(any()));
      });

      test('plays a downloaded sound from its file', () async {
        when(() => cache.cachedFileFor(uri)).thenReturn(file);
        when(() => cache.fileFor(uri)).thenAnswer((_) async => file);

        await player.setClip(clip);

        expect(loaded.single.uri.toFilePath(), file.path);
      });

      // AVPlayer holds a stream back until it has seconds of it in hand, but
      // told not to, it stops for good when the data runs out later.
      test('starts on the first data, then lets the player wait', () async {
        await player.setClip(clip);
        verify(
          () => mockAudioPlayer.setAutomaticallyWaitsToMinimizeStalling(false),
        ).called(1);

        positions.add(const Duration(milliseconds: 100));
        await pumpEventQueue();
        verifyNever(
          () => mockAudioPlayer.setAutomaticallyWaitsToMinimizeStalling(true),
        );

        positions.add(const Duration(milliseconds: 400));
        await pumpEventQueue();
        verifyInOrder([
          () => mockAudioPlayer.setAutomaticallyWaitsToMinimizeStalling(true),
          () => mockAudioPlayer.setSpeed(1),
        ]);
      });

      test('plays on when the player cannot be told to wait', () async {
        await player.setClip(clip);
        when(
          () => mockAudioPlayer.setAutomaticallyWaitsToMinimizeStalling(true),
        ).thenThrow(PlatformException(code: 'gone'));

        positions.add(const Duration(seconds: 1));
        await pumpEventQueue();

        verifyNever(() => mockAudioPlayer.setSpeed(any()));
        expect(loaded, hasLength(1));
      });

      test('downloads a sound it cannot stream, also the next time', () async {
        when(() => cache.fileFor(uri)).thenAnswer((_) async => file);
        var isFirst = true;
        when(
          () => mockAudioPlayer.setAudioSource(any()),
        ).thenAnswer((invocation) async {
          final source =
              invocation.positionalArguments.single as ClippingAudioSource;
          loaded.add(source.child);
          if (!isFirst) return null;
          isFirst = false;
          throw stopped;
        });

        await player.setClip(clip);
        await player.setClip(clip);

        expect(loaded.map((source) => source.uri.scheme), [
          'https',
          'file',
          'file',
        ]);
      });

      test('goes on from the download where a stream ran dry', () async {
        final download = Completer<File>();
        when(() => cache.fileFor(uri)).thenAnswer((_) => download.future);
        await player.setClip(clip);

        reach(ProcessingState.buffering);
        await pumpEventQueue();
        expect(loaded, hasLength(1));

        download.complete(file);
        await pumpEventQueue();

        expect(loaded.last.uri.toFilePath(), file.path);
        expect(startedAt.last, const Duration(seconds: 2));
      });

      test('keeps a stream that caught up before the download', () async {
        final download = Completer<File>();
        when(() => cache.fileFor(uri)).thenAnswer((_) => download.future);
        await player.setClip(clip);

        reach(ProcessingState.buffering);
        await pumpEventQueue();
        reach(ProcessingState.ready);
        download.complete(file);
        await pumpEventQueue();

        expect(loaded.map((source) => source.uri), [uri]);
      });

      // AVPlayer reports a loop that lacks the data for its next pass as
      // playing.
      testWidgets('starts over from the download when the loop stands still at '
          'its end', (tester) async {
        final length = clip.end! - clip.start!;
        when(() => cache.fileFor(uri)).thenAnswer((_) async => file);
        when(() => mockAudioPlayer.duration).thenReturn(length);
        await player.setClip(clip);

        when(() => mockAudioPlayer.position).thenReturn(length);
        positions.add(length);
        await tester.pump(const Duration(seconds: 1));

        expect(loaded.last.uri.toFilePath(), file.path);
        expect(startedAt.last, Duration.zero);
      });

      testWidgets('keeps streaming a loop that passes its end', (tester) async {
        final length = clip.end! - clip.start!;
        when(() => cache.fileFor(uri)).thenAnswer((_) async => file);
        when(() => mockAudioPlayer.duration).thenReturn(length);
        await player.setClip(clip);

        for (final position in [length, Duration.zero]) {
          when(() => mockAudioPlayer.position).thenReturn(position);
          positions.add(position);
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pump(const Duration(seconds: 1));

        expect(loaded.map((source) => source.uri), [uri]);
        verifyNever(() => cache.fileFor(any()));
      });

      test('goes on from the download when the stream breaks off, and does not '
          'stream it again', () async {
        final download = Completer<File>();
        when(() => cache.fileFor(uri)).thenAnswer((_) => download.future);
        await player.setClip(clip);
        final isWaiting = <bool>[];
        final sub = player.bufferingStream.listen(isWaiting.add);
        addTearDown(sub.cancel);

        errors.add(stopped);
        reach(ProcessingState.idle);
        await pumpEventQueue();
        expect(isWaiting, [true]);

        when(() => mockAudioPlayer.position).thenReturn(Duration.zero);
        download.complete(file);
        await pumpEventQueue();
        expect(startedAt.last, const Duration(seconds: 2));

        await player.setClip(clip);
        expect(loaded.map((source) => source.uri.scheme), [
          'https',
          'file',
          'file',
        ]);
      });

      test('pauses and reports the clip when the download fails too', () async {
        when(
          () => cache.fileFor(uri),
        ).thenAnswer((_) async => throw RemoteAudioDownloadException(uri));
        await player.setClip(clip);
        final failure = expectLater(
          player.failureStream,
          emits(isA<RemoteAudioDownloadException>()),
        );

        reach(ProcessingState.buffering);

        await failure;
        verify(() => mockAudioPlayer.pause()).called(1);
      });

      test('reports the clip when the download cannot be opened', () async {
        when(() => cache.fileFor(uri)).thenAnswer((_) async => file);
        await player.setClip(clip);
        when(
          () => mockAudioPlayer.setAudioSource(
            any(),
            initialPosition: any(named: 'initialPosition'),
          ),
        ).thenAnswer((_) async => throw stopped);
        final failure = expectLater(player.failureStream, emits(stopped));

        errors.add(stopped);

        await failure;
      });

      testWidgets('downloads a sound whose stream does not open in time', (
        tester,
      ) async {
        when(() => cache.fileFor(uri)).thenAnswer((_) async => file);
        hangs = true;

        unawaited(player.setClip(clip));
        await tester.pump(const Duration(seconds: 9));
        verifyNever(() => mockAudioPlayer.stop());
        hangs = false;
        await tester.pump(const Duration(seconds: 1));

        verify(() => mockAudioPlayer.stop()).called(1);
        expect(loaded.last.uri.toFilePath(), file.path);
      });

      test('gives up on a stream that hangs for a later clip', () async {
        hangs = true;
        unawaited(player.setClip(clip));
        await pumpEventQueue();
        hangs = false;

        await player.setClip(const AudioSourceConfig.file('/own/sound.wav'));

        verify(() => mockAudioPlayer.stop()).called(1);
        expect(loaded.last.uri.toFilePath(), '/own/sound.wav');
      });

      test('leaves a later clip alone when an earlier stream fails', () async {
        final download = Completer<File>();
        when(() => cache.fileFor(uri)).thenAnswer((_) => download.future);
        await player.setClip(clip);
        reach(ProcessingState.buffering);
        await pumpEventQueue();

        await player.setClip(const AudioSourceConfig.file('/own/sound.wav'));
        when(() => cache.cachedFileFor(uri)).thenReturn(file);
        download.complete(file);
        errors.add(stopped);
        await pumpEventQueue();

        expect(loaded.last.uri.toFilePath(), '/own/sound.wav');
      });

      test('gives way to a clip set while the download runs', () async {
        final download = Completer<File>();
        when(() => cache.fileFor(uri)).thenAnswer((_) => download.future);
        player = AudioClipPlayer(
          audioPlayer: mockAudioPlayer,
          remoteAudioCache: cache,
        );

        final earlier = player.setClip(clip);
        await player.setClip(const AudioSourceConfig.file('/own/sound.wav'));
        download.complete(file);
        await earlier;

        expect(loaded.single.uri.toFilePath(), '/own/sound.wav');
      });

      test('does not watch a stream loaded after it was disposed', () async {
        final load = Completer<Duration?>();
        when(
          () => mockAudioPlayer.setAudioSource(any()),
        ).thenAnswer((_) => load.future);

        final loading = player.setClip(clip);
        await pumpEventQueue();
        await player.dispose();
        load.complete(null);
        await loading;

        expect(errors.hasListener, isFalse);
      });

      test('reports while it waits for data', () async {
        final emissions = <bool>[];
        final sub = player.bufferingStream.listen(emissions.add);
        addTearDown(sub.cancel);

        [
          ProcessingState.loading,
          ProcessingState.ready,
          ProcessingState.buffering,
          ProcessingState.ready,
        ].forEach(states.add);
        await pumpEventQueue();

        expect(emissions, [false, true, false]);
      });
    });

    group('play', () {
      test('delegates to audio player', () async {
        await player.play();

        verify(() => mockAudioPlayer.play()).called(1);
      });
    });

    group('pause', () {
      test('delegates to audio player', () async {
        await player.pause();

        verify(() => mockAudioPlayer.pause()).called(1);
      });
    });

    group('stop', () {
      test('delegates to audio player', () async {
        await player.stop();

        verify(() => mockAudioPlayer.stop()).called(1);
      });
    });

    group('seek', () {
      test('delegates to audio player', () async {
        const position = Duration(seconds: 3);
        await player.seek(position);

        verify(() => mockAudioPlayer.seek(position)).called(1);
      });
    });

    group('setLooping', () {
      setUp(() {
        when(
          () => mockAudioPlayer.setLoopMode(LoopMode.one),
        ).thenAnswer((_) async {});
        when(
          () => mockAudioPlayer.setLoopMode(LoopMode.off),
        ).thenAnswer((_) async {});
      });

      test('loops the clip in the player when looping', () async {
        await player.setLooping(looping: true);

        verify(() => mockAudioPlayer.setLoopMode(LoopMode.one)).called(1);
      });

      test('plays the clip once when not looping', () async {
        await player.setLooping(looping: false);

        verify(() => mockAudioPlayer.setLoopMode(LoopMode.off)).called(1);
      });
    });

    group('setVolume', () {
      setUp(() {
        when(() => mockAudioPlayer.setVolume(any())).thenAnswer((_) async {});
      });

      test('delegates to audio player', () async {
        await player.setVolume(0.5);

        verify(() => mockAudioPlayer.setVolume(0.5)).called(1);
      });

      test('clamps out-of-range volumes to 0..1', () async {
        await player.setVolume(1.7);
        await player.setVolume(-0.3);

        verifyInOrder([
          () => mockAudioPlayer.setVolume(1),
          () => mockAudioPlayer.setVolume(0),
        ]);
      });
    });

    group('setSpeed', () {
      test('delegates to audio player', () async {
        when(() => mockAudioPlayer.setSpeed(any())).thenAnswer((_) async {});

        await player.setSpeed(1.5);

        verify(() => mockAudioPlayer.setSpeed(1.5)).called(1);
      });
    });

    group('setSpeedCurve', () {
      late StreamController<Duration> positions;

      setUp(() {
        positions = StreamController<Duration>();
        when(() => mockAudioPlayer.position).thenReturn(Duration.zero);
        when(
          () => mockAudioPlayer.positionStream,
        ).thenAnswer((_) => positions.stream);
        when(() => mockAudioPlayer.setSpeed(any())).thenAnswer((_) async {});
      });

      tearDown(() async {
        await positions.close();
      });

      double halfFast(Duration position) =>
          position < const Duration(seconds: 1) ? 2 : 0.5;

      test('changes the speed as the position passes the curve', () async {
        await player.setSpeedCurve(halfFast);
        positions
          ..add(const Duration(milliseconds: 500))
          ..add(const Duration(milliseconds: 1200))
          ..add(const Duration(milliseconds: 1500));
        await pumpEventQueue();

        // A position within the same stretch of the curve changes nothing.
        expect(
          verify(() => mockAudioPlayer.setSpeed(captureAny())).captured,
          [2, 0.5],
        );
      });

      test('stops following once a constant speed is set', () async {
        await player.setSpeedCurve(halfFast);
        await player.setSpeed(1);
        positions.add(const Duration(milliseconds: 1500));
        await pumpEventQueue();

        verifyNever(() => mockAudioPlayer.setSpeed(0.5));
        expect(positions.hasListener, isFalse);
      });

      test('logs a step the player refuses and keeps following', () async {
        await player.setSpeedCurve(halfFast);
        when(
          () => mockAudioPlayer.setSpeed(0.5),
        ).thenAnswer((_) async => throw Exception('refused'));
        positions.add(const Duration(milliseconds: 1500));
        await pumpEventQueue();

        expect(positions.hasListener, isTrue);
      });

      test('stops following when the player is disposed', () async {
        await player.setSpeedCurve(halfFast);
        await player.dispose();

        expect(positions.hasListener, isFalse);
      });
    });

    group('dispose', () {
      test('disposes the audio player', () async {
        await player.dispose();

        verify(() => mockAudioPlayer.dispose()).called(1);
      });

      test('logs error when dispose throws', () async {
        when(
          () => mockAudioPlayer.dispose(),
        ).thenThrow(Exception('dispose failed'));

        // Should not throw — error is caught and logged.
        await expectLater(player.dispose(), completes);
      });
    });
  });
}
