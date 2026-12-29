import 'dart:io';

import 'package:flash_detector/flash_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ClipTransition, ClipTransitionType, EditorVideo, VideoEffect;

void main() {
  AudioEvent sound({bool allowsDerivatives = true}) => AudioEvent(
    id: 'external_provider_sound',
    pubkey: AudioEvent.externalProviderMarker,
    createdAt: 1700000000,
    externalSource: AudioExternalSource(
      provider: 'sound-library',
      providerSoundId: '42',
      providerName: 'Sound library',
      sourceUrl: 'https://example.com/sounds/42',
      previewUrl: 'https://example.com/sounds/42.mp3',
      license: AudioLicenseMetadata(
        type: allowsDerivatives ? 'cc-by' : 'cc-by-nd',
        name: allowsDerivatives ? 'CC BY 4.0' : 'CC BY-ND 4.0',
        url:
            'https://creativecommons.org/licenses/'
            '${allowsDerivatives ? 'by' : 'by-nd'}/4.0/',
        allowsCommercialUse: true,
        allowsDerivatives: allowsDerivatives,
        requiresAttribution: true,
      ),
    ),
  );

  CompleteParameters parameters(List<AudioEvent> tracks) =>
      CompleteParameters.fromMap(<String, dynamic>{}).copyWith(
        meta: {
          VideoEditorConstants.audioStateHistoryKey: tracks
              .map((track) => track.toJson())
              .toList(),
        },
      );

  group('VideoEditorProviderState.allowVideoReuse', () {
    test('defaults to on for a new post', () {
      expect(VideoEditorProviderState().allowVideoReuse, isTrue);
    });
  });

  group('VideoEditorProviderState.offersVideoReuse', () {
    test('does not offer reuse once the creator opts out', () {
      final state = VideoEditorProviderState(
        allowVideoReuse: false,
        selectedSound: sound(),
      );

      expect(state.offersVideoReuse, isFalse);
    });

    test('offers reuse when all selected and timeline sounds allow it', () {
      final state = VideoEditorProviderState(
        selectedSound: sound(),
        editorEditingParameters: parameters([sound(), sound()]),
      );

      expect(state.soundForbidsDerivatives, isFalse);
      expect(state.offersVideoReuse, isTrue);
    });

    test('locks reuse when the selected sound forbids derivatives', () {
      final state = VideoEditorProviderState(
        selectedSound: sound(allowsDerivatives: false),
        editorEditingParameters: parameters([sound()]),
      );

      expect(state.soundForbidsDerivatives, isTrue);
      expect(state.offersVideoReuse, isFalse);
    });

    test('locks reuse when a later timeline sound forbids derivatives', () {
      final state = VideoEditorProviderState(
        editorEditingParameters: parameters([
          sound(),
          sound(allowsDerivatives: false),
        ]),
      );

      expect(state.soundForbidsDerivatives, isTrue);
      expect(state.offersVideoReuse, isFalse);
    });

    test('a selected sound cannot hide a restricted timeline sound', () {
      final state = VideoEditorProviderState(
        selectedSound: sound(),
        editorEditingParameters: parameters([
          sound(allowsDerivatives: false),
        ]),
      );

      expect(state.soundForbidsDerivatives, isTrue);
      expect(state.offersVideoReuse, isFalse);
    });

    test('removing the restricted track restores the creator choice', () {
      final state = VideoEditorProviderState(
        editorEditingParameters: parameters([
          sound(allowsDerivatives: false),
        ]),
      );
      expect(state.offersVideoReuse, isFalse);

      final updated = state.copyWith(
        editorEditingParameters: parameters([]),
      );

      expect(updated.offersVideoReuse, isTrue);
    });

    test('deleting a restricted camera song restores the creator choice', () {
      final state = VideoEditorProviderState(
        selectedSound: sound(allowsDerivatives: false),
        editorEditingParameters: parameters([
          sound(allowsDerivatives: false),
        ]),
      );
      expect(state.offersVideoReuse, isFalse);

      final updated = state.copyWith(editorEditingParameters: parameters([]));

      expect(updated.offersVideoReuse, isTrue);
      expect(updated.audioForAttribution, isNull);
    });
  });

  group('VideoEditorProviderState.offersAudioReuse', () {
    test('offers the audio when the creator shares it and every sound allows '
        'it', () {
      final state = VideoEditorProviderState(
        allowAudioReuse: true,
        selectedSound: sound(),
        editorEditingParameters: parameters([sound()]),
      );

      expect(state.offersAudioReuse, isTrue);
    });

    test('does not offer the audio unless the creator shares it', () {
      final state = VideoEditorProviderState(selectedSound: sound());

      expect(state.offersAudioReuse, isFalse);
    });

    test('does not offer the audio when the selected sound forbids '
        'derivatives', () {
      final state = VideoEditorProviderState(
        allowAudioReuse: true,
        selectedSound: sound(allowsDerivatives: false),
      );

      expect(state.offersAudioReuse, isFalse);
    });

    test('does not offer the audio when a later timeline sound forbids '
        'derivatives', () {
      final state = VideoEditorProviderState(
        allowAudioReuse: true,
        editorEditingParameters: parameters([
          sound(),
          sound(allowsDerivatives: false),
        ]),
      );

      expect(state.offersAudioReuse, isFalse);
    });

    test('removing the restricted track restores the creator choice', () {
      final state = VideoEditorProviderState(
        allowAudioReuse: true,
        editorEditingParameters: parameters([
          sound(allowsDerivatives: false),
        ]),
      );
      expect(state.offersAudioReuse, isFalse);

      final updated = state.copyWith(
        editorEditingParameters: parameters([]),
      );

      expect(updated.offersAudioReuse, isTrue);
    });
  });

  group('VideoEditorProviderState.requiresPublicAudioAttribution', () {
    AudioEvent importedSound() => AudioEvent(
      id: '${AudioEvent.localImportMarker}_take',
      pubkey: 'local',
      createdAt: 1700000000,
      url: '/tmp/take.m4a',
    );

    test(
      'asks for a public credit when shared audio starts with an import',
      () {
        final state = VideoEditorProviderState(
          allowAudioReuse: true,
          editorEditingParameters: parameters([importedSound()]),
        );

        expect(state.requiresPublicAudioAttribution, isTrue);
      },
    );

    test('asks for none when a later sound keeps the audio from being '
        'shared', () {
      final state = VideoEditorProviderState(
        allowAudioReuse: true,
        editorEditingParameters: parameters([
          importedSound(),
          sound(allowsDerivatives: false),
        ]),
      );

      expect(state.requiresPublicAudioAttribution, isFalse);
    });
  });

  group('VideoEditorProviderState.requiredContentWarnings', () {
    DivineVideoClip render(ClipFlashCheck? check) => DivineVideoClip(
      id: 'render',
      video: EditorVideo.file(File('/tmp/render.mp4')),
      duration: const Duration(seconds: 6),
      recordedAt: DateTime(2026),
      targetAspectRatio: AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      flashCheck: check,
    );

    test('requires flashing lights once the flash check flagged the '
        'render', () {
      final state = VideoEditorProviderState(
        contentWarnings: {ContentLabel.nudity},
        finalRenderedClip: render(const ClipFlashCheck(kind: FlashKind.red)),
      );

      expect(state.measuredContentWarnings, {ContentLabel.flashingLights});
      expect(state.effectContentWarnings, isEmpty);
      expect(state.requiredContentWarnings, {ContentLabel.flashingLights});
      expect(state.effectiveContentWarningsWith(const []), {
        ContentLabel.nudity,
        ContentLabel.flashingLights,
      });
    });

    test('requires nothing for a render within the limits', () {
      final state = VideoEditorProviderState(
        finalRenderedClip: render(const ClipFlashCheck()),
      );

      expect(state.requiredContentWarnings, isEmpty);
    });

    test('requires nothing before the render is measured', () {
      final state = VideoEditorProviderState(finalRenderedClip: render(null));

      expect(state.measuredContentWarnings, isEmpty);
    });

    group('with a flashing effect', () {
      final strobe = CompleteParameters.fromMap(<String, dynamic>{}).copyWith(
        meta: {
          VideoEditorConstants.effectsStateHistoryKey: [
            const VideoEffect.strobe().toMap(),
          ],
        },
      );

      test('requires flashing lights until the render is measured', () {
        final state = VideoEditorProviderState(
          editorEditingParameters: strobe,
          finalRenderedClip: render(null),
        );

        expect(state.effectContentWarnings, {ContentLabel.flashingLights});
        expect(state.requiredContentWarnings, {ContentLabel.flashingLights});
      });

      test('requires nothing once the render measures within the limits', () {
        final state = VideoEditorProviderState(
          editorEditingParameters: strobe,
          finalRenderedClip: render(const ClipFlashCheck()),
        );

        expect(state.effectContentWarnings, isEmpty);
        expect(state.requiredContentWarnings, isEmpty);
      });

      test('requires flashing lights next to a check by an older version', () {
        final state = VideoEditorProviderState(
          editorEditingParameters: strobe,
          finalRenderedClip: render(const ClipFlashCheck(version: 0)),
        );

        expect(state.requiredContentWarnings, {ContentLabel.flashingLights});
      });

      test('requires flashing lights when the classifier passed over a '
          'crossing', () {
        final state = VideoEditorProviderState(
          editorEditingParameters: strobe,
          finalRenderedClip: render(const ClipFlashCheck(passedOver: true)),
        );

        expect(state.requiredContentWarnings, {ContentLabel.flashingLights});
      });
    });

    group('with a flashing effect baked into a clip', () {
      DivineVideoClip baked(ClipFlashCheck? check) =>
          render(check).copyWith(hasBakedFlashingEffects: true);

      test('requires flashing lights until the render is measured', () {
        final state = VideoEditorProviderState(finalRenderedClip: baked(null));

        expect(state.effectContentWarnings, {ContentLabel.flashingLights});
        expect(state.requiredContentWarnings, {ContentLabel.flashingLights});
      });

      test('requires nothing once the render measures within the limits', () {
        final state = VideoEditorProviderState(
          finalRenderedClip: baked(const ClipFlashCheck()),
        );

        expect(state.effectContentWarnings, isEmpty);
        expect(state.requiredContentWarnings, isEmpty);
      });
    });

    group('with a flash transition', () {
      final clips = [
        for (final id in ['a', 'b'])
          DivineVideoClip(
            id: id,
            video: EditorVideo.file(File('/tmp/$id.mp4')),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            transition: id == 'a'
                ? const ClipTransition(type: ClipTransitionType.flash)
                : null,
          ),
      ];

      test('requires flashing lights until the render is measured', () {
        final state = VideoEditorProviderState(
          contentWarnings: {ContentLabel.nudity},
          finalRenderedClip: render(null),
        );

        expect(state.editContentWarnings(clips), {
          ContentLabel.flashingLights,
        });
        expect(state.effectiveContentWarningsWith(clips), {
          ContentLabel.nudity,
          ContentLabel.flashingLights,
        });
      });

      test('requires nothing once the render measures within the limits', () {
        final state = VideoEditorProviderState(
          finalRenderedClip: render(const ClipFlashCheck()),
        );

        expect(state.editContentWarnings(clips), isEmpty);
        expect(state.effectiveContentWarningsWith(clips), isEmpty);
      });

      test('requires flashing lights for a flash a 60s recording shows past '
          '6.3 s', () {
        // The flash's blend starts at 6.8 s, inside the minute.
        final lateFlash = [
          clips.first.copyWith(duration: const Duration(seconds: 7)),
          clips.last,
        ];
        final state = VideoEditorProviderState(
          finalRenderedClip: render(null),
        );

        expect(state.editContentWarnings(lateFlash), isEmpty);
        expect(
          state.editContentWarnings(
            lateFlash,
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ),
          {ContentLabel.flashingLights},
        );
        expect(
          state.effectiveContentWarningsWith(
            lateFlash,
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ),
          {ContentLabel.flashingLights},
        );
      });
    });
  });
}
