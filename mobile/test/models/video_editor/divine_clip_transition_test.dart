import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/divine_clip_transition.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group(DivineClipTransition, () {
    test('is found by the id a clip names', () {
      for (final transition in DivineClipTransition.values) {
        expect(
          DivineClipTransition.of(ClipTransition.custom(id: transition.id)),
          transition,
        );
      }
    });

    test('is none for a hard cut, a built-in transition and an unknown id', () {
      expect(DivineClipTransition.of(null), isNull);
      expect(
        DivineClipTransition.of(
          const ClipTransition(type: ClipTransitionType.cube),
        ),
        isNull,
      );
      expect(
        DivineClipTransition.of(
          const ClipTransition.custom(id: 'divine.future'),
        ),
        isNull,
      );
    });

    test('has a renderer registered under its id on every platform', () {
      // A render that names an id without one fails.
      final android = File(
        'android/app/src/main/kotlin/co/openvine/app/videoeffects/'
        'DivineClipTransitions.kt',
      ).readAsStringSync();
      final apple = File(
        'ios/Runner/DivineClipTransitions.swift',
      ).readAsStringSync();
      final ids = [for (final t in DivineClipTransition.values) t.id];

      expect(
        [
          for (final match in RegExp(
            r'[A-Z]+\("(divine\.\w+)", \w+_SHADER\)',
          ).allMatches(android))
            match[1],
        ],
        ids,
      );
      expect(
        [
          for (final match in RegExp(
            r'case \w+ = "(divine\.\w+)"',
          ).allMatches(apple))
            match[1],
        ],
        ids,
      );
      for (final launch in [
        'android/app/src/main/kotlin/co/openvine/app/MainActivity.kt',
        'ios/Runner/AppDelegate.swift',
        'macos/Runner/AppDelegate.swift',
      ]) {
        expect(
          File(launch).readAsStringSync(),
          matches(r'DivineClipTransitions?\.register\(\)'),
          reason: launch,
        );
      }
    });
  });
}
