// ABOUTME: Tests for AudioTimingCubit - audio timing state and playback.
// ABOUTME: Covers initialization, offset updates, playback lifecycle,
// ABOUTME: and start offset calculation using mocktail AudioClipPlayer mocks.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_editor/audio_timing/audio_timing_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/models/video_editor/sound_rhythm.dart';
import 'package:openvine/services/video_editor/sound_rhythm_service.dart';
import 'package:openvine/utils/beat_detection.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_service/sound_service.dart';

class _MockAudioClipPlayer extends Mock implements AudioClipPlayer {
  final buffering = StreamController<bool>.broadcast();
  final failures = StreamController<Object>.broadcast();

  @override
  Stream<bool> get bufferingStream => buffering.stream;

  @override
  Stream<Object> get failureStream => failures.stream;
}

/// Emits [rhythms], then [error] when there is one, for every sound, once
/// [until] completes when it is given.
class _FakeRhythmService implements SoundRhythmService {
  _FakeRhythmService(this.rhythms, {this.error, this.until});

  final List<SoundRhythm> rhythms;
  final Object? error;
  final Future<void>? until;
  final asked = <({Duration length, Duration around})>[];

  @override
  Stream<SoundRhythm> analyze(
    AudioEvent sound, {
    required Duration length,
    required Duration around,
  }) async* {
    asked.add((length: length, around: around));
    if (until case final until?) await until;
    yield* Stream.fromIterable(rhythms);
    if (error case final error?) throw error;
  }
}

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

class _CapturingObserver extends BlocObserver {
  final errors = <Object>[];

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

/// Mock [ProVideoEditor] that returns canned metadata. Allows overriding
/// the duration returned by [getMetadata] per test.
class _MockProVideoEditor extends ProVideoEditor {
  _MockProVideoEditor({
    this.metadataDuration = const Duration(seconds: 30),
    this.throwOnGetMetadata = false,
    this.lookup,
  });

  final Duration metadataDuration;
  final bool throwOnGetMetadata;

  /// Holds the metadata back until it completes.
  final Future<void>? lookup;

  int getMetadataCallCount = 0;
  EditorVideo? lastMetadataSource;

  @override
  void initializeStream() {
    // Intentional no-op: testing stub for ProVideoEditor.
  }

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async {
    getMetadataCallCount++;
    lastMetadataSource = value;
    await lookup;
    if (throwOnGetMetadata) {
      throw Exception('mock failure');
    }
    return VideoMetadata(
      duration: metadataDuration,
      extension: 'mp3',
      fileSize: 1024,
      resolution: Size.zero,
      rotation: 0,
      bitrate: 128000,
    );
  }
}

/// Creates a test [AudioEvent] with optional overrides.
AudioEvent _createTestSound({
  String id = 'test_sound_id',
  double? duration = 20,
  Duration startOffset = Duration.zero,
  String? url = 'https://example.com/audio.mp3',
}) {
  return AudioEvent(
    id: id,
    pubkey: 'test_pubkey',
    createdAt: 0,
    duration: duration,
    startOffset: startOffset,
    url: url,
  );
}

/// Creates a bundled test [AudioEvent].
AudioEvent _createBundledSound({
  double? duration = 20,
  Duration startOffset = Duration.zero,
}) {
  return AudioEvent(
    id: 'bundled_test_sound',
    pubkey: AudioEvent.bundledMarker,
    createdAt: 0,
    duration: duration,
    startOffset: startOffset,
    url: 'asset://assets/sounds/test.mp3',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(const AudioSourceConfig.network(''));
    registerFallbackValue((Duration _) => 1.0);
  });

