import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_sound_fit.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show
        ClipTransition,
        ClipTransitionType,
        EditorVideo,
        VideoSpeedRamp,
        VideoSpeedRampPoint;
import 'package:unified_logger/unified_logger.dart';

DivineVideoClip _clip(
  String id,
  Duration duration, {
  Duration trimStart = Duration.zero,
  Duration trimEnd = Duration.zero,
  double? playbackSpeed,
  VideoSpeedRamp? speedRamp,
  ClipTransition? transition,
  bool isPlaceholder = false,
  bool isFreezeFrame = false,
}) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
  duration: duration,
  recordedAt: DateTime(2026),
  targetAspectRatio: model.AspectRatio.vertical,
  originalAspectRatio: 9 / 16,
  trimStart: trimStart,
  trimEnd: trimEnd,
  playbackSpeed: playbackSpeed,
  speedRamp: speedRamp,
  transition: transition,
  isPlaceholder: isPlaceholder,
  isFreezeFrame: isFreezeFrame,
);

const _second = Duration(seconds: 1);
const _ms = Duration(milliseconds: 1);

Matcher _near(Duration expected, {Duration within = _ms}) =>
    predicate<Duration>(
      (actual) => (actual - expected).abs() <= within,
      'within $within of $expected',
    );

List<DivineVideoClip> _sixOneSecondClips() => [
  for (var i = 0; i < 6; i++) _clip('c$i', _second),
];

