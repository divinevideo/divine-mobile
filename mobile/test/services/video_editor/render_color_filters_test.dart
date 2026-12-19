// ABOUTME: Tests buildRenderColorFilters — the editor→output timeline mapping
// ABOUTME: applied to tune adjustments and filters at export.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/services/video_editor/render_color_filters.dart';
import 'package:pro_image_editor/pro_image_editor.dart' as pie;
import 'package:pro_video_editor/pro_video_editor.dart'
    show ClipTransition, ClipTransitionType, EditorVideo;

void main() {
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

  // Two 2s clips joined by a 400ms dissolve: an overlap removes its 400ms
  // blend, so the 4s editor timeline renders to a 3.6s output.
  final overlapClips = [
    clip(
      'a',
      const Duration(seconds: 2),
      transition: const ClipTransition(
        type: ClipTransitionType.dissolve,
        duration: Duration(milliseconds: 400),
      ),
    ),
    clip('b', const Duration(seconds: 2)),
  ];
  final noTransitionClips = [
    clip('a', const Duration(seconds: 2)),
    clip('b', const Duration(seconds: 2)),
  ];

  group('buildRenderColorFilters', () {
    pie.TuneAdjustmentMatrix tune({Duration? startTime, Duration? endTime}) =>
        pie.TuneAdjustmentMatrix(
          id: 'brightness',
          value: 0.5,
          matrix: const [1, 0, 0],
          startTime: startTime,
          endTime: endTime,
        );

    test('returns an empty list when there are no adjustments or filters', () {
      expect(
        buildRenderColorFilters(
          tuneAdjustments: const [],
          filterStates: const [],
          timelineMap: TransitionTimelineMap.fromClips(noTransitionClips),
        ),
        isEmpty,
      );
    });

    test('passes tune times through unchanged when there is no overlap '
        'transition', () {
      final filters = buildRenderColorFilters(
        tuneAdjustments: [
          tune(startTime: Duration.zero, endTime: const Duration(seconds: 4)),
        ],
        filterStates: const [],
        timelineMap: TransitionTimelineMap.fromClips(noTransitionClips),
      );

      expect(filters.single.matrix, const [1, 0, 0]);
      expect(filters.single.startTime, Duration.zero);
      expect(filters.single.endTime, const Duration(seconds: 4));
    });

    test('maps a full-length tune window onto the shorter output axis when an '
        'overlap transition compresses the timeline', () {
      final filters = buildRenderColorFilters(
        tuneAdjustments: [
          tune(startTime: Duration.zero, endTime: const Duration(seconds: 4)),
        ],
        filterStates: const [],
        timelineMap: TransitionTimelineMap.fromClips(overlapClips),
      );

      expect(filters.single.startTime, Duration.zero);
      expect(filters.single.endTime, const Duration(milliseconds: 3600));
    });

    test('emits one filter per matrix and maps each window onto the output '
        'axis', () {
      final filters = buildRenderColorFilters(
        tuneAdjustments: const [],
        filterStates: [
          pie.FilterState(
            name: 'sepia',
            matrices: const [
              [1, 0, 0],
              [0, 1, 0],
            ],
            startTime: Duration.zero,
            endTime: const Duration(seconds: 4),
          ),
        ],
        timelineMap: TransitionTimelineMap.fromClips(overlapClips),
      );

      expect(filters, hasLength(2));
      expect(filters.map((f) => f.matrix), [
        const [1, 0, 0],
        const [0, 1, 0],
      ]);
      for (final filter in filters) {
        expect(filter.startTime, Duration.zero);
        expect(filter.endTime, const Duration(milliseconds: 3600));
      }
    });

    test('leaves null tune times un-anchored', () {
      final filters = buildRenderColorFilters(
        tuneAdjustments: [tune()],
        filterStates: const [],
        timelineMap: TransitionTimelineMap.fromClips(overlapClips),
      );

      expect(filters.single.startTime, isNull);
      expect(filters.single.endTime, isNull);
    });
  });
}