  group(AudioTimingCubit, () {
    late _MockAudioClipPlayer mockClipPlayer;
    late _MockProVideoEditor mockProVideoEditor;

    setUp(() {
      mockClipPlayer = _MockAudioClipPlayer();
      mockProVideoEditor = _MockProVideoEditor();
      when(
        () => mockClipPlayer.completionStream,
      ).thenAnswer((_) => const Stream.empty());
      when(() => mockClipPlayer.setClip(any())).thenAnswer((_) async {});
      when(() => mockClipPlayer.play()).thenAnswer((_) async {});
      when(() => mockClipPlayer.pause()).thenAnswer((_) async {});
      when(() => mockClipPlayer.stop()).thenAnswer((_) async {});
      when(() => mockClipPlayer.seek(any())).thenAnswer((_) async {});
      when(
        () => mockClipPlayer.setLooping(looping: any(named: 'looping')),
      ).thenAnswer((_) async {});
      when(() => mockClipPlayer.dispose()).thenAnswer((_) async {});
    });

    final isLoading = isA<AudioTimingState>()
        .having((s) => s.previewStatus, 'status', AudioPreviewStatus.loading)
        .having((s) => s.isPlaying, 'isPlaying', isFalse);
    final isHeard = isA<AudioTimingState>()
        .having((s) => s.previewStatus, 'status', AudioPreviewStatus.ready)
        .having((s) => s.isPlaying, 'isPlaying', isTrue);
    final hasFailed = isA<AudioTimingState>()
        .having((s) => s.previewStatus, 'status', AudioPreviewStatus.failed)
        .having((s) => s.isPlaying, 'isPlaying', isFalse);

    AudioTimingCubit buildCubit({
      AudioEvent? sound,
      ProVideoEditor? proVideoEditor,
      Duration maxDuration = VideoEditorConstants.maxDuration,
    }) {
      return AudioTimingCubit(
        sound: sound ?? _createTestSound(),
        clipPlayer: mockClipPlayer,
        proVideoEditor: proVideoEditor ?? mockProVideoEditor,
        maxDuration: maxDuration,
      );
    }

    test('initial state is default $AudioTimingState', () async {
      final cubit = buildCubit();
      expect(cubit.state, equals(const AudioTimingState()));
      expect(cubit.state.startOffset, equals(0));
      expect(cubit.state.audioDuration, isNull);
      expect(cubit.state.isPlaying, isFalse);
      await cubit.close();
    });

    group('initialize', () {
      blocTest<AudioTimingCubit, AudioTimingState>(
        'emits state with audio duration and starts playback '
        'for network audio',
        build: buildCubit,
        act: (cubit) => cubit.initialize(),
        expect: () => [
          isA<AudioTimingState>()
              .having((s) => s.audioDuration, 'audioDuration', 20)
              .having((s) => s.startOffset, 'startOffset', 0),
          isLoading,
          isHeard,
        ],
        verify: (_) {
          verify(() => mockClipPlayer.setClip(any())).called(1);
          verify(() => mockClipPlayer.play()).called(1);
        },
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'restores previous offset from sound startOffset',
        build: () => buildCubit(
          sound: _createTestSound(
            // minRemainingAudio = 0.5s, scrollable = 20 - 0.5 = 19.5s
            // For offset 0.5: startTime = 0.5 * 19.5 = 9.75s
            startOffset: const Duration(milliseconds: 9750),
          ),
        ),
        act: (cubit) => cubit.initialize(),
        expect: () => [
          isA<AudioTimingState>()
              .having((s) => s.audioDuration, 'audioDuration', 20)
              .having((s) => s.startOffset, 'startOffset', closeTo(0.5, 0.01)),
          isLoading,
          isHeard,
        ],
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'uses offset 0 when audio is shorter than minRemainingAudio',
        build: () => buildCubit(
          sound: _createTestSound(duration: 0.3),
        ),
        act: (cubit) => cubit.initialize(),
        expect: () => [
          isA<AudioTimingState>()
              .having((s) => s.audioDuration, 'audioDuration', 0.3)
              .having((s) => s.startOffset, 'startOffset', 0),
          isLoading,
          isHeard,
        ],
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'plays nothing and says so when the length stays unknown',
        build: () => buildCubit(
          sound: _createTestSound(duration: null),
          // Force resolution to fail so audioDuration stays at 0.
          proVideoEditor: _MockProVideoEditor(throwOnGetMetadata: true),
        ),
        act: (cubit) => cubit.initialize(),
        expect: () => [
          isLoading,
          isA<AudioTimingState>()
              .having((s) => s.audioDuration, 'audioDuration', 0)
              .having((s) => s.startOffset, 'startOffset', 0),
          hasFailed,
        ],
        verify: (_) => verifyNever(() => mockClipPlayer.play()),
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'resolves missing duration via ProVideoEditor.getMetadata',
        build: () => buildCubit(
          sound: _createTestSound(duration: null),
          proVideoEditor: _MockProVideoEditor(
            metadataDuration: const Duration(seconds: 25),
          ),
        ),
        act: (cubit) => cubit.initialize(),
        expect: () => [
          isLoading,
          isA<AudioTimingState>()
              .having((s) => s.audioDuration, 'audioDuration', 25)
              .having((s) => s.startOffset, 'startOffset', 0),
          isHeard,
        ],
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'falls back to 0 duration when ProVideoEditor.getMetadata throws',
        build: () => buildCubit(
          sound: _createTestSound(duration: null),
          proVideoEditor: _MockProVideoEditor(throwOnGetMetadata: true),
        ),
        act: (cubit) => cubit.initialize(),
        expect: () => [
          isLoading,
          isA<AudioTimingState>()
              .having((s) => s.audioDuration, 'audioDuration', 0)
              .having((s) => s.startOffset, 'startOffset', 0),
          hasFailed,
        ],
        verify: (_) => verifyNever(() => mockClipPlayer.play()),
      );

      test(
        'skips ProVideoEditor lookup when sound has neither url nor asset',
        () async {
          final editor = _MockProVideoEditor();
          final cubit = buildCubit(
            sound: _createTestSound(duration: null, url: null),
            proVideoEditor: editor,
          );

          await cubit.initialize();

          expect(editor.getMetadataCallCount, equals(0));
          expect(cubit.state.audioDuration, equals(0));

          await cubit.close();
        },
      );

      test(
        'resolves imported-audio duration from a file source, not a URL',
        () async {
          final editor = _MockProVideoEditor(
            metadataDuration: const Duration(seconds: 12),
          );
          final cubit = buildCubit(
            // No duration → forces metadata resolution.
            sound: AudioEvent.fromLocalImport(
              id: '${AudioEvent.localImportMarker}_1',
              filePath: '/var/mobile/draft_audio/import.mp3',
              createdAt: 0,
              title: 'Imported',
              mimeType: 'audio/mpeg',
            ),
            proVideoEditor: editor,
          );

          await cubit.initialize();

          expect(editor.getMetadataCallCount, equals(1));
          expect(editor.lastMetadataSource?.hasFile, isTrue);
          expect(
            editor.lastMetadataSource?.file?.path,
            equals('/var/mobile/draft_audio/import.mp3'),
          );
          expect(cubit.state.audioDuration, equals(12));

          await cubit.close();
        },
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'handles bundled sound with asset path',
        build: () => buildCubit(sound: _createBundledSound()),
        act: (cubit) => cubit.initialize(),
        expect: () => [
          isA<AudioTimingState>().having(
            (s) => s.audioDuration,
            'audioDuration',
            20,
          ),
          isLoading,
          isHeard,
        ],
        verify: (_) {
          verify(() => mockClipPlayer.setClip(any())).called(1);
          verify(() => mockClipPlayer.play()).called(1);
        },
      );
    });

    group('selectionSecs', () {
      test('selects as much of the sound as the video plays', () {
        final single = buildCubit();
        final minute = buildCubit(
          maxDuration: VideoEditorConstants.seriesMaxDuration,
        );
        addTearDown(single.close);
        addTearDown(minute.close);

        expect(single.selectionSecs, equals(6.3));
        expect(minute.selectionSecs, equals(60));
      });
    });

    group('playbackSpeed', () {
      test('selects as much more of a sped-up sound as it plays faster', () {
        final normal = buildCubit();
        final fast = buildCubit(
          sound: _createTestSound().copyWith(playbackSpeed: 2),
        );
        addTearDown(normal.close);
        addTearDown(fast.close);

        expect(fast.selectionSecs, equals(normal.selectionSecs * 2));
      });

      blocTest<AudioTimingCubit, AudioTimingState>(
        'plays the selection of a sped-up sound at its speed',
        setUp: () => when(
          () => mockClipPlayer.setSpeed(any()),
        ).thenAnswer((_) async {}),
        build: () => buildCubit(
          sound: _createTestSound(duration: 60).copyWith(playbackSpeed: 2),
        ),
        seed: () => const AudioTimingState(audioDuration: 60),
        act: (cubit) => cubit.resumePlayback(),
        verify: (cubit) {
          final captured =
              verify(() => mockClipPlayer.setClip(captureAny())).captured.single
                  as AudioSourceConfig;
          expect(captured.start, Duration.zero);
          expect(
            captured.end,
            Duration(milliseconds: (cubit.selectionSecs * 1000).toInt()),
          );
          verify(() => mockClipPlayer.setSpeed(2)).called(1);
        },
      );

      group('along a speed ramp', () {
        // A 4 s window along the ramp plays 3.2 s of the sound: its first
        // half twice as fast, its second half at half speed.
        AudioEvent rampedSound() =>
            _createTestSound(duration: 60)
                .copyWith(endTime: const Duration(seconds: 4))
                .withSpeedRamp(
                  const VideoSpeedRamp([
                    VideoSpeedRampPoint(position: 0, speed: 2),
                    VideoSpeedRampPoint(position: 0.5, speed: 2),
                    VideoSpeedRampPoint(position: 0.5 + 1e-9, speed: 0.5),
                    VideoSpeedRampPoint(position: 1, speed: 0.5),
                  ]),
                );

        test("selects the sound at the ramp's average speed", () {
          final normal = buildCubit();
          final ramped = buildCubit(sound: rampedSound());
          addTearDown(normal.close);
          addTearDown(ramped.close);

          expect(
            ramped.selectionSecs,
            closeTo(normal.selectionSecs * 0.8, 1e-6),
          );
        });

        blocTest<AudioTimingCubit, AudioTimingState>(
          'plays the selection along the ramp',
          setUp: () => when(
            () => mockClipPlayer.setSpeedCurve(any()),
          ).thenAnswer((_) async {}),
          build: () => buildCubit(sound: rampedSound()),
          seed: () => const AudioTimingState(audioDuration: 60),
          act: (cubit) => cubit.resumePlayback(),
          verify: (_) {
            final speedAt =
                verify(
                      () => mockClipPlayer.setSpeedCurve(captureAny()),
                    ).captured.single
                    as double Function(Duration);
            expect(speedAt(const Duration(seconds: 1)), 2);
            expect(speedAt(const Duration(seconds: 2)), 0.5);
            verifyNever(() => mockClipPlayer.setSpeed(any()));
          },
        );
      });

      blocTest<AudioTimingCubit, AudioTimingState>(
        'leaves the player speed alone for a sound at normal speed',
        build: buildCubit,
        seed: () => const AudioTimingState(audioDuration: 20),
        act: (cubit) => cubit.resumePlayback(),
        verify: (_) => verifyNever(() => mockClipPlayer.setSpeed(any())),
      );
    });

    group('updateOffset', () {
      blocTest<AudioTimingCubit, AudioTimingState>(
        'emits state with updated offset',
        build: buildCubit,
        act: (cubit) => cubit.updateOffset(0.75),
        expect: () => [
          isA<AudioTimingState>().having(
            (s) => s.startOffset,
            'startOffset',
            0.75,
          ),
        ],
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'clamps offset to 0.0 when negative',
        build: buildCubit,
        act: (cubit) => cubit.updateOffset(-0.5),
        expect: () => [
          isA<AudioTimingState>().having(
            (s) => s.startOffset,
            'startOffset',
            0,
          ),
        ],
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'clamps offset to 1.0 when exceeding maximum',
        build: buildCubit,
        act: (cubit) => cubit.updateOffset(1.5),
        expect: () => [
          isA<AudioTimingState>().having(
            (s) => s.startOffset,
            'startOffset',
            1.0,
          ),
        ],
      );
    });

    group('pausePlayback', () {
      blocTest<AudioTimingCubit, AudioTimingState>(
        'pauses audio and emits isPlaying false',
        build: buildCubit,
        seed: () => const AudioTimingState(isPlaying: true),
        act: (cubit) => cubit.pausePlayback(),
        expect: () => [
          isA<AudioTimingState>().having(
            (s) => s.isPlaying,
            'isPlaying',
            isFalse,
          ),
        ],
        verify: (_) {
          verify(() => mockClipPlayer.pause()).called(1);
        },
      );
    });

    group('resumePlayback', () {
      blocTest<AudioTimingCubit, AudioTimingState>(
        'sets clipped source and plays audio',
        build: buildCubit,
        seed: () => const AudioTimingState(audioDuration: 20, startOffset: 0.5),
        act: (cubit) => cubit.resumePlayback(),
        expect: () => [
          isLoading,
          isHeard,
        ],
        verify: (_) {
          verify(() => mockClipPlayer.setClip(any())).called(1);
          verify(() => mockClipPlayer.play()).called(1);
        },
      );

      // Regression coverage for #4395: extracted audio is stored in
      // AudioEvent.url as a bare absolute path; it must be routed
      // through AudioSourceConfig.file, not .network.
      blocTest<AudioTimingCubit, AudioTimingState>(
        'uses AudioSourceConfig.file for a bare absolute path',
        build: () => buildCubit(
          sound: _createTestSound(
            url:
                '/var/mobile/Containers/Data/Application/'
                'tmp/extracted_audio_123.wav',
          ),
        ),
        seed: () => const AudioTimingState(audioDuration: 20),
        act: (cubit) => cubit.resumePlayback(),
        verify: (_) {
          final captured =
              verify(() => mockClipPlayer.setClip(captureAny())).captured.single
                  as AudioSourceConfig;
          expect(captured.isAsset, isFalse);
          expect(captured.isFile, isTrue);
          expect(captured.uri, startsWith('/var/mobile/'));
        },
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'uses AudioSourceConfig.file for a file:// URI',
        build: () => buildCubit(
          sound: _createTestSound(url: 'file:///tmp/extracted_audio.wav'),
        ),
        seed: () => const AudioTimingState(audioDuration: 20),
        act: (cubit) => cubit.resumePlayback(),
        verify: (_) {
          final captured =
              verify(() => mockClipPlayer.setClip(captureAny())).captured.single
                  as AudioSourceConfig;
          expect(captured.isFile, isTrue);
          expect(captured.uri, '/tmp/extracted_audio.wav');
        },
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'uses AudioSourceConfig.network for an https URL',
        build: () => buildCubit(sound: _createTestSound()),
        seed: () => const AudioTimingState(audioDuration: 20),
        act: (cubit) => cubit.resumePlayback(),
        verify: (_) {
          final captured =
              verify(() => mockClipPlayer.setClip(captureAny())).captured.single
                  as AudioSourceConfig;
          expect(captured.isAsset, isFalse);
          expect(captured.isFile, isFalse);
          expect(captured.uri, 'https://example.com/audio.mp3');
        },
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'uses AudioSourceConfig.asset for a bundled sound',
        build: () => buildCubit(sound: _createBundledSound()),
        seed: () => const AudioTimingState(audioDuration: 20),
        act: (cubit) => cubit.resumePlayback(),
        verify: (_) {
          final captured =
              verify(() => mockClipPlayer.setClip(captureAny())).captured.single
                  as AudioSourceConfig;
          expect(captured.isAsset, isTrue);
          expect(captured.isFile, isFalse);
        },
      );

      blocTest<AudioTimingCubit, AudioTimingState>(
        'reports a clip the platform cannot open as failed',
        build: () {
          // `(-11828) Cannot Open` is what AVFoundation answers for a clip
          // it cannot read. It reaches `resumePlayback` through
          // `AudioPlayer.load`; while that method did not share
          // `_loadAndPlayAudio`'s guard it escaped to the uncaught-zone
          // reporter on every drag-to-resume.
          when(() => mockClipPlayer.setClip(any())).thenThrow(
            PlatformException(code: '-11828', message: 'Cannot Open'),
          );
          return buildCubit();
        },
        seed: () => const AudioTimingState(audioDuration: 20, startOffset: 0.5),
        act: (cubit) => cubit.resumePlayback(),
        expect: () => [isLoading, hasFailed],
        errors: () => const <Object>[],
        verify: (_) {
          verify(() => mockClipPlayer.setClip(any())).called(1);
          verifyNever(() => mockClipPlayer.play());
        },
      );
    });

    group('a song still downloading', () {
      late Completer<void> download;

      setUp(() {
        download = Completer<void>();
        when(
          () => mockClipPlayer.setClip(any()),
        ).thenAnswer((_) => download.future);
      });

      test('is shown as loading, then plays', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final initialized = cubit.initialize();
        await pumpEventQueue();
        expect(cubit.state, isLoading);
        verifyNever(() => mockClipPlayer.play());

        download.complete();
        await initialized;

        expect(cubit.state, isHeard);
        verify(() => mockClipPlayer.play()).called(1);
      });

      test('is shown as loading while its length is looked up, also after a '
          'drag', () async {
        final lookup = Completer<void>();
        final cubit = buildCubit(
          sound: _createTestSound(duration: null),
          proVideoEditor: _MockProVideoEditor(lookup: lookup.future),
        );
        addTearDown(cubit.close);

        final initialized = cubit.initialize();
        await cubit.pausePlayback();
        await cubit.resumePlayback();
        expect(cubit.state, isLoading);

        lookup.complete();
        download.complete();
        await initialized;
        expect(cubit.state, isHeard);
      });

      test('is heard before the player reports that it stopped', () async {
        // just_audio's play returns only once the player is paused.
        final paused = Completer<void>();
        when(() => mockClipPlayer.play()).thenAnswer((_) => paused.future);
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final initialized = cubit.initialize();
        download.complete();
        await pumpEventQueue();

        expect(cubit.state, isHeard);
        paused.complete();
        await initialized;
      });

      test('does not start under a finger that paused it', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final initialized = cubit.initialize();
        await pumpEventQueue();

        await cubit.pausePlayback();
        download.complete();
        await initialized;

        verify(() => mockClipPlayer.setClip(any())).called(1);
        verifyNever(() => mockClipPlayer.play());
      });

      test('plays once, for the last selection, after a drag', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final initialized = cubit.initialize();
        await pumpEventQueue();

        await cubit.pausePlayback();
        cubit.updateOffset(0.5);
        final resumed = cubit.resumePlayback();
        download.complete();
        await Future.wait([initialized, resumed]);

        final clips = verify(
          () => mockClipPlayer.setClip(captureAny()),
        ).captured.cast<AudioSourceConfig>();
        expect(clips, hasLength(2));
        expect(clips.last.start, cubit.calculateStartOffset());
        expect(clips.last.start, greaterThan(Duration.zero));
        verify(() => mockClipPlayer.play()).called(1);
        expect(cubit.state, isHeard);
      });

      test('keeps loading when only the replaced load failed', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final initialized = cubit.initialize();
        await pumpEventQueue();

        final second = Completer<void>();
        when(
          () => mockClipPlayer.setClip(any()),
        ).thenAnswer((_) => second.future);
        final resumed = cubit.resumePlayback();
        download.completeError(Exception('Loading interrupted'));
        await initialized;
        expect(cubit.state, isLoading);

        second.complete();
        await resumed;
        expect(cubit.state, isHeard);
      });

