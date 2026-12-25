import 'dart:io';

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/draft_content_warning_extensions.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group('DraftContentWarnings', () {
    DivineVideoDraft draft({
      List<VideoEffect> effects = const [],
      List<EditorVideoEffect> entries = const [],
      String? contentWarning,
    }) => DivineVideoDraft.create(
      clips: const [],
      title: '',
      description: '',
      hashtags: const {},
      selectedApproach: 'native',
      contentWarning: contentWarning,
      editorEditingParameters: {
        'meta': {
          VideoEditorConstants.effectsStateHistoryKey: [
            for (final effect in effects) effect.toMap(),
            for (final entry in entries) entry.toMap(),
          ],
        },
      },
    );

    test('adds flashing lights to the picks of a draft with a flashing '
        'effect', () {
      final flashing = draft(
        effects: const [VideoEffect.strobe()],
        contentWarning: 'nudity',
      );

      expect(flashing.requiredContentWarnings, {ContentLabel.flashingLights});
      expect(flashing.effectiveContentWarnings, {
        ContentLabel.nudity,
        ContentLabel.flashingLights,
      });
    });

    test('adds flashing lights to a draft with lightning', () {
      final stormy = draft(
        entries: [
          EditorVideoEffect.of(
            id: 'lightning',
            type: EditorEffectType.lightning,
            intensity: 0.7,
          ),
        ],
      );

      expect(stormy.requiredContentWarnings, {ContentLabel.flashingLights});
    });

    test('publishes only the picks without a flashing effect', () {
      final calm = draft(
        effects: const [VideoEffect.vignette()],
        contentWarning: 'nudity',
      );

      expect(calm.requiredContentWarnings, isEmpty);
      expect(calm.effectiveContentWarnings, {ContentLabel.nudity});
    });

    group('with a measured final render', () {
      DivineVideoDraft measured(
        ClipFlashCheck check, {
        Map<String, dynamic> editorEditingParameters = const {},
      }) => DivineVideoDraft.create(
        clips: const [],
        title: '',
        description: '',
        hashtags: const {},
        selectedApproach: 'native',
        contentWarning: 'nudity',
        editorEditingParameters: editorEditingParameters,
        finalRenderedClip: DivineVideoClip(
          id: 'render',
          video: EditorVideo.file(File('/tmp/render.mp4')),
          duration: const Duration(seconds: 6),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          flashCheck: check,
        ),
      );

      test('adds flashing lights when the flash check flagged it', () {
        final flashing = measured(const ClipFlashCheck(kind: FlashKind.red));

        expect(flashing.requiredContentWarnings, {ContentLabel.flashingLights});
        expect(flashing.effectiveContentWarnings, {
          ContentLabel.nudity,
          ContentLabel.flashingLights,
        });
      });

      final strobe = {
        'meta': {
          VideoEditorConstants.effectsStateHistoryKey: [
            const VideoEffect.strobe().toMap(),
          ],
        },
      };

      test('adds flashing lights when the check flagged a render with a '
          'flashing effect', () {
        final flashing = measured(
          const ClipFlashCheck(kind: FlashKind.general),
          editorEditingParameters: strobe,
        );

        expect(flashing.requiredContentWarnings, {ContentLabel.flashingLights});
      });

      test('drops the warning of a flashing effect once the render '
          'measures within the limits', () {
        final weak = measured(
          const ClipFlashCheck(),
          editorEditingParameters: strobe,
        );

        expect(weak.requiredContentWarnings, isEmpty);
        expect(weak.effectiveContentWarnings, {ContentLabel.nudity});
      });

      test('keeps the warning of a flashing effect next to a check by an '
          'older version', () {
        final stale = measured(
          const ClipFlashCheck(version: 0),
          editorEditingParameters: strobe,
        );

        expect(stale.requiredContentWarnings, {ContentLabel.flashingLights});
      });

      test('keeps the warning of a flashing effect when the classifier '
          'passed over a crossing', () {
        final burst = measured(
          const ClipFlashCheck(passedOver: true),
          editorEditingParameters: strobe,
        );

        expect(burst.requiredContentWarnings, {ContentLabel.flashingLights});
      });

      test('adds nothing for a render without flashing effects whose '
          'classifier passed over a crossing', () {
        final stopMotion = measured(const ClipFlashCheck(passedOver: true));

        expect(stopMotion.requiredContentWarnings, isEmpty);
      });

      test('adds nothing for a render within the limits', () {
        final calm = measured(const ClipFlashCheck());

        expect(calm.requiredContentWarnings, isEmpty);
        expect(calm.effectiveContentWarnings, {ContentLabel.nudity});
      });
    });

    group('with flashing effects baked into a clip', () {
      DivineVideoClip clip({bool baked = false, ClipFlashCheck? check}) =>
          DivineVideoClip(
            id: 'clip',
            video: EditorVideo.file(File('/tmp/clip.mp4')),
            duration: const Duration(seconds: 6),
            recordedAt: DateTime(2026),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            hasBakedFlashingEffects: baked,
            flashCheck: check,
          );

      DivineVideoDraft reusing({
        List<DivineVideoClip> clips = const [],
        DivineVideoClip? render,
      }) => DivineVideoDraft.create(
        clips: clips,
        title: '',
        description: '',
        hashtags: const {},
        selectedApproach: 'native',
        finalRenderedClip: render,
      );

      test('adds flashing lights before the draft is rendered', () {
        final draft = reusing(clips: [clip(baked: true)]);

        expect(draft.requiredContentWarnings, {ContentLabel.flashingLights});
      });

      test('adds flashing lights while the render carrying them has no '
          'flash check', () {
        final draft = reusing(render: clip(baked: true));

        expect(draft.requiredContentWarnings, {ContentLabel.flashingLights});
      });

      test('drops the warning once the render measures within the limits', () {
        final draft = reusing(
          clips: [clip(baked: true)],
          render: clip(baked: true, check: const ClipFlashCheck()),
        );

        expect(draft.requiredContentWarnings, isEmpty);
      });

      test('adds nothing for clips without them', () {
        final draft = reusing(clips: [clip()], render: clip());

        expect(draft.requiredContentWarnings, isEmpty);
      });
    });

    test('adds flashing lights to a draft saved by backing out of the '
        'editor', () {
      // Backing out stores the history alone: the parameters are written on
      // Next.
      final backedOut = DivineVideoDraft.create(
        clips: const [],
        title: '',
        description: '',
        hashtags: const {},
        selectedApproach: 'native',
        editorStateHistory: {
          'position': 0,
          'history': [
            {
              'meta': {
                VideoEditorConstants.effectsStateHistoryKey: [
                  const VideoEffect.strobe().toMap(),
                ],
              },
            },
          ],
        },
      );

      expect(backedOut.requiredContentWarnings, {ContentLabel.flashingLights});
    });

    group('with flash transitions', () {
      const flash = ClipTransition(
        type: ClipTransitionType.flash,
        duration: Duration(milliseconds: 200),
      );

      DivineVideoClip clip(String id, {ClipTransition? transition}) =>
          DivineVideoClip(
            id: id,
            video: EditorVideo.file(File('/tmp/$id.mp4')),
            duration: const Duration(milliseconds: 900),
            recordedAt: DateTime(2026),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            transition: transition,
          );

      DivineVideoDraft withTransitions(
        ClipTransition transition, {
        ClipFlashCheck? check,
      }) => DivineVideoDraft.create(
        clips: [
          for (final id in ['a', 'b', 'c']) clip(id, transition: transition),
        ],
        title: '',
        description: '',
        hashtags: const {},
        selectedApproach: 'native',
        // A failed flash check leaves the render without one.
        finalRenderedClip: clip('render').copyWith(flashCheck: check),
      );

      test('adds flashing lights while no flash check decides', () {
        expect(withTransitions(flash).requiredContentWarnings, {
          ContentLabel.flashingLights,
        });
      });

      test('adds nothing for dissolves', () {
        final dissolves = withTransitions(
          flash.copyWith(type: ClipTransitionType.dissolve),
        );

        expect(dissolves.requiredContentWarnings, isEmpty);
      });

      test('drops the warning once the render measures within the '
          'limits', () {
        final measured = withTransitions(
          flash,
          check: const ClipFlashCheck(),
        );

        expect(measured.requiredContentWarnings, isEmpty);
      });

      test('adds flashing lights for a flash a 60s recording shows past '
          '6.3 s', () {
        // The flash's blend starts at 6.8 s, inside the minute.
        DivineVideoDraft lateFlash({Duration? maxOutputDuration}) =>
            DivineVideoDraft.create(
              clips: [
                clip(
                  'a',
                  transition: flash,
                ).copyWith(duration: const Duration(seconds: 7)),
                clip('b').copyWith(duration: const Duration(seconds: 2)),
              ],
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: 'native',
              finalRenderedClip: clip('render'),
              maxOutputDuration: maxOutputDuration,
            );

        expect(lateFlash().requiredContentWarnings, isEmpty);
        expect(
          lateFlash(
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ).requiredContentWarnings,
          {ContentLabel.flashingLights},
        );
      });

      group('beside a frames-only stop-motion clip', () {
        // On this timeline the flash at the end of the 6.5 s clip starts at
        // or past the 6.3 s loop point, so only the stop-motion rule warns
        // for it. The fixture does not reproduce a render that moves it.
        DivineVideoDraft lateFlashBefore(DivineVideoClip last) =>
            DivineVideoDraft.create(
              clips: [
                clip('a', transition: flash).copyWith(
                  duration: const Duration(milliseconds: 6500),
                ),
                last,
              ],
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: 'native',
            );

        test('adds flashing lights wherever the flash sits', () {
          final stills = DivineVideoClip(
            id: 'stills',
            stopMotionFrames: const [
              StopMotionClipFrame(
                path: '/tmp/still.jpg',
                duration: Duration(milliseconds: 100),
              ),
            ],
            duration: const Duration(milliseconds: 100),
            recordedAt: DateTime(2026),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
          );

          expect(lateFlashBefore(stills).requiredContentWarnings, {
            ContentLabel.flashingLights,
          });
        });

        test('adds nothing for the same flash before a video clip', () {
          final video = clip('b').copyWith(
            duration: const Duration(milliseconds: 100),
          );

          expect(lateFlashBefore(video).requiredContentWarnings, isEmpty);
        });
      });
    });

    test('requires nothing for a draft without editor parameters', () {
      final plain = DivineVideoDraft.create(
        clips: const [],
        title: '',
        description: '',
        hashtags: const {},
        selectedApproach: 'native',
      );

      expect(plain.requiredContentWarnings, isEmpty);
    });
  });
}
