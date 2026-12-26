// ABOUTME: Tests for the captions editor cubit.
// ABOUTME: Covers generation outcomes, cue editing, preset, and mode ops.

import 'package:bloc_test/bloc_test.dart';
import 'package:caption_generator/caption_generator.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/blocs/video_editor/captions_editor/captions_editor_cubit.dart';
import 'package:openvine/models/video_editor/caption_preview_cues.dart';
import 'package:openvine/models/video_editor/caption_style.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/services/video_editor/caption_generation_service.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show LayerBackgroundMode;

class _MockCaptionGenerationService extends Mock
    implements CaptionGenerationService {}

void main() {
  group(CaptionsEditorCubit, () {
    const cue = CaptionCue(
      id: 'cue-0',
      text: 'Hello.',
      start: Duration.zero,
      end: Duration(seconds: 1),
    );

    late _MockCaptionGenerationService service;

    setUp(() {
      service = _MockCaptionGenerationService();
    });

    CaptionsEditorCubit build({
      List<CaptionCue>? initialCues,
      List<AudioEvent> audioTracks = const [],
    }) => CaptionsEditorCubit(
      generationService: service,
      clips: const [],
      totalDuration: const Duration(seconds: 6),
      presetId: 'classic',
      languageTag: 'en-US',
      initialCues: initialCues,
      audioTracks: audioTracks,
    );

    void stubOutcome(CaptionGenerationOutcome outcome) {
      when(
        () => service.generateForClips(
          clips: any(named: 'clips'),
          localeIdentifier: any(named: 'localeIdentifier'),
        ),
      ).thenAnswer((_) async => outcome);
    }

    test('starts ready when initial cues are provided', () {
      final cubit = build(initialCues: const [cue]);
      addTearDown(cubit.close);

      expect(cubit.state.status, equals(CaptionsEditorStatus.ready));
      expect(cubit.state.cues, equals(const [cue]));
    });

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'emits ready with cues when generation succeeds',
      build: () {
        stubOutcome(const CaptionsGenerated([cue]));
        return build();
      },
      act: (cubit) => cubit.initialize(),
      expect: () => [
        isA<CaptionsEditorState>()
            .having((s) => s.status, 'status', CaptionsEditorStatus.ready)
            .having((s) => s.cues, 'cues', const [cue]),
      ],
    );

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'emits empty when no speech is recognized',
      build: () {
        stubOutcome(const CaptionsEmpty());
        return build();
      },
      act: (cubit) => cubit.initialize(),
      expect: () => [
        isA<CaptionsEditorState>().having(
          (s) => s.status,
          'status',
          CaptionsEditorStatus.empty,
        ),
      ],
    );

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'emits failed with the reason when generation fails',
      build: () {
        stubOutcome(
          const CaptionsFailed(CaptionGenerationFailure.recognizerUnavailable),
        );
        return build();
      },
      act: (cubit) => cubit.initialize(),
      expect: () => [
        isA<CaptionsEditorState>()
            .having((s) => s.status, 'status', CaptionsEditorStatus.failed)
            .having(
              (s) => s.failure,
              'failure',
              CaptionGenerationFailure.recognizerUnavailable,
            ),
      ],
    );

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'emits failed when generation throws unexpectedly',
      build: () {
        when(
          () => service.generateForClips(
            clips: any(named: 'clips'),
            localeIdentifier: any(named: 'localeIdentifier'),
          ),
        ).thenThrow(Exception('boom'));
        return build();
      },
      act: (cubit) => cubit.initialize(),
      expect: () => [
        isA<CaptionsEditorState>()
            .having((s) => s.status, 'status', CaptionsEditorStatus.failed)
            .having(
              (s) => s.failure,
              'failure',
              CaptionGenerationFailure.failed,
            ),
      ],
    );

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'initialize is a no-op for a session with existing cues',
      build: () => build(initialCues: const [cue]),
      act: (cubit) => cubit.initialize(),
      expect: () => const <CaptionsEditorState>[],
      verify: (_) {
        verifyNever(
          () => service.generateForClips(
            clips: any(named: 'clips'),
            localeIdentifier: any(named: 'localeIdentifier'),
          ),
        );
      },
    );

    test('transcribes the audio tracks along with the clips', () async {
      final take = AudioEvent(
        id: '${AudioEvent.voiceOverIdPrefix}_1',
        pubkey: '',
        createdAt: 0,
      );
      stubOutcome(const CaptionsEmpty());
      final cubit = build(audioTracks: [take]);
      addTearDown(cubit.close);

      await cubit.initialize();

      verify(
        () => service.generateForClips(
          clips: any(named: 'clips'),
          localeIdentifier: any(named: 'localeIdentifier'),
          audioTracks: [take],
        ),
      ).called(1);
    });

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'startEmpty moves a failed session to ready with one blank cue',
      build: () {
        stubOutcome(const CaptionsFailed(CaptionGenerationFailure.failed));
        return build();
      },
      act: (cubit) async {
        await cubit.initialize();
        cubit.startEmpty();
      },
      skip: 1,
      expect: () => [
        isA<CaptionsEditorState>()
            .having((s) => s.status, 'status', CaptionsEditorStatus.ready)
            .having((s) => s.failure, 'failure', isNull)
            .having((s) => s.cues, 'cues', hasLength(1))
            .having((s) => s.cues.single.text, 'blank cue text', isEmpty),
      ],
    );

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'updateCueText replaces only the addressed cue',
      build: () => build(
        initialCues: const [
          cue,
          CaptionCue(
            id: 'cue-1',
            text: 'World.',
            start: Duration(seconds: 2),
            end: Duration(seconds: 3),
          ),
        ],
      ),
      act: (cubit) => cubit.updateCueText('cue-1', 'Divine.'),
      expect: () => [
        isA<CaptionsEditorState>().having(
          (s) => s.cues.map((c) => c.text).toList(),
          'texts',
          ['Hello.', 'Divine.'],
        ),
      ],
    );

    group('word timings', () {
      const spoken = CaptionCue(
        id: 'cue-0',
        text: 'Helo world',
        start: Duration.zero,
        end: Duration(seconds: 2),
        words: [
          CaptionSegment(
            text: 'Helo',
            start: Duration(milliseconds: 200),
            end: Duration(milliseconds: 600),
          ),
          CaptionSegment(
            text: 'world',
            start: Duration(milliseconds: 900),
            end: Duration(milliseconds: 1400),
          ),
        ],
      );

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'updateCueText keeps them through a spelling fix',
        build: () => build(initialCues: const [spoken]),
        act: (cubit) => cubit.updateCueText('cue-0', 'Hello world'),
        expect: () => [
          isA<CaptionsEditorState>().having(
            (s) => s.cues.single.wordTimings.map(
              (w) => (w.text, w.start, w.end),
            ),
            'word timings',
            [
              (
                'Hello',
                const Duration(milliseconds: 200),
                const Duration(milliseconds: 600),
              ),
              (
                'world',
                const Duration(milliseconds: 900),
                const Duration(milliseconds: 1400),
              ),
            ],
          ),
        ],
      );

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'updateCueText keeps them when a word is deleted and typed back',
        build: () => build(initialCues: const [spoken]),
        act: (cubit) => cubit
          ..updateCueText('cue-0', 'Helo ')
          ..updateCueText('cue-0', 'Helo w')
          ..updateCueText('cue-0', 'Helo world'),
        skip: 2,
        expect: () => [
          isA<CaptionsEditorState>().having(
            (s) => s.cues.single.wordTimings,
            'word timings',
            spoken.words,
          ),
        ],
      );

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'updateCueTiming leaves them where they are spoken',
        build: () => build(initialCues: const [spoken]),
        act: (cubit) =>
            cubit.updateCueTiming('cue-0', end: const Duration(seconds: 4)),
        expect: () => [
          isA<CaptionsEditorState>()
              .having(
                (s) => s.cues.single.end,
                'end',
                const Duration(seconds: 4),
              )
              .having((s) => s.cues.single.words, 'words', spoken.words),
        ],
      );
    });

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'removeCue drops the addressed cue',
      build: () => build(initialCues: const [cue]),
      act: (cubit) => cubit.removeCue('cue-0'),
      expect: () => [
        isA<CaptionsEditorState>().having((s) => s.cues, 'cues', isEmpty),
      ],
    );

    group('updateCueTiming', () {
      const neighborCues = [
        cue,
        CaptionCue(
          id: 'cue-1',
          text: 'World.',
          start: Duration(seconds: 2),
          end: Duration(seconds: 3),
        ),
      ];

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'applies an in-range edit verbatim',
        build: () => build(initialCues: neighborCues),
        act: (cubit) => cubit.updateCueTiming(
          'cue-0',
          end: const Duration(milliseconds: 1500),
        ),
        expect: () => [
          isA<CaptionsEditorState>().having(
            (s) => s.cues.first.end,
            'end',
            const Duration(milliseconds: 1500),
          ),
        ],
      );

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'clamps the end only at the video duration (overlaps allowed)',
        build: () => build(initialCues: neighborCues),
        act: (cubit) => cubit
          // Extends past the next cue's start — allowed, cues may overlap.
          ..updateCueTiming('cue-0', end: const Duration(seconds: 5))
          // Extends past the video end — clamped to the total duration.
          ..updateCueTiming('cue-1', end: const Duration(seconds: 30)),
        expect: () => [
          isA<CaptionsEditorState>().having(
            (s) => s.cues.first.end,
            'end',
            const Duration(seconds: 5),
          ),
          isA<CaptionsEditorState>().having(
            (s) => s.cues.last.end,
            'end',
            const Duration(seconds: 6),
          ),
        ],
      );

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'brings a caption past the end of a shortened video back in whole',
        build: () => build(
          initialCues: const [
            CaptionCue(
              id: 'late',
              text: 'Late.',
              start: Duration(seconds: 7),
              end: Duration(seconds: 8),
            ),
          ],
        ),
        act: (cubit) => cubit.updateCueTiming(
          'late',
          end: const Duration(milliseconds: 7900),
        ),
        expect: () => [
          isA<CaptionsEditorState>()
              .having(
                (s) => s.cues.single.start,
                'start',
                const Duration(milliseconds: 5800),
              )
              .having(
                (s) => s.cues.single.end,
                'end',
                const Duration(seconds: 6),
              ),
        ],
      );

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'clamps the start only at zero and the minimum duration',
        build: () => build(initialCues: neighborCues),
        act: (cubit) => cubit
          // Runs before the previous cue's end — allowed, cues may overlap.
          ..updateCueTiming('cue-1', start: Duration.zero)
          // Past its own end — clamped to end minus the minimum duration.
          ..updateCueTiming('cue-1', start: const Duration(seconds: 10)),
        expect: () => [
          isA<CaptionsEditorState>().having(
            (s) => s.cues.last.start,
            'start',
            Duration.zero,
          ),
          isA<CaptionsEditorState>().having(
            (s) => s.cues.last.start,
            'start',
            const Duration(milliseconds: 2800),
          ),
        ],
      );

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'ignores unknown cues and no-op edits',
        build: () => build(initialCues: const [cue]),
        act: (cubit) => cubit
          ..updateCueTiming('missing', start: Duration.zero)
          ..updateCueTiming('cue-0', start: Duration.zero),
        expect: () => const <CaptionsEditorState>[],
      );
    });

    group('addCue', () {
      CaptionCue spoken(String id, int startMs, int endMs) => CaptionCue(
        id: id,
        text: 'Text.',
        start: Duration(milliseconds: startMs),
        end: Duration(milliseconds: endMs),
      );

      /// Adds a cue to [cues] in the 6 s video and returns where it went.
      (int index, int startMs, int endMs) add(List<CaptionCue> cues) {
        final cubit = build(initialCues: cues);
        addTearDown(cubit.close);
        expect(cubit.canAddCue, isTrue);

        cubit.addCue();

        final added = cubit.state.selectedCue!;
        expect(added.text, isEmpty);
        expect(cubit.state.cues, hasLength(cues.length + 1));
        return (
          cubit.state.cues.indexOf(added),
          added.start.inMilliseconds,
          added.end.inMilliseconds,
        );
      }

      test('starts where the last cue ends', () {
        expect(add([spoken('a', 0, 1900)]), (1, 1900, 3900));
      });

      test('ends with the video instead of moving over the last cue', () {
        expect(add([spoken('a', 0, 5500)]), (1, 5500, 6000));
      });

      test('starts after the cue that ends last, not the one listed last', () {
        expect(
          add([spoken('a', 2000, 4500), spoken('b', 0, 1000)]),
          (2, 4500, 6000),
        );
      });

      test('fills the longest gap once the last cue ends with the video', () {
        expect(
          add([
            spoken('a', 500, 1000),
            spoken('b', 2200, 3000),
            spoken('c', 3400, 6000),
          ]),
          (1, 1000, 2200),
        );
      });

      test('does nothing without room for another cue', () {
        final cues = [spoken('a', 0, 3000), spoken('b', 3100, 5900)];
        final cubit = build(initialCues: cues);
        addTearDown(cubit.close);
        expect(cubit.canAddCue, isFalse);

        cubit.addCue();

        expect(cubit.state.cues, cues);
        expect(cubit.state.selectedCueId, isNull);
      });

      test('ignores gaps past the end of a shortened video', () {
        final cues = [spoken('a', 0, 6000), spoken('b', 8000, 10000)];
        final cubit = build(initialCues: cues);
        addTearDown(cubit.close);
        expect(cubit.canAddCue, isFalse);

        cubit.addCue();

        expect(cubit.state.cues, cues);
        expect(cubit.state.selectedCueId, isNull);
      });

      test('clamps a gap that straddles the end of a shortened video', () {
        expect(
          add([spoken('a', 0, 5000), spoken('b', 8000, 10000)]),
          (1, 5000, 6000),
        );
      });
    });

    test('choosing a style burns the captions in, CC only takes them out '
        'again', () {
      final cubit = build(initialCues: const [cue])..setPreset('pop');
      addTearDown(cubit.close);

      expect(cubit.state.track.burnIn, isTrue);
      expect(cubit.state.track.presetId, 'pop');

      cubit.setCcOnly();
      expect(cubit.state.track.burnIn, isFalse);
      expect(cubit.state.track.presetId, 'pop');
      expect(cubit.state.track.cues, equals(const [cue]));
    });

    group('the open cue', () {
      test('is the one written next', () {
        final cubit = build(initialCues: const [cue])..addCue();
        addTearDown(cubit.close);

        expect(cubit.state.selectedCue, cubit.state.cues.last);
        expect(cubit.state.selectedCue?.text, isEmpty);
      });

      test('closes when it is removed, and stays when another is', () {
        const other = CaptionCue(
          id: 'other',
          text: 'Other.',
          start: Duration(seconds: 2),
          end: Duration(seconds: 3),
        );
        final cubit = build(initialCues: const [cue, other])
          ..selectCue('cue-0')
          ..removeCue('other');
        addTearDown(cubit.close);
        expect(cubit.state.selectedCueId, 'cue-0');

        cubit.removeCue('cue-0');
        expect(cubit.state.selectedCueId, isNull);
      });
    });

    group('splitCue', () {
      const sentence = CaptionCue(
        id: 'cue-0',
        text: 'one two three four',
        start: Duration.zero,
        end: Duration(seconds: 4),
      );

      List<String> split({int? caret, Duration? playhead}) {
        final cubit = build(initialCues: const [sentence])
          ..splitCue('cue-0', caret: caret, playhead: playhead);
        addTearDown(cubit.close);
        return [for (final cue in cubit.state.cues) cue.text];
      }

      test('cuts at the text cursor', () {
        expect(
          split(caret: 3, playhead: const Duration(seconds: 3)),
          ['one', 'two three four'],
        );
      });

      test('cuts at the playhead without a cursor inside the text', () {
        final last = sentence.wordTimings.last.start;
        expect(split(playhead: last), ['one two three', 'four']);
        expect(split(caret: 18, playhead: last), ['one two three', 'four']);
      });

      test('cuts in the middle when nothing says where', () {
        expect(split(), ['one two', 'three four']);
        expect(
          split(caret: 0, playhead: const Duration(seconds: 9)),
          ['one two', 'three four'],
        );
      });

      test('remembers which opened caption the pieces come from', () {
        final cubit = build(initialCues: const [sentence])..splitCue('cue-0');
        addTearDown(cubit.close);
        final second = cubit.state.cues.last.id;
        cubit.splitCue(second);

        expect(cubit.state.cues, hasLength(3));
        expect(cubit.state.splitOrigins, {
          second: 'cue-0',
          cubit.state.cues.last.id: 'cue-0',
        });
      });

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'leaves a single word alone',
        build: () => build(initialCues: const [cue]),
        act: (cubit) => cubit.splitCue('cue-0'),
        expect: () => const <CaptionsEditorState>[],
      );
    });

    group('mergeWithNext', () {
      const next = CaptionCue(
        id: 'cue-1',
        text: 'World.',
        start: Duration(seconds: 2),
        end: Duration(seconds: 3),
      );

      test('joins a caption with the one after it', () {
        final cubit = build(initialCues: const [cue, next])
          ..mergeWithNext('cue-0');
        addTearDown(cubit.close);

        final merged = cubit.state.cues.single;
        expect(merged.id, 'cue-0');
        expect(merged.text, 'Hello. World.');
        expect(merged.end, const Duration(seconds: 3));
      });

      blocTest<CaptionsEditorCubit, CaptionsEditorState>(
        'leaves the last caption alone',
        build: () => build(initialCues: const [cue, next]),
        act: (cubit) => cubit.mergeWithNext('cue-1'),
        expect: () => const <CaptionsEditorState>[],
      );
    });

    group('committedCues', () {
      const cleared = CaptionCue(
        id: 'cue-cleared',
        text: '   ',
        start: Duration(seconds: 1),
        end: Duration(seconds: 2),
      );
      const early = CaptionCue(
        id: 'cue-early',
        text: 'First',
        start: Duration(seconds: 1),
        end: Duration(seconds: 2),
      );
      const late_ = CaptionCue(
        id: 'cue-late',
        text: 'Second',
        start: Duration(seconds: 3),
        end: Duration(seconds: 4),
      );

      test('drops cleared cues and sorts the rest by start time', () {
        final cubit = build(initialCues: const [late_, cleared, early]);
        addTearDown(cubit.close);

        expect(cubit.state.committedCues, equals(const [early, late_]));
      });

      test('committedTrack carries the normalized cues', () {
        final cubit = build(initialCues: const [late_, cleared, early])
          ..setPreset('classic');
        addTearDown(cubit.close);

        expect(cubit.state.committedTrack.cues, equals(const [early, late_]));
        expect(cubit.state.committedTrack.burnIn, isTrue);
        expect(cubit.state.committedTrack.presetId, equals('classic'));
      });

      test('does not mutate the editable cue order', () {
        final cubit = build(initialCues: const [late_, cleared, early]);
        addTearDown(cubit.close);

        cubit.state.committedCues;
        expect(cubit.state.cues, equals(const [late_, cleared, early]));
      });

      test('previewCues shows the captions in timeline order', () {
        final cubit = build(initialCues: const [late_, cleared, early]);
        addTearDown(cubit.close);

        expect(
          cubit.state.previewCues,
          equals(const CaptionPreviewCues('First', 'Second')),
        );
      });
    });

    const customStyle = CaptionCustomStyle(
      fontIndex: 2,
      color: Color(0xFFFF0000),
      background: Color(0x80000000),
      colorMode: LayerBackgroundMode.onlyColor,
      animation: CaptionAnimationStyle.spring,
    );

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'setCustomStyle applies the custom style',
      build: () => build(initialCues: const [cue]),
      act: (cubit) => cubit.setCustomStyle(customStyle),
      expect: () => [
        isA<CaptionsEditorState>()
            .having((s) => s.customStyle, 'customStyle', customStyle)
            .having((s) => s.hasCustomStyle, 'hasCustomStyle', true),
      ],
    );

    blocTest<CaptionsEditorCubit, CaptionsEditorState>(
      'setPreset clears an active custom style',
      build: () => build(initialCues: const [cue]),
      act: (cubit) => cubit
        ..setCustomStyle(customStyle)
        ..setPreset('mono'),
      expect: () => [
        isA<CaptionsEditorState>().having(
          (s) => s.customStyle,
          'customStyle',
          customStyle,
        ),
        isA<CaptionsEditorState>()
            .having((s) => s.customStyle, 'customStyle', isNull)
            .having((s) => s.presetId, 'presetId', 'mono'),
      ],
    );
  });
}