void main() {
  group('canFitClipsToSound', () {
    test('accepts two clips or more', () {
      expect(
        canFitClipsToSound([_clip('a', _second), _clip('b', _second)]),
        isTrue,
      );
    });

    test('rejects a single clip, whose trims a lock would freeze', () {
      expect(canFitClipsToSound([_clip('a', _second)]), isFalse);
    });

    test('rejects a stop-motion composition', () {
      final stills = DivineVideoClip(
        id: 'frames',
        duration: _second,
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
        stopMotionFrames: const [
          StopMotionClipFrame(path: '/tmp/frame.jpg', duration: _second),
        ],
      );

      expect(canFitClipsToSound([stills, _clip('b', _second)]), isFalse);
    });

    test('rejects clips that are all placeholders', () {
      expect(
        canFitClipsToSound([
          _clip('a', _second, isPlaceholder: true),
          _clip('b', _second, isPlaceholder: true),
        ]),
        isFalse,
      );
    });
  });

  group('fitClipsToDuration', () {
    test('trims six 1 s clips to a 4 s sound, keeping every cut', () {
      final fitted = fitClipsToDuration(_sixOneSecondClips(), _second * 4)!;

      expect(fitted, hasLength(6));
      for (final clip in fitted) {
        expect(
          clip.trimmedDuration,
          _near(const Duration(microseconds: 666667)),
        );
      }
      expect(soundFitOutputDuration(fitted), _near(_second * 4));
    });

    test('gives long shots more of the cut than short ones', () {
      final fitted = fitClipsToDuration([
        _clip('long', _second * 3),
        _clip('a', _second),
        _clip('b', _second),
        _clip('c', _second),
      ], _second * 4)!;

      expect(fitted.first.trimmedDuration, _near(_second * 2));
      for (final clip in fitted.skip(1)) {
        expect(
          clip.trimmedDuration,
          _near(const Duration(microseconds: 666667)),
        );
      }
    });

    test('trims each clip at its end and keeps its start', () {
      final fitted = fitClipsToDuration([
        _clip('a', _second * 2, trimStart: const Duration(milliseconds: 500)),
        _clip('b', _second * 2),
      ], _second * 2)!;

      expect(fitted.first.trimStart, const Duration(milliseconds: 500));
      expect(fitted.first.trimEnd, greaterThan(Duration.zero));
      expect(fitted.last.trimStart, Duration.zero);
      expect(soundFitOutputDuration(fitted), _near(_second * 2));
    });

    test('keeps every clip at 60 ms or more and has the others make up '
        'the rest', () {
      final fitted = fitClipsToDuration([
        _clip('tiny', const Duration(milliseconds: 80)),
        _clip('a', _second * 2),
        _clip('b', _second * 2),
      ], _second)!;

      expect(fitted.first.trimmedDuration, const Duration(milliseconds: 60));
      expect(soundFitOutputDuration(fitted), _near(_second));
      expect(
        fitted[1].trimmedDuration,
        _near(const Duration(milliseconds: 470)),
      );
    });

    test('trims a fast clip by its own speed', () {
      final fitted = fitClipsToDuration([
        _clip('fast', _second * 4, playbackSpeed: 2),
        _clip('normal', _second * 2),
      ], _second * 2)!;

      // Both played 2 s and both now play 1 s; the fast one gives up twice
      // the footage.
      expect(fitted.first.playbackDuration, _near(_second));
      expect(fitted.first.trimmedDuration, _near(_second * 2));
      expect(fitted.last.playbackDuration, _near(_second));
    });

    test('fits a clip along a speed ramp', () {
      const ramp = VideoSpeedRamp([
        VideoSpeedRampPoint(position: 0, speed: 2),
        VideoSpeedRampPoint(position: 0.5, speed: 2),
        VideoSpeedRampPoint(position: 0.6, speed: 0.5),
        VideoSpeedRampPoint(position: 1, speed: 0.5),
      ]);
      final fitted = fitClipsToDuration([
        _clip('ramped', _second * 3, speedRamp: ramp),
        _clip('b', _second * 2),
      ], _second * 2)!;

      expect(soundFitOutputDuration(fitted), _near(_second * 2));
      expect(fitted.first.speedRamp, ramp);
    });

    test('shortens a freeze frame like any other clip', () {
      final fitted = fitClipsToDuration([
        _clip('freeze', _second * 4, trimEnd: _second * 3, isFreezeFrame: true),
        _clip('b', _second),
      ], _second)!;

      expect(fitted.first.trimmedDuration, _near(_second ~/ 2));
      expect(fitted.last.trimmedDuration, _near(_second ~/ 2));
    });

    test('leaves a placeholder slot at its length', () {
      final fitted = fitClipsToDuration([
        _clip('slot', _second, isPlaceholder: true),
        _clip('b', _second * 2),
      ], _second * 2)!;

      expect(fitted.first.trimmedDuration, _second);
      expect(fitted.last.trimmedDuration, _near(_second));
    });

    test('lands on the exported length through an overlap transition', () {
      final dissolve = const ClipTransition(type: ClipTransitionType.dissolve)
          .copyWith(duration: const Duration(milliseconds: 300));
      final fitted = fitClipsToDuration([
        _clip('a', _second * 3, transition: dissolve),
        _clip('b', _second * 3),
      ], _second * 4)!;

      expect(soundFitOutputDuration(fitted), _near(_second * 4));
      // The blend shortens the export, so the clips play more than 4 s.
      final played = fitted.fold(
        Duration.zero,
        (sum, clip) => sum + clip.playbackDuration,
      );
      expect(played, _near(const Duration(milliseconds: 4300)));
    });

    test('returns the clips themselves when they already fit', () {
      final clips = [_clip('a', _second), _clip('b', _second)];

      expect(fitClipsToDuration(clips, _second * 2), same(clips));
    });

    test('returns null when the video is shorter than the sound', () {
      expect(
        fitClipsToDuration([
          _clip('a', _second),
          _clip('b', _second),
        ], _second * 3),
        isNull,
      );
    });

    test('returns null when the clips cannot get short enough', () {
      final clips = [for (var i = 0; i < 10; i++) _clip('c$i', _second)];

      expect(
        fitClipsToDuration(clips, const Duration(milliseconds: 500)),
        isNull,
      );
    });

    test('returns null for a single clip', () {
      expect(fitClipsToDuration([_clip('a', _second * 2)], _second), isNull);
    });
  });

  group('lockedTrim', () {
    late List<DivineVideoClip> fitted;

    setUp(() {
      fitted = fitClipsToDuration(_sixOneSecondClips(), _second * 4)!;
    });

    List<DivineVideoClip> applied(
      LockedTrim trim,
      String clipId, {
      bool isStart = false,
    }) => [
      for (final clip in trim.clips)
        if (clip.id != clipId)
          clip
        else if (isStart)
          clip.copyWith(trimStart: clip.duration - clip.trimEnd - trim.length)
        else
          clip.copyWith(trimEnd: clip.duration - clip.trimStart - trim.length),
    ];

    test('has the clips after an end handle make up the change, so the '
        'handle stays under the finger', () {
      final trim = lockedTrim(
        base: fitted,
        current: fitted,
        clipId: 'c2',
        isStart: false,
        length: _second,
        target: _second * 4,
      )!;

      expect(trim.length, _second);
      final clips = applied(trim, 'c2');
      expect(soundFitOutputDuration(clips), _near(_second * 4));
      expect(clips[0], same(fitted[0]));
      expect(clips[1], same(fitted[1]));
      for (final clip in clips.skip(3)) {
        expect(
          clip.trimmedDuration,
          _near(const Duration(microseconds: 555556)),
        );
      }
    });

    test('has the clips before a start handle make up the change', () {
      final trim = lockedTrim(
        base: fitted,
        current: fitted,
        clipId: 'c3',
        isStart: true,
        length: const Duration(milliseconds: 300),
        target: _second * 4,
      )!;

      final clips = applied(trim, 'c3', isStart: true);
      expect(soundFitOutputDuration(clips), _near(_second * 4));
      expect(clips[3].trimEnd, fitted[3].trimEnd);
      for (final clip in clips.take(3)) {
        expect(
          clip.trimmedDuration,
          _near(const Duration(microseconds: 788889)),
        );
        expect(clip.trimStart, Duration.zero);
      }
      expect(clips[4], same(fitted[4]));
      expect(clips[5], same(fitted[5]));
    });

    test('turns to the clips before an end handle once those after it give '
        'no more', () {
      final base = fitClipsToDuration([
        for (var i = 0; i < 6; i++) _clip('c$i', _second * 2),
      ], _second * 4)!;

      final trim = lockedTrim(
        base: base,
        current: base,
        clipId: 'c4',
        isStart: false,
        length: const Duration(milliseconds: 1500),
        target: _second * 4,
      )!;

      final clips = applied(trim, 'c4');
      expect(soundFitOutputDuration(clips), _near(_second * 4));
      expect(clips[5].trimmedDuration, const Duration(milliseconds: 60));
      for (final clip in clips.take(4)) {
        expect(clip.trimmedDuration, _near(const Duration(milliseconds: 610)));
      }
    });

    test('spreads a change past the last clip across every other clip', () {
      final trim = lockedTrim(
        base: fitted,
        current: fitted,
        clipId: 'c5',
        isStart: false,
        length: _second,
        target: _second * 4,
      )!;

      final clips = applied(trim, 'c5');
      expect(soundFitOutputDuration(clips), _near(_second * 4));
      for (final clip in clips.take(5)) {
        expect(clip.trimmedDuration, _near(const Duration(milliseconds: 600)));
      }
    });

    test('lets the others grow back into the footage trimmed off them', () {
      final trim = lockedTrim(
        base: fitted,
        current: fitted,
        clipId: 'c0',
        isStart: false,
        length: const Duration(milliseconds: 300),
        target: _second * 4,
      )!;

      final clips = applied(trim, 'c0');
      expect(soundFitOutputDuration(clips), _near(_second * 4));
      for (final clip in clips.skip(1)) {
        expect(clip.trimmedDuration, _near(const Duration(milliseconds: 740)));
        expect(clip.trimStart, Duration.zero);
      }
    });

    test('stops the handle at what the others can absorb', () {
      final clips = [
        _clip('a', _second * 2),
        _clip('b', const Duration(milliseconds: 500)),
      ];
      final base = fitClipsToDuration(clips, _second * 2)!;

      final trim = lockedTrim(
        base: base,
        current: base,
        clipId: 'a',
        isStart: false,
        length: _second * 2,
        target: _second * 2,
      )!;

      // b goes no lower than 60 ms, so a keeps 1.94 s.
      expect(trim.length, _near(const Duration(milliseconds: 1940)));
      final b = trim.clips.last;
      expect(b.trimmedDuration, const Duration(milliseconds: 60));
    });

    test('stops the handle when the others have no footage left to grow '
        'into', () {
      final base = [_clip('a', _second), _clip('b', _second)];

      final trim = lockedTrim(
        base: base,
        current: base,
        clipId: 'a',
        isStart: false,
        length: const Duration(milliseconds: 400),
        target: _second * 2,
      )!;

      expect(trim.length, _near(_second));
      expect(trim.clips.last.trimmedDuration, _second);
    });

    test('depends only on where the handle is, not on how it got there', () {
      final first = lockedTrim(
        base: fitted,
        current: fitted,
        clipId: 'c3',
        isStart: false,
        length: const Duration(milliseconds: 900),
        target: _second * 4,
      )!;
      final back = lockedTrim(
        base: fitted,
        current: applied(first, 'c3'),
        clipId: 'c3',
        isStart: false,
        length: fitted[3].trimmedDuration,
        target: _second * 4,
      )!;

      for (var i = 0; i < fitted.length; i++) {
        if (i == 3) continue;
        expect(
          back.clips[i].trimmedDuration,
          _near(
            fitted[i].trimmedDuration,
            within: const Duration(microseconds: 10),
          ),
        );
      }
    });

    test('leaves a placeholder slot at its length', () {
      final base = fitClipsToDuration([
        _clip('slot', _second, isPlaceholder: true),
        _clip('a', _second * 2),
        _clip('b', _second * 2),
      ], _second * 2)!;

      final trim = lockedTrim(
        base: base,
        current: base,
        clipId: 'a',
        isStart: false,
        length: const Duration(milliseconds: 700),
        target: _second * 2,
      )!;

      expect(trim.clips.first.trimmedDuration, _second);
      expect(soundFitOutputDuration(applied(trim, 'a')), _near(_second * 2));
    });

    test('returns null when the clips changed since the drag started', () {
      expect(
        lockedTrim(
          base: fitted,
          current: fitted.sublist(1),
          clipId: 'c2',
          isStart: false,
          length: _second,
          target: _second * 4,
        ),
        isNull,
      );
    });

    test('returns null for a clip that is not on the timeline', () {
      expect(
        lockedTrim(
          base: fitted,
          current: fitted,
          clipId: 'missing',
          isStart: false,
          length: _second,
          target: _second * 4,
        ),
        isNull,
      );
    });
  });

  group('soundFitOutputDuration', () {
    test('leaves clamped transitions out of the log', () async {
      final logCapture = LogCaptureService();
      await logCapture.clearAllLogs();
      addTearDown(logCapture.clearAllLogs);
      // A 300 ms dissolve between two 400 ms clips has to shrink.
      final dissolve = const ClipTransition(type: ClipTransitionType.dissolve)
          .copyWith(duration: const Duration(milliseconds: 300));
      final clips = [
        _clip('a', const Duration(milliseconds: 400), transition: dissolve),
        _clip('b', const Duration(milliseconds: 400)),
      ];
      int clampEntries() => logCapture
          .getRecentLogs()
          .where((entry) => entry.message.contains('Clamping transition'))
          .length;

      // Positive control: the same clips log a clamp through the map itself.
      TransitionTimelineMap.fromClips(clips);
      final logged = clampEntries();
      expect(logged, greaterThan(0));

      final fitted = fitClipsToDuration(
        clips,
        const Duration(milliseconds: 500),
      );
      soundFitOutputDuration(clips);

      expect(fitted, isNotNull);
      expect(clampEntries(), equals(logged));
    });
  });

  group('clipsFitSoundEnd', () {
    test('accepts a length within a millisecond of the sound', () {
      final clips = [_clip('a', _second), _clip('b', _second)];

      expect(
        clipsFitSoundEnd(clips, const Duration(microseconds: 2000900)),
        isTrue,
      );
      expect(
        clipsFitSoundEnd(clips, const Duration(milliseconds: 2002)),
        isFalse,
      );
    });
  });
}
