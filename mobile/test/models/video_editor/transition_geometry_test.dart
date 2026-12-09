import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/animation_curve_easing.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show AnimationCurve, ClipTransition, ClipTransitionType, EditorVideo;

void main() {
  const dissolve = ClipTransition(type: ClipTransitionType.dissolve);
  const fadeToBlack = ClipTransition(type: ClipTransitionType.fadeToBlack);

  group('transitionConsumedPerSide', () {
    test('an overlap consumes twice its duration per side', () {
      final t = dissolve.copyWith(duration: const Duration(milliseconds: 400));
      expect(
        transitionConsumedPerSide(
          const Duration(seconds: 3),
          const Duration(seconds: 3),
          t,
        ),
        equals(const Duration(milliseconds: 800)),
      );
    });

    test('a dip consumes half its duration per side', () {
      final t = fadeToBlack.copyWith(duration: const Duration(seconds: 2));
      expect(
        transitionConsumedPerSide(
          const Duration(seconds: 3),
          const Duration(seconds: 3),
          t,
        ),
        equals(const Duration(seconds: 1)),
      );
    });

    test('clamps to the shorter of the two adjacent clips', () {
      final t = fadeToBlack.copyWith(duration: const Duration(seconds: 4));
      // Half of 4s = 2s, but the shorter clip is only 1s.
      expect(
        transitionConsumedPerSide(
          const Duration(seconds: 1),
          const Duration(seconds: 3),
          t,
        ),
        equals(const Duration(seconds: 1)),
      );
    });
  });

  group('transitionDurationForConsumed', () {
    test('inverts the overlap geometry (consumed × 0.5)', () {
      expect(
        transitionDurationForConsumed(
          const Duration(milliseconds: 800),
          ClipTransitionType.dissolve,
        ),
        equals(const Duration(milliseconds: 400)),
      );
    });

    test('inverts the dip geometry (consumed × 2)', () {
      expect(
        transitionDurationForConsumed(
          const Duration(milliseconds: 500),
          ClipTransitionType.fadeToBlack,
        ),
        equals(const Duration(seconds: 1)),
      );
    });

    test('returns zero when there is no room', () {
      expect(
        transitionDurationForConsumed(
          Duration.zero,
          ClipTransitionType.dissolve,
        ),
        equals(Duration.zero),
      );
      expect(
        transitionDurationForConsumed(
          const Duration(milliseconds: -10),
          ClipTransitionType.fadeToBlack,
        ),
        equals(Duration.zero),
      );
    });

    test('round-trips with transitionConsumedPerSide for in-bounds values', () {
      final t = dissolve.copyWith(duration: const Duration(milliseconds: 600));
      final consumed = transitionConsumedPerSide(
        const Duration(seconds: 5),
        const Duration(seconds: 5),
        t,
      );
      expect(
        transitionDurationForConsumed(consumed, ClipTransitionType.dissolve),
        equals(const Duration(milliseconds: 600)),
      );
    });
  });

  group('clampTransitions', () {
    DivineVideoClip clip(
      String id,
      Duration duration, {
      ClipTransition? transition,
      double? playbackSpeed,
    }) => DivineVideoClip(
      id: id,
      video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
      duration: duration,
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      transition: transition,
      playbackSpeed: playbackSpeed,
    );

    test('keeps the last clip transition as the loop-restart wrap', () {
      // The last clip's transition is no longer dropped: it wraps the last
      // clip's tail into the first clip's head. A 500ms dissolve fits two 2s
      // clips, so it passes through unchanged.
      final clips = [
        clip('a', const Duration(seconds: 2)),
        clip('b', const Duration(seconds: 2), transition: dissolve),
      ];

      expect(clampTransitions(clips)['b'], equals(dissolve));
    });

    test('returns null for a clip with no transition', () {
      final clips = [
        clip('a', const Duration(seconds: 2)),
        clip('b', const Duration(seconds: 2)),
      ];

      expect(clampTransitions(clips)['a'], isNull);
    });

    test('passes an in-bounds overlap through unchanged', () {
      // Two 2s clips → overlap ceiling is half the shorter clip = 1s. 800ms is
      // within bounds.
      final eightHundred = dissolve.copyWith(
        duration: const Duration(milliseconds: 800),
      );
      final clips = [
        clip('a', const Duration(seconds: 2), transition: eightHundred),
        clip('b', const Duration(seconds: 2)),
      ];

      expect(clampTransitions(clips)['a'], equals(eightHundred));
    });

    test('clamps an overlap longer than half the shorter clip', () {
      final tooLong = dissolve.copyWith(
        duration: const Duration(milliseconds: 1500),
      );
      final clips = [
        clip('a', const Duration(seconds: 2), transition: tooLong),
        clip('b', const Duration(seconds: 2)),
      ];

      // Half the shorter (2s) clip = 1s.
      expect(
        clampTransitions(clips)['a']?.duration,
        equals(const Duration(seconds: 1)),
      );
    });

    test('lets a dip run up to twice the shorter clip', () {
      // Dips fade out then in (sequential), so a 1500ms dip on 2s clips
      // (ceiling 4s) is left unchanged where the same overlap would be clamped.
      final dip = fadeToBlack.copyWith(
        duration: const Duration(milliseconds: 1500),
      );
      final clips = [
        clip('a', const Duration(seconds: 2), transition: dip),
        clip('b', const Duration(seconds: 2)),
      ];

      expect(
        clampTransitions(clips)['a']?.duration,
        equals(const Duration(milliseconds: 1500)),
      );
    });

    test('clamps on playbackDuration for speed-changed clips', () {
      // A 2× clip of 4s source occupies 2s of playback → overlap ceiling 1s.
      final tooLong = dissolve.copyWith(
        duration: const Duration(milliseconds: 1500),
      );
      final clips = [
        clip(
          'a',
          const Duration(seconds: 4),
          transition: tooLong,
          playbackSpeed: 2,
        ),
        clip('b', const Duration(seconds: 4), playbackSpeed: 2),
      ];

      expect(
        clampTransitions(clips)['a']?.duration,
        equals(const Duration(seconds: 1)),
      );
    });

    test('splits a shared middle clip between two over-consuming dips', () {
      // 3×1s clips with 2s dips on both boundaries. Each dip alone would consume
      // the whole 1s middle clip; together they must not overlap, so each is
      // clamped to 1s (0.5s consumed per side → head + tail exactly fills the
      // middle clip). This is what fixes the "both halves the same color" bug.
      final dip2s = fadeToBlack.copyWith(duration: const Duration(seconds: 2));
      final clips = [
        clip('a', const Duration(seconds: 1), transition: dip2s),
        clip('b', const Duration(seconds: 1), transition: dip2s),
        clip('c', const Duration(seconds: 1)),
      ];

      final clamped = clampTransitions(clips);
      expect(clamped['a']?.duration, equals(const Duration(seconds: 1)));
      expect(clamped['b']?.duration, equals(const Duration(seconds: 1)));
      expect(clamped['c'], isNull);
    });

    test('splits a shared middle clip between two over-consuming overlaps', () {
      // 3×1s clips with a dissolve at the overlap ceiling (500ms) on both
      // boundaries. Each alone would consume the whole 1s middle clip, leaving
      // no solo body — and the native overlap (planOverlap) then falls back to
      // a hard cut, dropping the transition. Clamped, they split the clip: each
      // becomes 250ms so the middle keeps 500ms of solo body for both blends.
      final overlap500 = dissolve.copyWith(
        duration: const Duration(milliseconds: 500),
      );
      final clips = [
        clip('a', const Duration(seconds: 1), transition: overlap500),
        clip('b', const Duration(seconds: 1), transition: overlap500),
        clip('c', const Duration(seconds: 1)),
      ];

      final clamped = clampTransitions(clips);
      expect(clamped['a']?.duration, equals(const Duration(milliseconds: 250)));
      expect(clamped['b']?.duration, equals(const Duration(milliseconds: 250)));
    });

    test('does not reduce a single dip even when the middle clip is short', () {
      // Only the first boundary has a transition, so the 1s middle clip is
      // consumed from one side only — the dip keeps its full (in-bounds) length.
      final dip1s = fadeToBlack.copyWith(duration: const Duration(seconds: 1));
      final clips = [
        clip('a', const Duration(seconds: 1), transition: dip1s),
        clip('b', const Duration(seconds: 1)),
        clip('c', const Duration(seconds: 1)),
      ];

      final clamped = clampTransitions(clips);
      expect(clamped['a']?.duration, equals(const Duration(seconds: 1)));
    });

    test(
      'scales the two boundaries by their demand on an over-consumed clip',
      () {
        // The middle clip (1s) is over-consumed: its incoming dip wants 1s/side
        // (2s dip) and its outgoing overlap wants 1s/side (500ms dissolve). They
        // share the 1s budget proportionally to their equal demand → 0.5s each,
        // so neither side over-runs and the clip is split between them.
        final dip2s = fadeToBlack.copyWith(
          duration: const Duration(seconds: 2),
        );
        final overlap500 = dissolve.copyWith(
          duration: const Duration(milliseconds: 500),
        );
        final clips = [
          clip('a', const Duration(seconds: 1), transition: dip2s),
          clip('b', const Duration(seconds: 1), transition: overlap500),
          clip('c', const Duration(seconds: 1)),
        ];

        final clamped = clampTransitions(clips);
        // Dip: 0.5s consumed → duration 1s. Overlap: 0.5s consumed → duration
        // 250ms.
        expect(clamped['a']?.duration, equals(const Duration(seconds: 1)));
        expect(
          clamped['b']?.duration,
          equals(const Duration(milliseconds: 250)),
        );
      },
    );
  });

  group('output timeline', () {
    DivineVideoClip clip(
      String id,
      Duration duration, {
      ClipTransition? transition,
    }) => DivineVideoClip(
      id: id,
      video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
      duration: duration,
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      transition: transition,
    );

    group('renderedOutputDuration', () {
      test('subtracts the blend of an overlap from the total', () {
        // 2×1s with a 500ms dissolve → the blend removes 500ms → 1.5s.
        final overlap500 = dissolve.copyWith(
          duration: const Duration(milliseconds: 500),
        );
        final clips = [
          clip('a', const Duration(seconds: 1), transition: overlap500),
          clip('b', const Duration(seconds: 1)),
        ];

        expect(
          renderedOutputDuration(clips),
          equals(const Duration(milliseconds: 1500)),
        );
      });

      test('leaves the total unchanged for dips', () {
        // Dips fade out then in without overlapping, so the timeline length is
        // unchanged: 3×1s with two dips stays 3s.
        final dip = fadeToBlack.copyWith(duration: const Duration(seconds: 1));
        final clips = [
          clip('a', const Duration(seconds: 1), transition: dip),
          clip('b', const Duration(seconds: 1), transition: dip),
          clip('c', const Duration(seconds: 1)),
        ];

        expect(
          renderedOutputDuration(clips),
          equals(const Duration(seconds: 3)),
        );
      });

      test('equals the sum when there are no transitions', () {
        final clips = [
          clip('a', const Duration(seconds: 1)),
          clip('b', const Duration(milliseconds: 500)),
        ];

        expect(
          renderedOutputDuration(clips),
          equals(const Duration(milliseconds: 1500)),
        );
      });
    });

    group('editorToOutputPosition', () {
      // 2×1s with a 500ms dissolve: editor axis 0..2s, output axis 0..1.5s.
      // The blend covers editor [0.5s, 1.5s] (2×500ms) → 500ms of output.
      final overlap500 = dissolve.copyWith(
        duration: const Duration(milliseconds: 500),
      );
      final clips = [
        clip('a', const Duration(seconds: 1), transition: overlap500),
        clip('b', const Duration(seconds: 1)),
      ];

      test('exposes both editor clock boundaries without the loop wrap', () {
        expect(TransitionTimelineMap.fromClips(clips).clockBoundaries, [
          const Duration(milliseconds: 500),
          const Duration(milliseconds: 1500),
        ]);
        expect(
          TransitionTimelineMap.fromClips([
            clip('a', const Duration(seconds: 1), transition: overlap500),
          ]).clockBoundaries,
          isEmpty,
        );
      });

      test('is the identity before the blend region', () {
        expect(
          editorToOutputPosition(clips, const Duration(milliseconds: 250)),
          equals(const Duration(milliseconds: 250)),
        );
      });

      test('compresses 2:1 inside the blend region', () {
        // Boundary at editor 1s is the blend midpoint → output 0.75s.
        expect(
          editorToOutputPosition(clips, const Duration(seconds: 1)),
          equals(const Duration(milliseconds: 750)),
        );
      });

      test('maps the editor end onto the output end', () {
        expect(
          editorToOutputPosition(clips, const Duration(seconds: 2)),
          equals(const Duration(milliseconds: 1500)),
        );
      });

      test('is the identity when no transition shortens the timeline', () {
        final plain = [
          clip('a', const Duration(seconds: 1)),
          clip('b', const Duration(seconds: 1)),
        ];

        expect(
          editorToOutputPosition(plain, const Duration(milliseconds: 1500)),
          equals(const Duration(milliseconds: 1500)),
        );
      });
    });

    group('outputToEditorPosition', () {
      // 2×1s with a 500ms dissolve: editor axis 0..2s, output axis 0..1.5s.
      // The blend covers editor [0.5s, 1.5s] (2×500ms) → 500ms of output.
      final overlap500 = dissolve.copyWith(
        duration: const Duration(milliseconds: 500),
      );
      final clips = [
        clip('a', const Duration(seconds: 1), transition: overlap500),
        clip('b', const Duration(seconds: 1)),
      ];

      test('is the identity before the blend region', () {
        expect(
          outputToEditorPosition(clips, const Duration(milliseconds: 250)),
          equals(const Duration(milliseconds: 250)),
        );
      });

      test('expands 1:2 inside the blend region', () {
        // Output 0.75s sits at the blend midpoint → editor boundary 1s.
        expect(
          outputToEditorPosition(clips, const Duration(milliseconds: 750)),
          equals(const Duration(seconds: 1)),
        );
      });

      test('maps the output end onto the editor end', () {
        expect(
          outputToEditorPosition(clips, const Duration(milliseconds: 1500)),
          equals(const Duration(seconds: 2)),
        );
      });

      test('clamps a negative output to zero', () {
        expect(
          outputToEditorPosition(clips, const Duration(milliseconds: -100)),
          equals(Duration.zero),
        );
      });

      test('round-trips with editorToOutputPosition', () {
        for (final editorMs in [0, 250, 500, 750, 1000, 1250, 1500, 2000]) {
          final editor = Duration(milliseconds: editorMs);
          final output = editorToOutputPosition(clips, editor);
          expect(
            outputToEditorPosition(clips, output),
            equals(editor),
            reason: 'editor ${editorMs}ms should survive a round-trip',
          );
        }
      });

      test('is the identity when no transition shortens the timeline', () {
        final plain = [
          clip('a', const Duration(seconds: 1)),
          clip('b', const Duration(seconds: 1)),
        ];

        expect(
          outputToEditorPosition(plain, const Duration(milliseconds: 1500)),
          equals(const Duration(milliseconds: 1500)),
        );
      });
    });

    group(TransitionTimelineMap, () {
      final overlap500 = dissolve.copyWith(
        duration: const Duration(milliseconds: 500),
      );

      test('exposes editor and output durations for an overlap', () {
        final map = TransitionTimelineMap.fromClips([
          clip('a', const Duration(seconds: 1), transition: overlap500),
          clip('b', const Duration(seconds: 1)),
        ]);

        expect(map.editorDuration, equals(const Duration(seconds: 2)));
        expect(map.outputDuration, equals(const Duration(milliseconds: 1500)));
      });

      test('loops where the output ends, or where the export stops', () {
        final short = TransitionTimelineMap.fromClips([
          clip('a', const Duration(seconds: 1), transition: overlap500),
          clip('b', const Duration(seconds: 1)),
        ]);
        final long = TransitionTimelineMap.fromClips([
          clip('a', const Duration(seconds: 5), transition: overlap500),
          clip('b', const Duration(seconds: 5)),
        ]);

        expect(short.loopPoint, const Duration(milliseconds: 1500));
        expect(long.outputDuration, const Duration(milliseconds: 9500));
        expect(long.loopPoint, VideoEditorConstants.maxDuration);
      });

      test('loops where the clips end through all clips, placing time '
          'alike', () {
        final long = TransitionTimelineMap.fromClips([
          clip('a', const Duration(seconds: 5), transition: overlap500),
          clip('b', const Duration(seconds: 5)),
        ]);
        final throughAll = long.throughAllClips;

        expect(throughAll.loopPoint, const Duration(milliseconds: 9500));
        expect(throughAll.exportEnd, VideoEditorConstants.maxDuration);
        expect(
          throughAll.editorToOutput(const Duration(seconds: 8)),
          long.editorToOutput(const Duration(seconds: 8)),
        );
        expect(throughAll, isNot(long));
      });

      test('is equal for clips that place time alike', () {
        final map = TransitionTimelineMap.fromClips([
          clip('a', const Duration(seconds: 1), transition: overlap500),
          clip('b', const Duration(seconds: 2)),
        ]);
        final same = TransitionTimelineMap.fromClips([
          clip('c', const Duration(seconds: 1), transition: overlap500),
          clip('d', const Duration(seconds: 2)),
        ]);
        // Same lengths, but the blend starts half a second later.
        final shifted = TransitionTimelineMap.fromClips([
          clip('a', const Duration(milliseconds: 1500), transition: overlap500),
          clip('b', const Duration(milliseconds: 1500)),
        ]);

        expect(same, equals(map));
        expect(same.hashCode, map.hashCode);
        expect(shifted.editorDuration, map.editorDuration);
        expect(shifted.outputDuration, map.outputDuration);
        expect(shifted, isNot(equals(map)));
      });

      test('editor and output durations match for a dip', () {
        final dip500 = fadeToBlack.copyWith(
          duration: const Duration(milliseconds: 500),
        );
        final map = TransitionTimelineMap.fromClips([
          clip('a', const Duration(seconds: 1), transition: dip500),
          clip('b', const Duration(seconds: 1)),
        ]);

        expect(map.editorDuration, equals(map.outputDuration));
      });

      group('editorToOutputOrNull', () {
        test('returns null for a null position', () {
          final map = TransitionTimelineMap.fromClips([
            clip('a', const Duration(seconds: 1), transition: overlap500),
            clip('b', const Duration(seconds: 1)),
          ]);

          expect(map.editorToOutputOrNull(null), isNull);
        });

        test('maps a non-null position like editorToOutput', () {
          final map = TransitionTimelineMap.fromClips([
            clip('a', const Duration(seconds: 1), transition: overlap500),
            clip('b', const Duration(seconds: 1)),
          ]);

          // The editor end (2s) lands on the shorter output end (1.5s).
          expect(
            map.editorToOutputOrNull(const Duration(seconds: 2)),
            equals(map.editorToOutput(const Duration(seconds: 2))),
          );
          expect(
            map.editorToOutputOrNull(const Duration(seconds: 2)),
            equals(const Duration(milliseconds: 1500)),
          );
        });

        test('is the identity when no transition shortens the timeline', () {
          final map = TransitionTimelineMap.fromClips([
            clip('a', const Duration(seconds: 1)),
            clip('b', const Duration(seconds: 1)),
          ]);

          expect(
            map.editorToOutputOrNull(const Duration(milliseconds: 1500)),
            equals(const Duration(milliseconds: 1500)),
          );
        });
      });
    });
  });

  group('loop-restart wrap', () {
    DivineVideoClip clip(
      String id,
      Duration duration, {
      ClipTransition? transition,
    }) => DivineVideoClip(
      id: id,
      video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
      duration: duration,
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      transition: transition,
    );

    group('clampTransitions', () {
      test('passes an in-bounds single-clip wrap through unchanged', () {
        // One 4s clip: an 800ms dissolve carves 1.6s head + 1.6s tail, leaving
        // an 0.8s middle body, so it fits and is not reduced.
        final wrap = dissolve.copyWith(
          duration: const Duration(milliseconds: 800),
        );
        expect(
          clampTransitions([
            clip('a', const Duration(seconds: 4), transition: wrap),
          ])['a'],
          equals(wrap),
        );
      });

      test('clamps a single-clip wrap that would consume the whole clip', () {
        // A 1500ms dissolve on a 2s clip wants 2×(1500×2)=6s of a 2s clip; the
        // head+tail budget caps it to half the clip per side → 500ms.
        final tooLong = dissolve.copyWith(
          duration: const Duration(milliseconds: 1500),
        );
        expect(
          clampTransitions([
            clip('a', const Duration(seconds: 2), transition: tooLong),
          ])['a']?.duration,
          equals(const Duration(milliseconds: 500)),
        );
      });

      test('passes an in-bounds multi-clip wrap through unchanged', () {
        // Two 4s clips, no interior transition: a 500ms dissolve carves 1s from
        // the last clip's tail and 1s from the first clip's head, both fit.
        final wrap = dissolve.copyWith(
          duration: const Duration(milliseconds: 500),
        );
        final clips = [
          clip('a', const Duration(seconds: 4)),
          clip('b', const Duration(seconds: 4), transition: wrap),
        ];

        expect(clampTransitions(clips)['b'], equals(wrap));
      });
    });

    // The loop-restart wrap's blend plays at the loop point, past the last
    // clip, so it shortens the output length without adding a blend region to
    // the position mapping — the ruler and playhead map exactly as without a
    // wrap and never go negative or run past the editor timeline.
    group('editor↔output map', () {
      test('renderedOutputDuration subtracts an overlap wrap blend', () {
        final wrap = dissolve.copyWith(
          duration: const Duration(milliseconds: 800),
        );
        expect(
          renderedOutputDuration([
            clip('a', const Duration(seconds: 4), transition: wrap),
          ]),
          equals(const Duration(milliseconds: 3200)),
        );
      });

      test('renderedOutputDuration keeps a dip wrap at full length', () {
        final wrap = fadeToBlack.copyWith(
          duration: const Duration(seconds: 1),
        );
        expect(
          renderedOutputDuration([
            clip('a', const Duration(seconds: 4), transition: wrap),
          ]),
          equals(const Duration(seconds: 4)),
        );
      });

      test('renderedOutputDuration subtracts interior and wrap blends', () {
        // The interior a→b dissolve and the wrap on b each remove their 500ms
        // blend: 4s − 0.5s − 0.5s.
        final t = dissolve.copyWith(
          duration: const Duration(milliseconds: 500),
        );
        final clips = [
          clip('a', const Duration(seconds: 2), transition: t),
          clip('b', const Duration(seconds: 2), transition: t),
        ];

        expect(
          renderedOutputDuration(clips),
          equals(const Duration(seconds: 3)),
        );
      });

      test('editorToOutputPosition is the identity for a single-clip wrap', () {
        final wrap = dissolve.copyWith(
          duration: const Duration(milliseconds: 800),
        );
        final clips = [
          clip('a', const Duration(seconds: 4), transition: wrap),
        ];
        expect(
          editorToOutputPosition(clips, const Duration(seconds: 2)),
          equals(const Duration(seconds: 2)),
        );
        expect(
          editorToOutputPosition(clips, const Duration(seconds: 4)),
          equals(const Duration(seconds: 4)),
        );
      });
    });

    group(LoopWrapDisplay, () {
      test('is none without a loop transition', () {
        final display = LoopWrapDisplay.fromClips([
          clip('a', const Duration(seconds: 3)),
        ]);
        expect(display.isActive, isFalse);
        expect(
          display.displayTotal([clip('a', const Duration(seconds: 3))]),
          equals(const Duration(seconds: 3)),
        );
      });

      test('shortens first head + last tail and appends the overlap seam', () {
        // 500ms dissolve → export trims 500ms from first head (1×blend), while
        // the preview seam consumes 1s from last tail (lead-in + blend) and
        // plays 1s (lead-in + blend, trimming the unblended lead-out).
        final wrap = dissolve.copyWith(
          duration: const Duration(milliseconds: 500),
        );
        final clips = [
          clip('a', const Duration(seconds: 3)),
          clip('b', const Duration(seconds: 3), transition: wrap),
        ];
        final display = LoopWrapDisplay.fromClips(clips);

        expect(
          display.headConsumed,
          equals(const Duration(milliseconds: 500)),
        );
        expect(display.tailConsumed, equals(const Duration(seconds: 1)));
        expect(display.seamDuration, equals(const Duration(seconds: 1)));
        expect(
          display.displayDuration(clips.first, isFirst: true, isLast: false),
          equals(const Duration(milliseconds: 2500)),
        );
        expect(
          display.displayDuration(clips.last, isFirst: false, isLast: true),
          equals(const Duration(seconds: 2)),
        );
        // Total = 2.5s + 2s + 1s = 5.5s — exactly the export length
        // (6s − 500ms blend).
        expect(
          display.displayTotal(clips),
          equals(const Duration(milliseconds: 5500)),
        );
      });

      test('keeps the total unchanged for a dip wrap', () {
        // Dips don't shorten the export; consumed head+tail return in full via
        // the seam region: total stays Σ.
        final wrap = fadeToBlack.copyWith(
          duration: const Duration(seconds: 1),
        );
        final clips = [
          clip('a', const Duration(seconds: 3), transition: wrap),
        ];
        final display = LoopWrapDisplay.fromClips(clips);

        expect(
          display.headConsumed,
          equals(const Duration(milliseconds: 500)),
        );
        expect(
          display.tailConsumed,
          equals(const Duration(milliseconds: 500)),
        );
        expect(display.seamDuration, equals(const Duration(seconds: 1)));
        expect(
          display.displayTotal(clips),
          equals(const Duration(seconds: 3)),
        );
      });

      test('consumes both ends of a single clip', () {
        final wrap = dissolve.copyWith(
          duration: const Duration(milliseconds: 250),
        );
        final clips = [
          clip('a', const Duration(seconds: 3), transition: wrap),
        ];
        final display = LoopWrapDisplay.fromClips(clips);

        // 250ms dissolve → 250ms head + 500ms tail = 750ms from the same clip.
        expect(
          display.displayDuration(clips.first, isFirst: true, isLast: true),
          equals(const Duration(milliseconds: 2250)),
        );
      });
    });

    group('loopTransitionRoomPerSide', () {
      test('is half the playback for a single clip', () {
        expect(
          loopTransitionRoomPerSide([clip('a', const Duration(seconds: 4))]),
          equals(const Duration(seconds: 2)),
        );
      });

      test('is the shorter of the joined tail and head', () {
        expect(
          loopTransitionRoomPerSide([
            clip('a', const Duration(seconds: 3)),
            clip('b', const Duration(seconds: 2)),
          ]),
          equals(const Duration(seconds: 2)),
        );
      });

      test('excludes the neighbours own internal transitions', () {
        // a→b dissolve (500ms) consumes 1s of b's head, leaving 1s tail for the
        // wrap; a's own outgoing consumes 1s of its tail, leaving 2s head. The
        // tighter side (1s) wins.
        final internal = dissolve.copyWith(
          duration: const Duration(milliseconds: 500),
        );
        expect(
          loopTransitionRoomPerSide([
            clip('a', const Duration(seconds: 3), transition: internal),
            clip('b', const Duration(seconds: 2)),
          ]),
          equals(const Duration(seconds: 1)),
        );
      });
    });
  });

  group('flash transitions', () {
    const flash = ClipTransition(
      type: ClipTransitionType.flash,
      duration: Duration(milliseconds: 200),
    );
    Duration ms(int milliseconds) => Duration(milliseconds: milliseconds);
    Duration us(int microseconds) => Duration(microseconds: microseconds);

    DivineVideoClip clip(
      String id,
      Duration duration, {
      ClipTransition? transition,
    }) => DivineVideoClip(
      id: id,
      video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
      duration: duration,
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      transition: transition,
    );

    test('plays a flash within a second of the one before as a dissolve of '
        'the same length', () {
      // Flashes start 70.7 ms into their blends, at 1.07 s and 1.87 s of the
      // exported video, where they reach a quarter of white.
      final clips = [
        clip('a', ms(1200), transition: flash),
        clip('b', ms(1000), transition: flash),
        clip('c', ms(1200)),
      ];

      final clamped = clampTransitions(clips);

      expect(clamped['a'], flash);
      expect(
        clamped['b'],
        flash.copyWith(type: ClipTransitionType.dissolve),
      );
      expect(TransitionTimelineMap.fromClips(clips).flashes, [us(1070711)]);
      expect(renderedOutputDuration(clips), ms(3000));
    });

    test('keeps flashes a second or more apart', () {
      // Flashes start at 1.07 s and 2.87 s of the 4 s video.
      final clips = [
        clip('a', ms(1200), transition: flash),
        clip('b', ms(2000), transition: flash),
        clip('c', ms(1200)),
      ];

      final clamped = clampTransitions(clips);

      expect(clamped['a'], flash);
      expect(clamped['b'], flash);
      expect(TransitionTimelineMap.fromClips(clips).flashes, [
        us(1070711),
        us(2870711),
      ]);
    });

    test('times a flash by its curve', () {
      // The renderers ease the progress and brighten by (1 - |2p - 1|)^4 of
      // it: an ease-in 200 ms blend from 1.0 s reaches a quarter of white
      // 0.59 of the way in, where a linear one would be 0.35 in.
      final clips = [
        clip(
          'a',
          ms(1200),
          transition: flash.copyWith(curve: AnimationCurve.easeIn),
        ),
        clip('b', ms(1200)),
      ];

      expect(TransitionTimelineMap.fromClips(clips).flashes, [
        us(1118921),
      ]);
    });

    test('spaces flashes by where their curves first reach quarter white', () {
      // Their midpoints are 1 s apart, but the ease-in one flashes late and
      // the ease-out one early, 0.92 s apart.
      final clips = [
        clip(
          'a',
          ms(1200),
          transition: flash.copyWith(curve: AnimationCurve.easeIn),
        ),
        clip(
          'b',
          ms(1200),
          transition: flash.copyWith(curve: AnimationCurve.easeOut),
        ),
        clip('c', ms(1200)),
      ];

      final clamped = clampTransitions(clips);

      expect(clamped['a']?.type, ClipTransitionType.flash);
      expect(clamped['b']?.type, ClipTransitionType.dissolve);
    });

    test('locates the first flash onset on every native easing curve', () {
      for (final curve in AnimationCurve.values) {
        final map = TransitionTimelineMap.fromClips([
          clip('a', ms(3000), transition: flash.copyWith(curve: curve)),
          clip('b', ms(3000)),
        ]);
        final offset = map.flashes.single - ms(2800);
        final share = offset.inMicroseconds / flash.duration.inMicroseconds;
        final progress = curve.ease(share);
        final rise = 2 * progress;

        expect(
          rise * rise * rise * rise,
          closeTo(flashOnsetStrength, 0.0001),
          reason: curve.name,
        );
        // Bounce/elastic easing can turn back elsewhere. No earlier sample
        // may already have reached the onset we claim is the first one.
        for (var step = 0; step < 1000; step++) {
          final earlier = share * step / 1000;
          expect(curve.ease(earlier), lessThan(progress), reason: curve.name);
        }
      }
    });

    test('counts a light leak as a flash from where its light reaches a '
        'quarter of its peak', () {
      // The renderers light it by sin²(πp): a linear 300 ms blend from 0.9 s
      // reaches a quarter a sixth of the way in.
      final clips = [
        clip(
          'a',
          ms(1200),
          transition: const ClipTransition(
            type: ClipTransitionType.lightLeak,
            duration: Duration(milliseconds: 300),
          ),
        ),
        clip('b', ms(1200)),
      ];

      expect(TransitionTimelineMap.fromClips(clips).flashes, [us(950000)]);
    });

    test('spaces a light leak and a flash like two flashes', () {
      // The light leak starts at 1.03 s, the flash at 1.87 s.
      final clips = [
        clip(
          'a',
          ms(1200),
          transition: flash.copyWith(type: ClipTransitionType.lightLeak),
        ),
        clip('b', ms(1000), transition: flash),
        clip('c', ms(1200)),
      ];

      final clamped = clampTransitions(clips);

      expect(clamped['a']?.type, ClipTransitionType.lightLeak);
      expect(clamped['b']?.type, ClipTransitionType.dissolve);
    });

    test('locates the first light leak onset on every native easing curve', () {
      for (final curve in AnimationCurve.values) {
        final leak = flash.copyWith(
          type: ClipTransitionType.lightLeak,
          curve: curve,
        );
        final map = TransitionTimelineMap.fromClips([
          clip('a', ms(3000), transition: leak),
          clip('b', ms(3000)),
        ]);
        final share =
            (map.flashes.single - ms(2800)).inMicroseconds /
            leak.duration.inMicroseconds;
        final light = math.sin(math.pi * curve.ease(share));

        expect(
          light * light,
          closeTo(flashOnsetStrength, 0.001),
          reason: curve.name,
        );
      }
    });

    test('times an eased wrap flash from the start of its final blend', () {
      final map = TransitionTimelineMap.fromClips([
        clip('a', ms(1600), transition: flash.copyWith(curve: .easeOut)),
      ]);
      final offset = map.flashes.single - ms(1200);

      expect(map.outputDuration, ms(1400));
      // easeOut(t) = t(2-t), with the onset at p = fourthRoot(0.25) / 2.
      expect(offset.inMicroseconds, closeTo(39196, 1));
    });

    test('counts an onset before the export cap even if its peak is later', () {
      final clips = [
        clip('a', ms(6800), transition: flash.copyWith(duration: ms(1000))),
        clip('b', ms(3000)),
      ];

      expect(clampTransitions(clips)['a']?.type, ClipTransitionType.flash);
      expect(TransitionTimelineMap.fromClips(clips).flashes, [us(6153553)]);
      expect(TransitionTimelineMap.fromClips(clips).loopPoint, ms(6300));
    });

    test('plays the loop-restart flash as a dissolve when the first flash of '
        'the next pass follows within a second', () {
      // The wrap moves 200 ms of a's head to the end: a's flash starts at
      // 0.67 s, the wrap's at 1.47 s of the 1.6 s video, 0.8 s before the
      // next pass's first flash.
      final clips = [
        clip('a', ms(1000), transition: flash),
        clip('b', ms(1000), transition: flash),
      ];

      final clamped = clampTransitions(clips);

      expect(clamped['a'], flash);
      expect(
        clamped['b'],
        flash.copyWith(type: ClipTransitionType.dissolve),
      );
      expect(TransitionTimelineMap.fromClips(clips).flashes, [us(670711)]);
    });

    test('keeps a lone flash on a video that loops every second or slower, '
        'but not on a shorter one', () {
      final long = [clip('a', ms(1600), transition: flash)];
      final short = [
        clip(
          'a',
          ms(900),
          transition: flash.copyWith(duration: ms(100)),
        ),
      ];

      expect(clampTransitions(long)['a']?.type, ClipTransitionType.flash);
      expect(TransitionTimelineMap.fromClips(long).flashes, [us(1270711)]);
      expect(clampTransitions(short)['a']?.type, ClipTransitionType.dissolve);
      expect(TransitionTimelineMap.fromClips(short).flashes, isEmpty);
    });

    test('leaves a flash past the end of the export alone', () {
      // The export stops at 6.3 s; this flash would start at 6.87 s.
      final clips = [
        clip('a', ms(7000), transition: flash),
        clip('b', ms(1200)),
      ];

      expect(clampTransitions(clips)['a'], flash);
      expect(TransitionTimelineMap.fromClips(clips).flashes, isEmpty);
    });

    group('on a 60s recording', () {
      const minute = VideoEditorConstants.seriesMaxDuration;

      test('spaces flashes past where one video stops, inside the '
          'minute', () {
        // a's flash starts at 6.87 s and b's at 7.47 s: past where one video
        // stops, but well inside the minute.
        final clips = [
          clip('a', ms(7000), transition: flash),
          clip('b', ms(800), transition: flash),
          clip('c', ms(1200)),
        ];

        expect(clampTransitions(clips)['b'], flash);
        expect(TransitionTimelineMap.fromClips(clips).flashes, isEmpty);

        final clamped = clampTransitions(clips, maxOutputDuration: minute);
        expect(clamped['a'], flash);
        expect(
          clamped['b'],
          flash.copyWith(type: ClipTransitionType.dissolve),
        );
        expect(
          TransitionTimelineMap.fromClips(
            clips,
            maxOutputDuration: minute,
          ).flashes,
          [us(6870711)],
        );
      });

      test('loops where the minute ends, or the video before it', () {
        final short = [clip('a', ms(10000)), clip('b', ms(5000))];
        final long = [clip('a', ms(50000)), clip('b', ms(20000))];

        expect(TransitionTimelineMap.fromClips(short).loopPoint, ms(6300));
        expect(
          TransitionTimelineMap.fromClips(
            short,
            maxOutputDuration: minute,
          ).loopPoint,
          ms(15000),
        );
        expect(
          TransitionTimelineMap.fromClips(
            long,
            maxOutputDuration: minute,
          ).loopPoint,
          minute,
        );
      });

      test('tells maps of the same clips apart by where they stop', () {
        final clips = [clip('a', ms(10000))];

        expect(
          TransitionTimelineMap.fromClips(clips, maxOutputDuration: minute),
          isNot(TransitionTimelineMap.fromClips(clips)),
        );
      });
    });

    test('tells maps apart by their flashes alone', () {
      final dissolving = TransitionTimelineMap.fromClips([
        clip('a', ms(1200), transition: dissolve.copyWith(duration: ms(200))),
        clip('b', ms(1200)),
      ]);
      final flashing = TransitionTimelineMap.fromClips([
        clip('a', ms(1200), transition: flash),
        clip('b', ms(1200)),
      ]);

      expect(flashing.outputDuration, dissolving.outputDuration);
      expect(flashing, isNot(dissolving));
    });
  });
}
