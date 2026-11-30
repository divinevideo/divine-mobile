import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/features/video_sound_match/video_sound_match_cubit.dart';
import 'package:publishing_suggestions/publishing_suggestions.dart';
import 'package:sounds_repository/sounds_repository.dart';

class _MockFrameLabeler extends Mock implements FrameLabeler {}

class _MockSoundsRepository extends Mock implements SoundsRepository {}

void main() {
  group(VideoSoundMatchCubit, () {
    late _MockFrameLabeler labeler;
    late _MockSoundsRepository sounds;
    final frame = Uint8List.fromList([1, 2, 3]);
    const dogQuery = VideoSoundQuery(
      moods: ['bouncy', 'humorous', 'uplifting'],
      subject: 'dog',
    );
    final match = AudioEvent(id: 'match', pubkey: 'library', createdAt: 0);

    setUpAll(() => registerFallbackValue(dogQuery));

    setUp(() {
      labeler = _MockFrameLabeler();
      sounds = _MockSoundsRepository();
    });

    VideoSoundMatchCubit build({VideoLook look = VideoLook.plain}) =>
        VideoSoundMatchCubit(
          labeler: labeler,
          soundsRepository: sounds,
          readLook: (frames) async => look,
        );

    group('suggest', () {
      blocTest<VideoSoundMatchCubit, VideoSoundMatchState>(
        'lists sounds for what the frames show',
        setUp: () {
          when(() => labeler.label([frame])).thenAnswer(
            (_) async => const [FrameLabel(label: 'dog', confidence: 0.9)],
          );
          when(() => sounds.fetchSoundsForVideo(dogQuery)).thenAnswer(
            (_) async => (sounds: [match], usageCounts: const {'match': 4}),
          );
        },
        build: build,
        act: (cubit) => cubit.suggest(() async => [frame]),
        expect: () => [
          const VideoSoundMatchState(status: VideoSoundMatchStatus.loading),
          VideoSoundMatchState(
            status: VideoSoundMatchStatus.success,
            query: dogQuery,
            sounds: [match],
            usageCounts: const {'match': 4},
          ),
        ],
      );

      blocTest<VideoSoundMatchCubit, VideoSoundMatchState>(
        'searches calmer music for people in a dark video',
        setUp: () {
          when(() => labeler.label([frame])).thenAnswer(
            (_) async => const [FrameLabel(label: 'people', confidence: 0.9)],
          );
          when(() => sounds.fetchSoundsForVideo(any())).thenAnswer(
            (_) async => (sounds: [match], usageCounts: const <String, int>{}),
          );
        },
        build: () => build(look: VideoLook.dark),
        act: (cubit) => cubit.suggest(() async => [frame]),
        verify: (_) => verify(
          () => sounds.fetchSoundsForVideo(
            const VideoSoundQuery(moods: ['grooving', 'relaxed', 'bass']),
          ),
        ).called(1),
      );

      blocTest<VideoSoundMatchCubit, VideoSoundMatchState>(
        'suggests nothing and searches nothing when the frames say nothing',
        setUp: () {
          when(
            () => labeler.label([frame]),
          ).thenAnswer((_) async => const <FrameLabel>[]);
        },
        build: build,
        act: (cubit) => cubit.suggest(() async => [frame]),
        expect: () => const [
          VideoSoundMatchState(status: VideoSoundMatchStatus.loading),
          VideoSoundMatchState(status: VideoSoundMatchStatus.none),
        ],
        verify: (_) => verifyNever(() => sounds.fetchSoundsForVideo(any())),
      );

      blocTest<VideoSoundMatchCubit, VideoSoundMatchState>(
        'suggests nothing when no sound fits',
        setUp: () {
          when(() => labeler.label([frame])).thenAnswer(
            (_) async => const [FrameLabel(label: 'dog', confidence: 0.9)],
          );
          when(() => sounds.fetchSoundsForVideo(dogQuery)).thenAnswer(
            (_) async => (
              sounds: const <AudioEvent>[],
              usageCounts: const <String, int>{},
            ),
          );
        },
        build: build,
        act: (cubit) => cubit.suggest(() async => [frame]),
        expect: () => const [
          VideoSoundMatchState(status: VideoSoundMatchStatus.loading),
          VideoSoundMatchState(
            status: VideoSoundMatchStatus.none,
            query: dogQuery,
          ),
        ],
      );

      blocTest<VideoSoundMatchCubit, VideoSoundMatchState>(
        'fails when the frames cannot be read',
        build: build,
        act: (cubit) =>
            cubit.suggest(() async => throw Exception('no such file')),
        expect: () => const [
          VideoSoundMatchState(status: VideoSoundMatchStatus.loading),
          VideoSoundMatchState(status: VideoSoundMatchStatus.failure),
        ],
        errors: () => [isA<Exception>()],
      );

      blocTest<VideoSoundMatchCubit, VideoSoundMatchState>(
        'looks at the video once',
        setUp: () {
          when(
            () => labeler.label([frame]),
          ).thenAnswer((_) async => const <FrameLabel>[]);
        },
        build: build,
        act: (cubit) async {
          await cubit.suggest(() async => [frame]);
          await cubit.suggest(() async => [frame]);
        },
        expect: () => const [
          VideoSoundMatchState(status: VideoSoundMatchStatus.loading),
          VideoSoundMatchState(status: VideoSoundMatchStatus.none),
        ],
        verify: (_) => verify(() => labeler.label([frame])).called(1),
      );
    });
  });
}
