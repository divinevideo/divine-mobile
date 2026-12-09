// ABOUTME: Tests for LocalAudioPlayer: one local audio file loaded, played,
// ABOUTME: paused and sought, with its position, end and failures reported.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sound_service/sound_service.dart';

class _MockAudioPlayer extends Mock implements AudioPlayer {}

void main() {
  group(LocalAudioPlayer, () {
    const path = '/kept/voice.m4a';
    late _MockAudioPlayer audioPlayer;
    late LocalAudioPlayer player;
    late Future<bool> Function() activateAudioSession;

    setUp(() {
      audioPlayer = _MockAudioPlayer();
      activateAudioSession = () async => true;
      player = LocalAudioPlayer(
        audioPlayer: audioPlayer,
        activateAudioSession: () => activateAudioSession(),
      );
      when(() => audioPlayer.play()).thenAnswer((_) async {});
      when(() => audioPlayer.pause()).thenAnswer((_) async {});
      when(() => audioPlayer.stop()).thenAnswer((_) async {});
      when(() => audioPlayer.dispose()).thenAnswer((_) async {});
      when(() => audioPlayer.seek(any())).thenAnswer((_) async {});
      when(() => audioPlayer.playing).thenReturn(false);
      when(
        () => audioPlayer.processingState,
      ).thenReturn(ProcessingState.ready);
    });

    void loads(Duration? duration) => when(
      () => audioPlayer.setFilePath(path),
    ).thenAnswer((_) async => duration);

    group('load', () {
      test('returns how long the audio is', () async {
        loads(const Duration(seconds: 12));

        expect(await player.load(path), equals(const Duration(seconds: 12)));
      });

      test(
        'throws a $LocalAudioUnplayableException that names no file when '
        'the platform cannot play it',
        () async {
          when(
            () => audioPlayer.setFilePath(path),
          ).thenThrow(PlayerException(-11828, 'Cannot open $path', null));

          await expectLater(
            player.load(path),
            throwsA(
              isA<LocalAudioUnplayableException>()
                  .having((error) => '$error', 'text', isNot(contains('voice')))
                  // The platform's number for the failure, which names no file.
                  .having((error) => error.code, 'code', equals(-11828))
                  .having((error) => error.mayPass, 'retryable', isFalse)
                  .having((error) => '$error', 'text', contains('-11828')),
            ),
          );
        },
      );

      test('returns null when a later load replaced it', () async {
        when(
          () => audioPlayer.setFilePath(path),
        ).thenThrow(PlayerInterruptedException('Loading interrupted'));

        expect(await player.load(path), isNull);
      });
    });

    group('play', () {
      tearDown(() => debugDefaultTargetPlatformOverride = null);

      test('starts playback', () async {
        loads(const Duration(seconds: 12));
        await player.load(path);

        await player.play();

        verify(() => audioPlayer.play()).called(1);
        verifyNever(() => audioPlayer.stop());
      });

      test('on Android releases the player first for audio under a second, '
          'which would otherwise end in silence', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        loads(const Duration(milliseconds: 600));
        await player.load(path);

        await player.play();

        verifyInOrder([() => audioPlayer.stop(), () => audioPlayer.play()]);
      });

      test('on Android plays longer audio as it is', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        loads(const Duration(seconds: 2));
        await player.load(path);

        await player.play();

        verify(() => audioPlayer.play()).called(1);
        verifyNever(() => audioPlayer.stop());
      });

      test('on an iPhone plays audio under a second as it is', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        loads(const Duration(milliseconds: 600));
        await player.load(path);

        await player.play();

        verify(() => audioPlayer.play()).called(1);
        verifyNever(() => audioPlayer.stop());
      });

      test('on Android resumes short audio that already plays as it is, '
          'without releasing the player under it', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        loads(const Duration(milliseconds: 600));
        await player.load(path);
        when(() => audioPlayer.playing).thenReturn(true);

        await player.play();

        verifyNever(() => audioPlayer.stop());
      });

      test(
        'does not start once paused while the player was released',
        () async {
          debugDefaultTargetPlatformOverride = TargetPlatform.android;
          loads(const Duration(milliseconds: 600));
          await player.load(path);
          final released = Completer<void>();
          when(() => audioPlayer.stop()).thenAnswer((_) => released.future);

          final playing = player.play();
          // The system has answered, and the player is being released.
          await pumpEventQueue();
          verify(() => audioPlayer.stop()).called(1);
          await player.pause();
          released.complete();
          await playing;

          verifyNever(() => audioPlayer.play());
        },
      );

      test('throws a $LocalAudioStartRefusedException, and asks nothing of '
          'the player, when the system will not let audio start', () async {
        loads(const Duration(seconds: 12));
        await player.load(path);
        activateAudioSession = () async => false;

        await expectLater(
          player.play(),
          throwsA(
            isA<LocalAudioStartRefusedException>().having(
              (error) => '$error',
              'text',
              equals('LocalAudioStartRefusedException'),
            ),
          ),
        );

        verifyNever(() => audioPlayer.play());
        verifyNever(() => audioPlayer.stop());
      });

      test('does not start once paused while the system was asked', () async {
        loads(const Duration(seconds: 12));
        await player.load(path);
        final answered = Completer<bool>();
        activateAudioSession = () => answered.future;

        final playing = player.play();
        await player.pause();
        answered.complete(true);
        await playing;

        verifyNever(() => audioPlayer.play());
      });

      test('ignores a refused audio session from a superseded start', () async {
        final first = Completer<bool>();
        activateAudioSession = () => first.future;
        final superseded = player.play();

        activateAudioSession = () async => true;
        await player.play();
        first.complete(false);

        await superseded;
        verify(() => audioPlayer.play()).called(1);
      });

      test('ignores a late audio session error after disposal', () async {
        final answer = Completer<bool>();
        activateAudioSession = () => answer.future;
        final starting = player.play();

        await player.dispose();
        answer.completeError(PlatformException(code: 'session'));
        await starting;

        verifyNever(() => audioPlayer.play());
      });

      test('passes on what the system throws when it is asked', () async {
        loads(const Duration(seconds: 12));
        await player.load(path);
        activateAudioSession = () async =>
            throw PlatformException(code: 'session');

        await expectLater(player.play(), throwsA(isA<PlatformException>()));

        verifyNever(() => audioPlayer.play());
      });
    });

    group('controls', () {
      test('pause pauses', () async {
        await player.pause();

        verify(() => audioPlayer.pause()).called(1);
      });

      test('seek moves to the position', () async {
        await player.seek(const Duration(seconds: 3));

        verify(() => audioPlayer.seek(const Duration(seconds: 3))).called(1);
      });

      test(
        'redacts the file path from platform errors while seeking',
        () async {
          when(() => audioPlayer.seek(any())).thenAnswer(
            (_) async => throw PlatformException(code: '-11819', message: path),
          );

          await expectLater(
            player.seek(Duration.zero),
            throwsA(
              isA<LocalAudioUnplayableException>()
                  .having((error) => error.code, 'code', -11819)
                  .having((error) => error.mayPass, 'retryable', isTrue)
                  .having((error) => '$error', 'text', isNot(contains(path))),
            ),
          );
        },
      );

      test('stop stops', () async {
        await player.stop();

        verify(() => audioPlayer.stop()).called(1);
      });

      test('dispose releases the player', () async {
        await player.dispose();

        verify(() => audioPlayer.dispose()).called(1);
      });
    });

    group('streams', () {
      test('positionStream reports the position as it plays', () {
        when(() => audioPlayer.positionStream).thenAnswer(
          (_) => Stream.fromIterable(const [
            Duration.zero,
            Duration(seconds: 1),
          ]),
        );

        expect(
          player.positionStream,
          emitsInOrder(const [Duration.zero, Duration(seconds: 1)]),
        );
      });

      test('playingStream reports playing and pausing', () {
        when(
          () => audioPlayer.playingStream,
        ).thenAnswer((_) => Stream.fromIterable(const [true, false]));

        expect(player.playingStream, emitsInOrder(const [true, false]));
      });

      test('completionStream reports only the end of the audio', () {
        when(() => audioPlayer.playerStateStream).thenAnswer(
          (_) => Stream.fromIterable([
            PlayerState(true, ProcessingState.ready),
            PlayerState(true, ProcessingState.buffering),
            PlayerState(true, ProcessingState.completed),
          ]),
        );

        expect(player.completionStream, emitsInOrder([null, emitsDone]));
      });

      test('completionStream reports each end once, though the player says '
          'it again when it is paused there', () {
        when(() => audioPlayer.playerStateStream).thenAnswer(
          (_) => Stream.fromIterable([
            PlayerState(true, ProcessingState.completed),
            // Pausing at the end reports the end again.
            PlayerState(false, ProcessingState.completed),
            PlayerState(true, ProcessingState.ready),
            PlayerState(true, ProcessingState.completed),
          ]),
        );

        expect(player.completionStream, emitsInOrder([null, null, emitsDone]));
      });

      test('failureStream reports a failure while it plays', () {
        when(() => audioPlayer.errorStream).thenAnswer(
          (_) => Stream.value(PlayerException(-11829, 'decoder failed', null)),
        );

        expect(player.failureStream, emitsInOrder([-11829, emitsDone]));
      });
    });
  });
}