      test('does not play after the screen closed', () async {
        final cubit = buildCubit();
        final initialized = cubit.initialize();
        await pumpEventQueue();

        await cubit.close();
        download.complete();
        await initialized;

        verify(() => mockClipPlayer.setClip(any())).called(1);
        verifyNever(() => mockClipPlayer.play());
      });
    });

    group('a streamed song that waits for data', () {
      test('is shown as loading until it plays on', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.initialize();
        expect(cubit.state.previewStatus, AudioPreviewStatus.ready);

        mockClipPlayer.buffering.add(true);
        await pumpEventQueue();
        expect(cubit.state.previewStatus, AudioPreviewStatus.loading);

        mockClipPlayer.buffering.add(false);
        await pumpEventQueue();
        expect(cubit.state.previewStatus, AudioPreviewStatus.ready);
      });

      test('is shown as failed once it fails, also after the player '
          'recovers', () async {
        // The player's play returns at once when it is already playing, so a
        // failure can come long after it.
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.initialize();
        expect(cubit.state, isHeard);

        mockClipPlayer.failures.add(Exception('Source error'));
        await pumpEventQueue();
        expect(cubit.state, hasFailed);

        mockClipPlayer.buffering.add(false);
        await pumpEventQueue();
        expect(cubit.state, hasFailed);
      });
    });

    group('stopPlayback', () {
      blocTest<AudioTimingCubit, AudioTimingState>(
        'stops audio and emits isPlaying false',
        build: buildCubit,
        seed: () => const AudioTimingState(isPlaying: true),
        act: (cubit) => cubit.stopPlayback(),
        expect: () => [
          isA<AudioTimingState>().having(
            (s) => s.isPlaying,
            'isPlaying',
            isFalse,
          ),
        ],
        verify: (_) {
          verify(() => mockClipPlayer.stop()).called(1);
        },
      );
    });

    group('calculateStartOffset', () {
      test(
        'returns Duration.zero when audio is shorter than minRemaining',
        () async {
          final cubit = buildCubit(sound: _createTestSound(duration: 0.3));
          // audioDuration (0.3s) <= minRemainingAudioSecs (0.5s),
          // so scrollable = 0 → always zero
          cubit.emit(
            const AudioTimingState(audioDuration: 0.3, startOffset: 0.5),
          );

          expect(cubit.calculateStartOffset(), equals(Duration.zero));
          await cubit.close();
        },
      );

      test('returns correct offset for 20s audio at midpoint', () async {
        final cubit = buildCubit(sound: _createTestSound());
        // minRemaining = 0.5s, scrollable = 20 - 0.5 = 19.5s
        // At offset 0.5: startTime = 0.5 * 19.5 = 9.75s = 9750ms
        cubit.emit(const AudioTimingState(audioDuration: 20, startOffset: 0.5));

        expect(
          cubit.calculateStartOffset(),
          equals(const Duration(milliseconds: 9750)),
        );
        await cubit.close();
      });

      test('returns Duration.zero at offset 0', () async {
        final cubit = buildCubit(sound: _createTestSound());
        cubit.emit(const AudioTimingState(audioDuration: 20));

        expect(cubit.calculateStartOffset(), equals(Duration.zero));
        await cubit.close();
      });

      test('returns maximum offset at 1.0', () async {
        final cubit = buildCubit(sound: _createTestSound());
        // scrollable = 20 - 0.5 = 19.5s
        cubit.emit(const AudioTimingState(audioDuration: 20, startOffset: 1.0));

        expect(
          cubit.calculateStartOffset(),
          equals(const Duration(milliseconds: 19500)),
        );
        await cubit.close();
      });

      test(
        'allows start offset past audioDuration - maxDuration '
        '(short remainder)',
        () async {
          // 10s audio, video maxDuration = 6.3s.
          // Old behaviour capped startOffset at 10 - 6.3 = 3.7s.
          // New behaviour allows up to 10 - 0.5 = 9.5s, leaving 0.5s of
          // audio playback for the remainder of the video.
          final cubit = buildCubit(sound: _createTestSound(duration: 10));
          cubit.emit(
            const AudioTimingState(audioDuration: 10, startOffset: 1.0),
          );

          expect(
            cubit.calculateStartOffset(),
            equals(const Duration(milliseconds: 9500)),
          );
          await cubit.close();
        },
      );
    });

    group('player state changes', () {
      test('restarts playback when audio completes', () async {
        final completionController = StreamController<void>();

        when(
          () => mockClipPlayer.completionStream,
        ).thenAnswer((_) => completionController.stream);

        final cubit = buildCubit(sound: _createTestSound());
        await cubit.initialize();

        // Simulate audio completion
        completionController.add(null);

        // Allow the stream listener to process
        await pumpEventQueue();

        verify(() => mockClipPlayer.seek(Duration.zero)).called(1);
        // Initial play + restart play
        verify(() => mockClipPlayer.play()).called(2);

        await completionController.close();
        await cubit.close();
      });
    });

    group('close', () {
      test('disposes audio clip player', () async {
        final cubit = buildCubit();
        await cubit.close();

        verify(() => mockClipPlayer.dispose()).called(1);
      });
    });

    group('snapping to the beat', () {
      final steadyRhythm = SoundRhythm(
        onsets: [_ms(4750), _ms(9750)],
        tempo: BeatTempo(beat: _ms(500), confidence: 0.9),
        isComplete: true,
      );

      /// A cubit whose selection snaps to the beat, unless
      /// [sharedPreferences] say otherwise.
      Future<AudioTimingCubit> buildSnappingCubit({
        required SoundRhythmService rhythmService,
        AudioEvent? sound,
        SharedPreferences? sharedPreferences,
        bool canChangeLength = true,
      }) async {
        if (sharedPreferences == null) {
          SharedPreferences.setMockInitialValues({
            AudioTimingCubit.snapToBeatPrefsKey: true,
          });
        }
        return AudioTimingCubit(
          sound: sound ?? _createTestSound(),
          clipPlayer: mockClipPlayer,
          proVideoEditor: mockProVideoEditor,
          rhythmService: rhythmService,
          sharedPreferences:
              sharedPreferences ?? await SharedPreferences.getInstance(),
          canChangeLength: canChangeLength,
        );
      }

      group('initialize', () {
        test(
          'reads the beat around the start, and loops the preview',
          () async {
            final rhythmService = _FakeRhythmService([steadyRhythm]);
            final cubit = await buildSnappingCubit(
              rhythmService: rhythmService,
              sound: _createTestSound(startOffset: _ms(9750)),
            );

            await cubit.initialize();
            await pumpEventQueue();

            expect(rhythmService.asked, [
              (length: const Duration(seconds: 20), around: _ms(9750)),
            ]);
            expect(cubit.state.rhythm, equals(steadyRhythm));
            expect(cubit.state.beatStatus, BeatAnalysisStatus.done);
            verify(() => mockClipPlayer.setLooping(looping: true)).called(1);
            await cubit.close();
          },
        );

        test('reports a sound whose beat cannot be read, and snaps to the '
            'hits read before', () async {
          final observer = _CapturingObserver();
          final priorObserver = Bloc.observer;
          Bloc.observer = observer;
          addTearDown(() => Bloc.observer = priorObserver);
          final partial = SoundRhythm(onsets: [_ms(4750)]);
          final offline = Exception('offline');
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([partial], error: offline),
          );

          await cubit.initialize();
          await pumpEventQueue();

          expect(cubit.state.beatStatus, BeatAnalysisStatus.failed);
          expect(cubit.state.rhythm, equals(partial));
          expect(observer.errors, [offline]);
          await cubit.close();
        });

        test('reads nothing until snapping is turned on', () async {
          SharedPreferences.setMockInitialValues({});
          final rhythmService = _FakeRhythmService([steadyRhythm]);
          final cubit = await buildSnappingCubit(
            rhythmService: rhythmService,
            sharedPreferences: await SharedPreferences.getInstance(),
          );

          await cubit.initialize();
          await pumpEventQueue();

          expect(cubit.state.snapToBeat, isFalse);
          expect(rhythmService.asked, isEmpty);
          expect(cubit.state.beatStatus, BeatAnalysisStatus.idle);
          await cubit.close();
        });

        test('starts with the loop the sound already has', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
            sound: _createTestSound().copyWith(endTime: _ms(3000)),
          );

          await cubit.initialize();

          expect(cubit.loopSecs, closeTo(3, 1e-9));
          expect(cubit.state.isLoopLengthChanged, isFalse);
          await cubit.close();
        });
      });

      group('updateOffset', () {
        test('snaps the start onto a hit within reach, keeping where the '
            'drag is', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
          );
          await cubit.initialize();
          await pumpEventQueue();

          // 19.5 s of the 20 s sound scroll: 0.5 is 9.75 s, 0.497 is 9.69 s.
          cubit.updateOffset(0.497);

          expect(cubit.state.startOnset, equals(_ms(9750)));
          expect(cubit.state.startOffset, closeTo(0.497, 1e-9));
          expect(cubit.calculateStartOffset(), equals(_ms(9750)));
          await cubit.close();
        });

        test('leaves the start where the drag is between two beats', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
          );
          await cubit.initialize();
          await pumpEventQueue();
          cubit.updateOffset(0.497);

          cubit.updateOffset(7.5 / 19.5);

          expect(cubit.state.startOnset, isNull);
          expect(cubit.calculateStartOffset(), equals(_ms(7500)));
          await cubit.close();
        });

        test('snaps the start onto the beats of a steady sound, not onto a '
            'hit between them', () async {
          final kicks = [for (var i = 0; i < 40; i++) _ms(250 + 500 * i)];
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([
              SoundRhythm(
                onsets: [...kicks, _ms(9500)]..sort(),
                tempo: BeatTempo(beat: _ms(500), confidence: 0.9),
                isComplete: true,
              ),
            ]),
          );
          await cubit.initialize();
          await pumpEventQueue();

          expect(cubit.state.beatGrid, equals(kicks));

          cubit.updateOffset(9.5 / 19.5);
          expect(cubit.state.startOnset, isNull);

          cubit.updateOffset(9.7 / 19.5);
          expect(cubit.state.startOnset, equals(_ms(9750)));
          await cubit.close();
        });

        test('places beats only as far as the file lasts when the sound '
            'claims to be longer', () async {
          final kicks = [for (var i = 0; i < 20; i++) _ms(250 + 500 * i)];
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([
              SoundRhythm(
                onsets: kicks,
                tempo: BeatTempo(beat: _ms(500), confidence: 0.9),
                isComplete: true,
                length: const Duration(seconds: 10),
              ),
            ]),
          );
          await cubit.initialize();
          await pumpEventQueue();

          expect(cubit.state.beatGrid, equals(kicks));
          await cubit.close();
        });

        test('snaps the start onto any hit of a sound without a steady '
            'beat', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([
              SoundRhythm(
                onsets: [_ms(9500)],
                tempo: BeatTempo(beat: _ms(500), confidence: 0.1),
                isComplete: true,
              ),
            ]),
          );
          await cubit.initialize();
          await pumpEventQueue();

          cubit.updateOffset(9.45 / 19.5);

          expect(cubit.state.beatGrid, isEmpty);
          expect(cubit.state.startOnset, equals(_ms(9500)));
          await cubit.close();
        });

        test('leaves the start where the drag is with snapping off', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
          );
          await cubit.initialize();
          await pumpEventQueue();
          await cubit.setSnapToBeat(enabled: false);

          cubit.updateOffset(0.497);

          expect(cubit.state.startOnset, isNull);
          await cubit.close();
        });
      });

      group('resumePlayback', () {
        test('settles the start onto the hit it snapped to', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
          );
          await cubit.initialize();
          await pumpEventQueue();
          cubit.updateOffset(0.497);

          await cubit.resumePlayback();

          expect(cubit.state.startOffset, closeTo(0.5, 1e-9));
          expect(cubit.calculateStartOffset(), equals(_ms(9750)));
          await cubit.close();
        });
      });

      group('updateLoopLength', () {
        test('snaps the length to whole beats of a steady sound', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
          );
          await cubit.initialize();
          await pumpEventQueue();

          cubit.updateLoopLength(2.7);

          expect(cubit.loopSecs, closeTo(2.5, 1e-9));
          expect(cubit.loopBeats, equals(5));
          expect(cubit.state.isLoopLengthChanged, isTrue);
          await cubit.close();
        });

        test('keeps the length between a second and the selection when the '
            'sound has no steady beat', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([
              SoundRhythm(
                onsets: const [],
                tempo: BeatTempo(beat: _ms(500), confidence: 0.1),
                isComplete: true,
              ),
            ]),
          );
          await cubit.initialize();
          await pumpEventQueue();

          cubit.updateLoopLength(0.2);
          expect(cubit.loopSecs, closeTo(1, 1e-9));
          expect(cubit.loopBeats, isNull);

          cubit.updateLoopLength(2.7);
          expect(cubit.loopSecs, closeTo(2.7, 1e-9));

          cubit.updateLoopLength(100);
          expect(cubit.loopSecs, closeTo(cubit.selectionSecs, 1e-9));
          await cubit.close();
        });

        test('keeps the loop within the sound left after the start', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
            sound: _createTestSound(duration: 12),
          );
          await cubit.initialize();
          await pumpEventQueue();
          // 11.5 s scroll: the start at 9.2 s leaves 2.8 s.
          cubit.updateOffset(0.8);

          cubit.updateLoopLength(6);

          expect(cubit.loopSecs, closeTo(2.5, 1e-9));
          await cubit.close();
        });

        test('changes nothing where the loop length is fixed', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
            canChangeLength: false,
          );
          await cubit.initialize();
          await pumpEventQueue();

          cubit.updateLoopLength(2.7);

          expect(cubit.loopSecs, closeTo(cubit.selectionSecs, 1e-9));
          expect(cubit.state.isLoopLengthChanged, isFalse);
          await cubit.close();
        });
      });

      group('setSnapToBeat', () {
        test(
          'remembers the choice, and reads the beat once turned on',
          () async {
            SharedPreferences.setMockInitialValues({});
            final prefs = await SharedPreferences.getInstance();
            final rhythmService = _FakeRhythmService([steadyRhythm]);
            final cubit = await buildSnappingCubit(
              rhythmService: rhythmService,
              sharedPreferences: prefs,
            );
            await cubit.initialize();

            await cubit.setSnapToBeat(enabled: true);
            await pumpEventQueue();

            expect(prefs.getBool(AudioTimingCubit.snapToBeatPrefsKey), isTrue);
            expect(rhythmService.asked, hasLength(1));
            expect(cubit.state.beatStatus, BeatAnalysisStatus.done);

            await cubit.setSnapToBeat(enabled: false);

            expect(prefs.getBool(AudioTimingCubit.snapToBeatPrefsKey), isFalse);
            expect(cubit.state.snapBeat, isNull);
            await cubit.close();
          },
        );

        test('reads a sound anew once turned on again after its read '
            'failed', () async {
          final rhythmService = _FakeRhythmService(
            const [],
            error: Exception('offline'),
          );
          final cubit = await buildSnappingCubit(rhythmService: rhythmService);
          await cubit.initialize();
          await pumpEventQueue();
          expect(cubit.state.beatStatus, BeatAnalysisStatus.failed);

          await cubit.setSnapToBeat(enabled: false);
          await cubit.setSnapToBeat(enabled: true);
          await pumpEventQueue();

          expect(rhythmService.asked, hasLength(2));
          await cubit.close();
        });
      });

      group('close', () {
        test('stops the preview while the beat is still being read', () async {
          final reading = Completer<void>();
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService(const [], until: reading.future),
          );
          await cubit.initialize();
          await pumpEventQueue();

          final closing = cubit.close();
          await pumpEventQueue();

          verify(() => mockClipPlayer.dispose()).called(1);
          reading.complete();
          await closing;
        });
      });

      group('confirmedSound', () {
        test('ends the sound where the loop ends once its length '
            'changed', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
          );
          await cubit.initialize();
          await pumpEventQueue();
          cubit.updateOffset(0.497);
          cubit.updateLoopLength(2.7);

          final sound = cubit.confirmedSound();

          expect(sound.startOffset, equals(_ms(9750)));
          expect(sound.endTime, equals(_ms(2500)));
          await cubit.close();
        });

        test('leaves the end of the sound alone while the length is '
            'unchanged', () async {
          final cubit = await buildSnappingCubit(
            rhythmService: _FakeRhythmService([steadyRhythm]),
          );
          await cubit.initialize();
          await pumpEventQueue();

          expect(cubit.confirmedSound().endTime, isNull);
          await cubit.close();
        });
      });
    });
  });

  group(AudioTimingState, () {
    test('supports value equality', () {
      expect(const AudioTimingState(), equals(const AudioTimingState()));
    });

    test('props are correct', () {
      expect(
        const AudioTimingState().props,
        equals([
          0.0,
          null,
          false,
          AudioPreviewStatus.initial,
          null,
          null,
          false,
          false,
          SoundRhythm.none,
          const <Duration>[],
          BeatAnalysisStatus.idle,
        ]),
      );
    });

    group('copyWith', () {
      test('returns same object when no parameters', () {
        const state = AudioTimingState(
          startOffset: 0.5,
          audioDuration: 20,
          isPlaying: true,
        );
        expect(state.copyWith(), equals(state));
      });

      test('replaces startOffset', () {
        const state = AudioTimingState(startOffset: 0.5);
        expect(
          state.copyWith(startOffset: 0.75),
          equals(const AudioTimingState(startOffset: 0.75)),
        );
      });

      test('replaces audioDuration', () {
        const state = AudioTimingState();
        expect(
          state.copyWith(audioDuration: 15),
          equals(const AudioTimingState(audioDuration: 15)),
        );
      });

      test('replaces previewStatus', () {
        expect(
          const AudioTimingState().copyWith(
            previewStatus: AudioPreviewStatus.failed,
          ),
          equals(
            const AudioTimingState(previewStatus: AudioPreviewStatus.failed),
          ),
        );
      });

      test('replaces isPlaying', () {
        const state = AudioTimingState();
        expect(
          state.copyWith(isPlaying: true),
          equals(const AudioTimingState(isPlaying: true)),
        );
      });
    });
  });
}
