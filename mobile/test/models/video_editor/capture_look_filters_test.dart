import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/capture_look_filters.dart';
import 'package:openvine/models/video_editor/capture_look_tune_sets.dart';
import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/models/video_editor/filter_settings.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show FilterState;
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

const _clarendon = CaptureLook(filter: 'Clarendon');
const _ludwig = CaptureLook(filter: 'Ludwig', contrast: 0.2);

DivineVideoClip _clip(String id, int seconds, {CaptureLook? look}) =>
    DivineVideoClip(
      id: id,
      video: EditorVideo.file('/videos/$id.mp4'),
      duration: Duration(seconds: seconds),
      recordedAt: DateTime(2024),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      captureLook: look,
    );

(Duration?, Duration?) _window(FilterState filter) =>
    (filter.startTime, filter.endTime);

void main() {
  group('captureLookFilters', () {
    test('gives takes in a row with one filter one filter over them', () {
      final filters = captureLookFilters(
        clips: [
          _clip('a', 2, look: _clarendon),
          _clip('b', 3, look: _clarendon),
          _clip('c', 1, look: const CaptureLook(contrast: 0.3)),
          _clip('d', 2, look: _ludwig),
        ],
      );

      expect(
        [for (final filter in filters) filter.clipIds],
        [
          ['a', 'b'],
          ['d'],
        ],
      );
      final clarendon = filters.first.filter;
      expect(clarendon.name, 'Clarendon');
      expect(_window(clarendon), (Duration.zero, const Duration(seconds: 5)));
      final ludwig = filters.last.filter;
      expect(ludwig.name, 'Ludwig');
      expect(_window(ludwig), (
        const Duration(seconds: 6),
        const Duration(seconds: 8),
      ));
    });

    test('commits the filter as the filter editor does', () {
      final filter = captureLookFilters(
        clips: [_clip('a', 2, look: _clarendon)],
      ).single.filter;

      final preset = editorFilterNamed('Clarendon')!;
      expect(filter.matrices, EditedFilter(preset: preset).matrices);
      expect(
        EditedFilter.fromMeta(filter.meta),
        EditedFilter(preset: preset),
      );
    });

    test('leaves out takes whose look was placed before', () {
      final filters = captureLookFilters(
        clips: [
          _clip('a', 2, look: _clarendon),
          _clip('b', 2, look: _clarendon),
        ],
        placedClipIds: {'a'},
      );

      expect(filters.single.clipIds, ['b']);
      expect(filters.single.filter.startTime, const Duration(seconds: 2));
    });

    test('anchors the filter to its takes', () {
      final filter = captureLookFilters(
        clips: [_clip('a', 2, look: _clarendon)],
      ).single.filter;

      final anchor = CaptureLookAnchor.fromMeta(filter.meta)!;
      expect(anchor.clipIds, ['a']);
      expect(anchor.isAt(Duration.zero, const Duration(seconds: 2)), isTrue);
    });
  });

  group('captureLookFiltersFollowingClips', () {
    late FilterState placed;

    setUp(() {
      placed = captureLookFilters(
        clips: [
          _clip('a', 2, look: _clarendon),
          _clip('b', 2, look: _clarendon),
          _clip('c', 2),
        ],
      ).single.filter;
    });

    test('returns the same list while the takes stay put', () {
      final filters = [placed];

      final followed = captureLookFiltersFollowingClips(
        filters,
        clips: [_clip('a', 2), _clip('b', 2), _clip('c', 2)],
      );

      expect(identical(followed, filters), isTrue);
    });

    test('moves the filter with its takes and keeps its id', () {
      final followed = captureLookFiltersFollowingClips(
        [placed],
        clips: [_clip('c', 2), _clip('b', 2), _clip('a', 2)],
      );

      expect(followed.single.id, placed.id);
      expect(_window(followed.single), (
        const Duration(seconds: 2),
        const Duration(seconds: 6),
      ));
      expect(CaptureLookAnchor.fromMeta(followed.single.meta)!.clipIds, [
        'b',
        'a',
      ]);
    });

    test('goes away with the last of its takes', () {
      final followed = captureLookFiltersFollowingClips(
        [placed],
        clips: [_clip('c', 2)],
        removedClipIds: {'a', 'b'},
      );

      expect(followed, isEmpty);
    });

    test('splits into a filter per stretch with ids of their own', () {
      final followed = captureLookFiltersFollowingClips(
        [placed],
        clips: [_clip('a', 2), _clip('c', 2), _clip('b', 2)],
      );

      expect(followed.map(_window), [
        (Duration.zero, const Duration(seconds: 2)),
        (const Duration(seconds: 4), const Duration(seconds: 6)),
      ]);
      expect(followed.first.id, placed.id);
      expect(followed.last.id, isNot(placed.id));
      expect(followed.last.name, 'Clarendon');
      expect(followed.last.matrices, placed.matrices);
      expect(CaptureLookAnchor.fromMeta(followed.last.meta)!.clipIds, ['b']);
    });

    test('covers a copy of one of its takes', () {
      final followed = captureLookFiltersFollowingClips(
        [placed],
        clips: [
          _clip('a', 2),
          _clip('a_copy', 2),
          _clip('b', 2),
          _clip('c', 2),
        ],
        copiedClipIds: {'a_copy': 'a'},
      );

      expect(_window(followed.single), (
        Duration.zero,
        const Duration(seconds: 6),
      ));
    });

    test('stays where the creator moved it and stops following', () {
      final moved = placed.copyWith(
        startTime: const Duration(seconds: 1),
        endTime: const Duration(seconds: 3),
      );

      final followed = captureLookFiltersFollowingClips(
        [moved],
        clips: [_clip('c', 2), _clip('a', 2), _clip('b', 2)],
      );

      expect(_window(followed.single), _window(moved));
      expect(CaptureLookAnchor.fromMeta(followed.single.meta), isNull);
      expect(followed.single.name, 'Clarendon');
    });

    test('leaves other filters alone', () {
      final other = FilterState(
        name: 'Juno',
        endTime: const Duration(seconds: 1),
      );

      final followed = captureLookFiltersFollowingClips(
        [other, placed],
        clips: [_clip('c', 2), _clip('a', 2), _clip('b', 2)],
      );

      expect(followed.first, same(other));
    });
  });
}
