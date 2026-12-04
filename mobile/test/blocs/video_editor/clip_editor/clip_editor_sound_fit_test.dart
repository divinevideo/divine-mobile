// ABOUTME: Tests for fitting the clips to a shorter sound and for the lock
// ABOUTME: that spreads one clip's trim across the others afterwards.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_sound_fit.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

const _second = Duration(seconds: 1);

DivineVideoClip _clip(String id, {Duration duration = _second}) =>
    DivineVideoClip(
      id: id,
      video: EditorVideo.file('/documents/$id.mp4'),
      duration: duration,
      recordedAt: DateTime(2026),
      targetAspectRatio: .vertical,
      originalAspectRatio: 9 / 16,
    );

List<DivineVideoClip> _sixClips() => [for (var i = 0; i < 6; i++) _clip('c$i')];

ClipSoundLock _lock(Duration duration, {Duration? soundEnd}) => ClipSoundLock(
  soundId: 'sound',
  duration: duration,
  soundEnd: soundEnd ?? duration,
);

Matcher _near(Duration expected) => predicate<Duration>(
  (actual) => (actual - expected).abs() <= soundFitTolerance,
  'within $soundFitTolerance of $expected',
);

void main() {
  group('$ClipEditorBloc sound fit', () {
    ClipEditorBloc build() => ClipEditorBloc(
      onFinalClipInvalidated: () {},
      saveClipToLibrary: ({required clip}) async => false,
    );

    group(ClipEditorSoundFitRequested, () {
      blocTest<ClipEditorBloc, ClipEditorState>(
        'trims every clip to the sound and locks the video to it',
        build: build,
        seed: () => ClipEditorState(clips: _sixClips()),
        act: (bloc) => bloc.add(
          ClipEditorSoundFitRequested(soundId: 'sound', soundEnd: _second * 4),
        ),
        verify: (bloc) {
          final state = bloc.state;
          expect(state.clips, hasLength(6));
          expect(soundFitOutputDuration(state.clips), _near(_second * 4));
          expect(state.soundLock, _lock(_second * 4));
          expect(state.isLockedToSound, isTrue);
          final result = state.lastSoundFitResult;
          expect(result, isA<ClipSoundFitSuccess>());
          expect(
            (result! as ClipSoundFitSuccess).previousClips.map(
              (c) => c.trimmedDuration,
            ),
            everyElement(_second),
          );
        },
      );

      blocTest<ClipEditorBloc, ClipEditorState>(
        'locks without trimming when the video already ends with the sound',
        build: build,
        seed: () => ClipEditorState(clips: [_clip('a'), _clip('b')]),
        act: (bloc) => bloc.add(
          ClipEditorSoundFitRequested(soundId: 'sound', soundEnd: _second * 2),
        ),
        verify: (bloc) {
          expect(bloc.state.clips.map((c) => c.trimEnd), [
            Duration.zero,
            Duration.zero,
          ]);
          expect(bloc.state.isLockedToSound, isTrue);
          expect(
            bloc.state.lastSoundFitResult,
            isA<ClipSoundFitAlreadyFitting>(),
          );
        },
      );

      blocTest<ClipEditorBloc, ClipEditorState>(
        'reports a sound too short for the clips and changes nothing',
        build: build,
        seed: () => ClipEditorState(clips: _sixClips()),
        act: (bloc) => bloc.add(
          const ClipEditorSoundFitRequested(
            soundId: 'sound',
            soundEnd: Duration(milliseconds: 300),
          ),
        ),
        verify: (bloc) {
          expect(
            bloc.state.clips.map((c) => c.trimmedDuration),
            everyElement(_second),
          );
          expect(bloc.state.soundLock, isNull);
          expect(bloc.state.lastSoundFitResult, isA<ClipSoundFitImpossible>());
        },
      );

      blocTest<ClipEditorBloc, ClipEditorState>(
        'waits out a split in flight, whose halves would overwrite the fit',
        build: build,
        seed: () => ClipEditorState(clips: _sixClips(), isSplitting: true),
        act: (bloc) => bloc.add(
          ClipEditorSoundFitRequested(soundId: 'sound', soundEnd: _second * 4),
        ),
        expect: () => <ClipEditorState>[],
      );
    });

    group(ClipEditorSoundLockReleased, () {
      blocTest<ClipEditorBloc, ClipEditorState>(
        'releases the lock and keeps the clips',
        build: build,
        seed: () => ClipEditorState(
          clips: [_clip('a'), _clip('b')],
          soundLock: _lock(_second * 2),
        ),
        act: (bloc) => bloc.add(const ClipEditorSoundLockReleased()),
        verify: (bloc) {
          expect(bloc.state.soundLock, isNull);
          expect(bloc.state.isLockedToSound, isFalse);
          expect(bloc.state.clips, hasLength(2));
        },
      );
    });

    group(ClipEditorLockedSoundChanged, () {
      blocTest<ClipEditorBloc, ClipEditorState>(
        'pauses the lock while the sound ends elsewhere and resumes it '
        'when it is back',
        build: build,
        seed: () => ClipEditorState(
          clips: [_clip('a'), _clip('b')],
          soundLock: _lock(_second * 2),
        ),
        act: (bloc) => bloc
          ..add(ClipEditorLockedSoundChanged(_second * 1))
          ..add(const ClipEditorLockedSoundChanged(null))
          ..add(ClipEditorLockedSoundChanged(_second * 2)),
        verify: (bloc) {
          expect(bloc.state.isLockedToSound, isTrue);
        },
        expect: () => [
          isA<ClipEditorState>().having(
            (s) => s.isLockedToSound,
            'isLockedToSound',
            isFalse,
          ),
          isA<ClipEditorState>().having(
            (s) => s.isLockedToSound,
            'isLockedToSound',
            isFalse,
          ),
          isA<ClipEditorState>().having(
            (s) => s.isLockedToSound,
            'isLockedToSound',
            isTrue,
          ),
        ],
      );

      blocTest<ClipEditorBloc, ClipEditorState>(
        'does nothing without a lock',
        build: build,
        seed: () => ClipEditorState(clips: [_clip('a'), _clip('b')]),
        act: (bloc) => bloc.add(const ClipEditorLockedSoundChanged(_second)),
        expect: () => <ClipEditorState>[],
      );
    });

    group('isLockedToSound', () {
      test('pauses once the clips no longer end with the sound', () {
        final state = ClipEditorState(
          clips: [_clip('a'), _clip('b'), _clip('c')],
          soundLock: _lock(_second * 2),
        );

        expect(state.isLockedToSound, isFalse);
        expect(state.soundLock, isNotNull);
      });
    });

    group('locked trim', () {
      late List<DivineVideoClip> fitted;

      setUp(() {
        fitted = fitClipsToDuration(_sixClips(), _second * 4)!;
      });

      blocTest<ClipEditorBloc, ClipEditorState>(
        'has the clips after a lengthened clip make up the change, keeping '
        'the length',
        build: build,
        seed: () =>
            ClipEditorState(clips: fitted, soundLock: _lock(_second * 4)),
        act: (bloc) => bloc
          ..add(const ClipEditorTrimDragStarted())
          ..add(
            const ClipEditorTrimUpdated(
              clipId: 'c2',
              isStart: false,
              trimStart: Duration.zero,
              trimEnd: Duration.zero,
            ),
          ),
        verify: (bloc) {
          final clips = bloc.state.clips;
          expect(clips[2].trimmedDuration, _second);
          expect(soundFitOutputDuration(clips), _near(_second * 4));
          expect(clips.take(2), [same(fitted[0]), same(fitted[1])]);
          for (final clip in clips.skip(3)) {
            expect(
              clip.trimmedDuration,
              _near(const Duration(microseconds: 555556)),
            );
          }
          expect(bloc.state.soundLockTrimBase, same(fitted));
        },
      );

      blocTest<ClipEditorBloc, ClipEditorState>(
        'stops the handle where the others can give no more',
        build: build,
        seed: () => ClipEditorState(
          clips: fitClipsToDuration([
            _clip('a', duration: _second * 2),
            _clip('b', duration: const Duration(milliseconds: 500)),
          ], _second * 2)!,
          soundLock: _lock(_second * 2),
        ),
        act: (bloc) => bloc
          ..add(const ClipEditorTrimDragStarted())
          ..add(
            const ClipEditorTrimUpdated(
              clipId: 'a',
              isStart: false,
              trimStart: Duration.zero,
              trimEnd: Duration.zero,
            ),
          ),
        verify: (bloc) {
          final clips = bloc.state.clips;
          expect(
            clips.first.trimmedDuration,
            _near(const Duration(milliseconds: 1940)),
          );
          expect(clips.last.trimmedDuration, const Duration(milliseconds: 60));
          expect(
            bloc.state.trimPosition,
            clips.first.duration - clips.first.trimEnd,
          );
        },
      );

      blocTest<ClipEditorBloc, ClipEditorState>(
        'stops a start handle on the start side',
        build: build,
        seed: () => ClipEditorState(
          clips: [_clip('a'), _clip('b')],
          soundLock: _lock(_second * 2),
        ),
        act: (bloc) => bloc
          ..add(const ClipEditorTrimDragStarted())
          ..add(
            const ClipEditorTrimUpdated(
              clipId: 'a',
              isStart: true,
              trimStart: Duration(milliseconds: 400),
              trimEnd: Duration.zero,
            ),
          ),
        verify: (bloc) {
          // b has nothing trimmed off its end to grow into, so a keeps all.
          final clips = bloc.state.clips;
          expect(clips.first.trimStart, Duration.zero);
          expect(clips.last.trimmedDuration, _second);
        },
      );

      blocTest<ClipEditorBloc, ClipEditorState>(
        'trims only the dragged clip while the lock is paused',
        build: build,
        seed: () => ClipEditorState(
          clips: fitted,
          soundLock: _lock(_second * 4, soundEnd: _second * 3),
        ),
        act: (bloc) => bloc
          ..add(const ClipEditorTrimDragStarted())
          ..add(
            const ClipEditorTrimUpdated(
              clipId: 'c2',
              isStart: false,
              trimStart: Duration.zero,
              trimEnd: Duration.zero,
            ),
          ),
        verify: (bloc) {
          final clips = bloc.state.clips;
          expect(clips[2].trimmedDuration, _second);
          for (var i = 0; i < clips.length; i++) {
            if (i != 2) expect(clips[i], same(fitted[i]));
          }
          expect(bloc.state.soundLockTrimBase, isNull);
        },
      );

      blocTest<ClipEditorBloc, ClipEditorState>(
        'forgets the drag snapshot when the drag ends',
        build: build,
        seed: () =>
            ClipEditorState(clips: fitted, soundLock: _lock(_second * 4)),
        act: (bloc) => bloc
          ..add(const ClipEditorTrimDragStarted())
          ..add(const ClipEditorTrimDragEnded()),
        verify: (bloc) {
          expect(bloc.state.soundLockTrimBase, isNull);
          expect(bloc.state.isLockedToSound, isTrue);
        },
      );
    });
  });
}
