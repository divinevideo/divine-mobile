import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/extensions/tune_adjustment_matrix_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/capture_look_tune_sets.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show TuneAdjustmentMatrix;
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

const _warm = CaptureLook(contrast: 0.1, saturation: 0.2);
const _sharp = CaptureLook(sharpness: 0.5);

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

void main() {
  group('captureLookTuneSets', () {
    var setCount = 0;
    String newSetId() => 'set${setCount++}';

    setUp(() => setCount = 0);

    test('gives takes in a row with one look one set over all of them', () {
      final sets = captureLookTuneSets(
        clips: [
          _clip('a', 2, look: _warm),
          _clip('b', 3, look: _warm),
          _clip('c', 1),
          _clip('d', 2, look: _sharp),
        ],
        newSetId: newSetId,
      );

      expect(
        [for (final set in sets) set.clipIds],
        [
          ['a', 'b'],
          ['d'],
        ],
      );
      final warm = sets.first.members;
      expect(
        {for (final m in warm) m.tuneKind: m.value},
        {
          CaptureLook.contrastKind: 0.1,
          CaptureLook.saturationKind: 0.2,
        },
      );
      expect(warm.map((m) => m.tuneSetId).toSet(), {'set0'});
      for (final member in warm) {
        expect(member.startTime, Duration.zero);
        expect(member.endTime, const Duration(seconds: 5));
      }
      final sharp = sets.last.members.single;
      expect(sharp.tuneKind, CaptureLook.sharpnessKind);
      expect(sharp.startTime, const Duration(seconds: 6));
      expect(sharp.endTime, const Duration(seconds: 8));
    });

    test('starts a new set where the look changes', () {
      final sets = captureLookTuneSets(
        clips: [
          _clip('a', 1, look: _warm),
          _clip('b', 1, look: _sharp),
        ],
        newSetId: newSetId,
      );

      expect(
        [for (final set in sets) set.clipIds],
        [
          ['a'],
          ['b'],
        ],
      );
    });

    test('leaves out takes whose look was placed before', () {
      final sets = captureLookTuneSets(
        clips: [
          _clip('a', 2, look: _warm),
          _clip('b', 2, look: _warm),
          _clip('c', 2, look: _warm),
        ],
        newSetId: newSetId,
        placedClipIds: {'a', 'b'},
      );

      expect(sets.single.clipIds, ['c']);
      expect(sets.single.members.first.startTime, const Duration(seconds: 4));
    });

    test('makes no set for a look with only a filter', () {
      final sets = captureLookTuneSets(
        clips: [_clip('a', 2, look: const CaptureLook(filter: 'Clarendon'))],
        newSetId: newSetId,
      );

      expect(sets, isEmpty);
    });

    test('gives takes that differ only in their filter one set', () {
      final sets = captureLookTuneSets(
        clips: [
          _clip('a', 2, look: const CaptureLook(contrast: 0.1)),
          _clip(
            'b',
            2,
            look: const CaptureLook(filter: 'Clarendon', contrast: 0.1),
          ),
        ],
        newSetId: newSetId,
      );

      expect(sets.single.clipIds, ['a', 'b']);
    });

    test('anchors each member to its takes', () {
      final member = captureLookTuneSets(
        clips: [_clip('a', 2, look: _sharp)],
        newSetId: newSetId,
      ).single.members.single;

      final anchor = CaptureLookAnchor.of(member)!;
      expect(anchor.clipIds, ['a']);
      expect(anchor.isAt(Duration.zero, const Duration(seconds: 2)), isTrue);
    });
  });

  group('captureLookTuneSetsFollowingClips', () {
    late List<TuneAdjustmentMatrix> placed;

    setUp(() {
      placed = captureLookTuneSets(
        clips: [
          _clip('a', 2, look: _warm),
          _clip('b', 2, look: _warm),
          _clip('c', 2),
        ],
        newSetId: () => 'look',
      ).single.members;
    });

    List<(Duration?, Duration?)> windows(List<TuneAdjustmentMatrix> tunes) => [
      for (final tune in tunes) (tune.startTime, tune.endTime),
    ];

    test('returns the same list while the takes stay put', () {
      final followed = captureLookTuneSetsFollowingClips(
        placed,
        clips: [_clip('a', 2), _clip('b', 2), _clip('c', 2)],
      );

      expect(identical(followed, placed), isTrue);
    });

    test('moves the set with its takes', () {
      final followed = captureLookTuneSetsFollowingClips(
        placed,
        clips: [_clip('c', 2), _clip('b', 2), _clip('a', 2)],
      );

      expect(windows(followed), [
        for (final _ in placed)
          (const Duration(seconds: 2), const Duration(seconds: 6)),
      ]);
      expect(CaptureLookAnchor.of(followed.first)!.clipIds, ['b', 'a']);
    });

    test('shrinks with a trimmed take', () {
      final followed = captureLookTuneSetsFollowingClips(
        placed,
        clips: [_clip('a', 1), _clip('b', 2), _clip('c', 2)],
      );

      expect(
        windows(followed).first,
        (Duration.zero, const Duration(seconds: 3)),
      );
    });

    test('keeps covering the takes left after one is removed', () {
      final followed = captureLookTuneSetsFollowingClips(
        placed,
        clips: [_clip('b', 2), _clip('c', 2)],
        removedClipIds: {'a'},
      );

      expect(
        windows(followed).first,
        (Duration.zero, const Duration(seconds: 2)),
      );
      expect(CaptureLookAnchor.of(followed.first)!.clipIds, ['b']);
    });

    test('goes away with the last of its takes', () {
      final followed = captureLookTuneSetsFollowingClips(
        placed,
        clips: [_clip('c', 2)],
        removedClipIds: {'a', 'b'},
      );

      expect(followed, isEmpty);
    });

    test('splits into a set per stretch once its takes are pulled apart', () {
      final followed = captureLookTuneSetsFollowingClips(
        placed,
        clips: [_clip('a', 2), _clip('c', 2), _clip('b', 2)],
        newSetId: () => 'tail',
      );

      // The clip moved in between gets no look, and both takes keep it.
      final bySet = TuneSet.groupBySet(followed);
      expect(bySet.keys, ['look', 'tail']);
      expect(
        windows(bySet['look']!),
        everyElement((Duration.zero, const Duration(seconds: 2))),
      );
      expect(
        windows(bySet['tail']!),
        everyElement((const Duration(seconds: 4), const Duration(seconds: 6))),
      );
      expect(CaptureLookAnchor.of(bySet['tail']!.first)!.clipIds, ['b']);
      expect(bySet['tail']!.map((tune) => tune.value), [
        for (final tune in placed) tune.value,
      ]);
    });

    test('names the members of a split-off set after it', () {
      final followed = captureLookTuneSetsFollowingClips(
        placed,
        clips: [_clip('a', 2), _clip('c', 2), _clip('b', 2)],
        newSetId: () => 'tail',
      );

      // Two members under one id would collide in the editor.
      final ids = followed.map((tune) => tune.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('stays put once one of its takes is split', () {
      // A split gives the pieces new ids.
      final followed = captureLookTuneSetsFollowingClips(
        placed,
        clips: [_clip('a1', 1), _clip('a2', 1), _clip('b', 2), _clip('c', 2)],
      );

      expect(windows(followed), windows(placed));
      expect(followed.map(CaptureLookAnchor.of), everyElement(isNull));
    });

    test('covers a copy of one of its takes', () {
      final followed = captureLookTuneSetsFollowingClips(
        placed,
        clips: [
          _clip('a', 2),
          _clip('a_copy', 2),
          _clip('b', 2),
          _clip('c', 2),
        ],
        copiedClipIds: {'a_copy': 'a'},
      );

      expect(
        windows(followed),
        everyElement((Duration.zero, const Duration(seconds: 6))),
      );
      expect(CaptureLookAnchor.of(followed.first)!.clipIds, [
        'a',
        'a_copy',
        'b',
      ]);
    });

    test('stays where the creator moved it', () {
      final moved = [
        for (final tune in placed)
          tune.copyWith(
            startTime: const Duration(seconds: 1),
            endTime: const Duration(seconds: 3),
          ),
      ];

      final followed = captureLookTuneSetsFollowingClips(
        moved,
        clips: [_clip('c', 2), _clip('a', 2), _clip('b', 2)],
      );

      expect(windows(followed), windows(moved));
      expect(followed.map(CaptureLookAnchor.of), everyElement(isNull));
    });

    test('leaves other adjustments alone', () {
      final other = TuneAdjustmentMatrix(
        id: 'brightness',
        value: 0.2,
        matrix: const [],
        startTime: Duration.zero,
        endTime: const Duration(seconds: 1),
      );

      final followed = captureLookTuneSetsFollowingClips(
        [other, ...placed],
        clips: [_clip('c', 2), _clip('a', 2), _clip('b', 2)],
      );

      expect(followed.first, same(other));
    });

    test('follows a set read back from the history', () {
      final restored = [
        for (final tune in placed) TuneAdjustmentMatrix.fromMap(tune.toMap()),
      ];

      final followed = captureLookTuneSetsFollowingClips(
        restored,
        clips: [_clip('c', 2), _clip('a', 2), _clip('b', 2)],
      );

      expect(
        windows(followed).first,
        (const Duration(seconds: 2), const Duration(seconds: 6)),
      );
    });
  });
}
