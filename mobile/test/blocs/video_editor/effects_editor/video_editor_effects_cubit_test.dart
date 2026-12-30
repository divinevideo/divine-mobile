import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/drops_effect_settings.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_center_path.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_sound_band.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/hit_timing_settings.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/services/video_editor/video_editor_beat_resolver.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../../helpers/audio_samples.dart';

void main() {
  group(VideoEditorEffectsCubit, () {
    const vhs = EditorVideoEffect(
      id: 'vhs',
      effect: VideoEffect.vhs(
        intensity: 0.4,
        startTime: Duration(seconds: 1),
        endTime: Duration(seconds: 3),
      ),
    );
    const vignette = EditorVideoEffect(
      id: 'vignette',
      effect: VideoEffect.vignette(),
    );
    const echo = EditorVideoEffect.custom(
      id: 'echo',
      custom: CustomVideoEffect(
        id: echoVideoEffectId,
        params: {EditorVideoEffect.intensityParam: 0.5},
        startTime: Duration(seconds: 2),
        endTime: Duration(seconds: 4),
      ),
    );

    VideoEditorEffectsCubit buildCubit() =>
        VideoEditorEffectsCubit(createId: () => 'new');

    group('syncApplied', () {
      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'mirrors the effects committed to the history',
        build: buildCubit,
        act: (cubit) => cubit.syncApplied(const [vhs]),
        expect: () => [
          const VideoEditorEffectsState(applied: [vhs]),
        ],
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'emits nothing when the effects did not change',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(applied: [vhs]),
        act: (cubit) => cubit.syncApplied(const [vhs]),
        expect: () => <VideoEditorEffectsState>[],
      );
    });

    group('startEditing', () {
      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'opens on the given effect and its intensity',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(applied: [vignette, vhs]),
        act: (cubit) => cubit.startEditing(effectId: 'vhs'),
        verify: (cubit) {
          expect(cubit.state.isEditing, isTrue);
          expect(cubit.state.editingId, 'vhs');
          expect(cubit.state.selectedType?.builtIn, VideoEffectType.vhs);
          expect(cubit.state.intensity, 0.4);
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'opens a new effect on "none" at the default intensity',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(
          applied: [vhs],
          selectedType: EditorEffectType.builtIn(VideoEffectType.glitch),
          intensity: 0.1,
        ),
        act: (cubit) => cubit.startEditing(),
        verify: (cubit) {
          expect(cubit.state.editingId, isNull);
          expect(cubit.state.selectedType, isNull);
          expect(
            cubit.state.intensity,
            VideoEditorEffectsCubit.defaultIntensity,
          );
          expect(
            [for (final e in cubit.state.previewEffects) e.effect],
            [vhs.effect],
          );
        },
      );
    });

    group('while editing', () {
      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'previews the selection in place of the edited effect, over the '
        'whole video',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(applied: [vhs, vignette]),
        act: (cubit) => cubit
          ..startEditing(effectId: 'vhs')
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.pixelate))
          ..setIntensity(1.7),
        verify: (cubit) {
          expect(cubit.state.intensity, 1);
          expect(
            [for (final e in cubit.state.previewEffects) e.effect],
            [
              const VideoEffect.pixelate(),
              vignette.effect,
            ],
          );
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'previews a new effect on top of the committed ones',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(applied: [vhs]),
        act: (cubit) => cubit
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.strobe)),
        verify: (cubit) {
          expect(
            [for (final e in cubit.state.previewEffects) e.effect],
            [
              vhs.effect,
              const VideoEffect.strobe(
                intensity: VideoEditorEffectsCubit.defaultIntensity,
              ),
            ],
          );
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'previews a flashing pick on top of the other flashing effects',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(
          applied: [
            EditorVideoEffect(
              id: 'negative',
              effect: VideoEffect.negativeFlash(
                startTime: Duration(seconds: 1),
                endTime: Duration(seconds: 2),
              ),
            ),
            vignette,
          ],
        ),
        act: (cubit) => cubit
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.strobe)),
        verify: (cubit) {
          expect(
            [for (final e in cubit.state.previewEffects) e.effect],
            [
              const VideoEffect.negativeFlash(
                startTime: Duration(seconds: 1),
                endTime: Duration(seconds: 2),
              ),
              vignette.effect,
              const VideoEffect.strobe(
                intensity: VideoEditorEffectsCubit.defaultIntensity,
              ),
            ],
          );
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'previews a Time pick without the other Time effects, and keeps the '
        'rest',
        build: buildCubit,
        seed: () => VideoEditorEffectsState(
          applied: [
            EditorVideoEffect.of(
              id: 'echo',
              type: EditorEffectType.echo,
              intensity: 0.5,
            ),
            EditorVideoEffect.of(
              id: 'comic',
              type: EditorEffectType.comic,
              intensity: 0.5,
            ),
          ],
        ),
        act: (cubit) => cubit
          ..startEditing()
          ..selectType(EditorEffectType.motionOnly),
        verify: (cubit) {
          expect(
            [for (final e in cubit.state.previewCustomEffects) e.id],
            [comicVideoEffectId, motionOnlyVideoEffectId],
          );
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'previews picked lightning beside the built-in flashing effects',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(
          applied: [
            EditorVideoEffect(id: 'strobe', effect: VideoEffect.strobe()),
            vignette,
          ],
        ),
        act: (cubit) => cubit
          ..startEditing()
          ..selectType(EditorEffectType.lightning),
        verify: (cubit) {
          expect(cubit.state.previewEffects, const [
            EditorVideoEffect(id: 'strobe', effect: VideoEffect.strobe()),
            vignette,
          ]);
          expect(
            [for (final e in cubit.state.previewCustomEffects) e.id],
            [lightningVideoEffectId],
          );
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'previews a picked strobe beside committed lightning and disco',
        build: buildCubit,
        seed: () => VideoEditorEffectsState(
          applied: [
            EditorVideoEffect.of(
              id: 'lightning',
              type: EditorEffectType.lightning,
              intensity: 0.7,
            ),
            EditorVideoEffect.of(
              id: 'disco',
              type: EditorEffectType.disco,
              intensity: 0.7,
            ),
          ],
        ),
        act: (cubit) => cubit
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.strobe)),
        verify: (cubit) {
          expect(
            [for (final e in cubit.state.previewCustomEffects) e.id],
            [lightningVideoEffectId, discoVideoEffectId],
          );
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'cancel goes back to previewing the committed effects',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(applied: [vhs]),
        act: (cubit) => cubit
          ..startEditing(effectId: 'vhs')
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.glitch))
          ..cancel(),
        verify: (cubit) {
          expect(cubit.state.isEditing, isFalse);
          expect(cubit.state.editingId, isNull);
          expect(
            [for (final e in cubit.state.previewEffects) e.effect],
            [vhs.effect],
          );
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'feeds a newly picked echo to the native preview in place of the '
        'committed one it would replace, and keeps it out of the built-in '
        'preview',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(applied: [vhs, echo]),
        act: (cubit) => cubit
          ..startEditing()
          ..selectType(EditorEffectType.echo)
          ..setIntensity(0.8),
        verify: (cubit) {
          expect(cubit.state.previewCustomEffects, const [
            CustomVideoEffect(
              id: echoVideoEffectId,
              params: {
                EditorVideoEffect.intensityParam: 0.8,
                EffectSettingKeys.spacing: 1.0,
              },
            ),
          ]);
          expect(cubit.state.previewEffects, const [vhs]);
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'feeds an edited echo to the native preview in place of its '
        'committed copy',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(applied: [echo, vhs]),
        act: (cubit) => cubit
          ..startEditing(effectId: 'echo')
          ..setIntensity(0.9),
        verify: (cubit) {
          expect(cubit.state.previewCustomEffects, [
            const CustomVideoEffect(
              id: echoVideoEffectId,
              params: {
                EditorVideoEffect.intensityParam: 0.9,
                EffectSettingKeys.spacing: 1.0,
              },
            ),
          ]);
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'cancel goes back to feeding the committed echo to the native '
        'preview',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(applied: [echo]),
        act: (cubit) => cubit
          ..startEditing(effectId: 'echo')
          ..setIntensity(0.9)
          ..cancel(),
        verify: (cubit) {
          expect(cubit.state.previewCustomEffects, [echo.custom]);
        },
      );
    });

    group('toggleApplied', () {
      VideoEditorEffectsCubit editing() => buildCubit()
        ..syncApplied([vhs, echo])
        ..startEditing();

      test('takes an effect off the preview and puts it back', () async {
        final cubit = editing();
        expect(cubit.state.appliedTypes, [vhs.type, echo.type]);

        cubit
          ..toggleApplied(vhs.type)
          ..toggleApplied(echo.type);
        expect(cubit.state.previewEffects, isEmpty);
        expect(cubit.state.previewCustomEffects, isEmpty);
        // The sheet still lists them, to switch them on again.
        expect(cubit.state.appliedTypes, [vhs.type, echo.type]);

        cubit
          ..toggleApplied(vhs.type)
          ..toggleApplied(echo.type);
        expect(
          [for (final e in cubit.state.previewEffects) e.effect],
          [vhs.effect],
        );
        expect(cubit.state.previewCustomEffects, [echo.custom]);
        await cubit.close();
      });

      test('removes a switched-off effect once confirmed', () async {
        final cubit = editing()..toggleApplied(vhs.type);

        expect(cubit.confirm().effects, [echo]);
        expect(cubit.state.applied, [echo]);
        expect(cubit.state.switchedOff, isEmpty);
        await cubit.close();
      });

      test('keeps the effects when the editor is cancelled', () async {
        final cubit = editing()
          ..toggleApplied(vhs.type)
          ..cancel();

        expect(cubit.state.applied, [vhs, echo]);
        expect(
          [for (final e in cubit.state.previewEffects) e.effect],
          [vhs.effect],
        );
        await cubit.close();
      });

      test('leaves the others alone while one effect is changed', () async {
        final cubit = buildCubit()
          ..syncApplied([vhs, echo])
          ..startEditing(effectId: 'vhs');
        expect(cubit.state.appliedTypes, isEmpty);

        cubit.toggleApplied(echo.type);
        expect(cubit.state.switchedOff, isEmpty);
        await cubit.close();
      });
    });

    group('setPickingFromPicture', () {
      final splash = EditorVideoEffect.of(
        id: 'splash',
        type: EditorEffectType.colorSplash,
        intensity: 0.8,
      );

      test(
        'leaves a picked colour splash out of the preview while its '
        'colour is picked off the picture, and shows it again after',
        () async {
          final cubit = buildCubit()
            ..syncApplied([echo])
            ..startEditing()
            ..selectType(EditorEffectType.colorSplash)
            ..setPickingFromPicture(picking: true);
          expect(cubit.state.previewCustomEffects, [echo.custom]);

          cubit.setPickingFromPicture(picking: false);
          expect(
            [for (final e in cubit.state.previewCustomEffects) e.id],
            [echoVideoEffectId, colorSplashVideoEffectId],
          );
          await cubit.close();
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'leaves an edited colour splash out of the preview, its committed '
        'copy too, while its colour is picked',
        build: buildCubit,
        seed: () => VideoEditorEffectsState(applied: [splash, echo]),
        act: (cubit) => cubit
          ..startEditing(effectId: 'splash')
          ..setPickingFromPicture(picking: true),
        verify: (cubit) {
          expect(cubit.state.previewCustomEffects, [echo.custom]);
        },
      );

      test(
        'leaves every other committed colour splash out too while a new '
        "one's colour is picked, and shows them again after",
        () async {
          final cubit = buildCubit()
            ..syncApplied([splash, echo])
            ..startEditing()
            ..selectType(EditorEffectType.colorSplash)
            ..setPickingFromPicture(picking: true);
          expect(cubit.state.previewCustomEffects, [echo.custom]);

          cubit.setPickingFromPicture(picking: false);
          expect(
            [for (final e in cubit.state.previewCustomEffects) e.id],
            [
              colorSplashVideoEffectId,
              echoVideoEffectId,
              colorSplashVideoEffectId,
            ],
          );
          await cubit.close();
        },
      );

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'shows the committed effects again once the editor closes',
        build: buildCubit,
        seed: () => VideoEditorEffectsState(applied: [splash]),
        act: (cubit) => cubit
          ..startEditing(effectId: 'splash')
          ..setPickingFromPicture(picking: true)
          ..cancel(),
        verify: (cubit) {
          expect(cubit.state.isPickingFromPicture, isFalse);
          expect(cubit.state.previewCustomEffects, [splash.custom]);
        },
      );

      test('is ignored once the cubit is closed, as the sheet can close '
          'after the editor', () async {
        final cubit = buildCubit()..startEditing();
        await cubit.close();

        expect(
          () => cubit.setPickingFromPicture(picking: false),
          returnsNormally,
        );
      });
    });

    group('confirm', () {
      test('adds a new effect over the whole video after the others', () {
        final cubit = buildCubit()
          ..syncApplied(const [vhs])
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.glitch))
          ..setIntensity(0.5);
        addTearDown(cubit.close);

        const added = EditorVideoEffect(
          id: 'new',
          effect: VideoEffect.glitch(intensity: 0.5),
        );
        expect(cubit.confirm().effects, const [vhs, added]);
        expect(cubit.state.isEditing, isFalse);
        expect(cubit.state.applied, const [vhs, added]);
      });

      test('adds the echo as a custom effect the preview leaves out', () {
        final cubit = buildCubit()
          ..syncApplied(const [vhs])
          ..startEditing()
          ..selectType(EditorEffectType.echo)
          ..setIntensity(0.6);
        addTearDown(cubit.close);

        expect(cubit.state.previewEffects, const [vhs]);
        const added = EditorVideoEffect.custom(
          id: 'new',
          custom: CustomVideoEffect(
            id: echoVideoEffectId,
            params: {
              EditorVideoEffect.intensityParam: 0.6,
              EffectSettingKeys.spacing: 1.0,
            },
          ),
        );
        expect(cubit.confirm().effects, const [vhs, added]);
      });

      test('changes an edited effect in place and keeps its window', () {
        final cubit = buildCubit()
          ..syncApplied(const [vhs, vignette])
          ..startEditing(effectId: 'vhs')
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.oldFilm))
          ..setIntensity(0.9);
        addTearDown(cubit.close);

        expect(cubit.confirm().effects, const [
          EditorVideoEffect(
            id: 'vhs',
            effect: VideoEffect.oldFilm(
              intensity: 0.9,
              startTime: Duration(seconds: 1),
              endTime: Duration(seconds: 3),
            ),
          ),
          vignette,
        ]);
      });

      test('keeps the fades of an edited effect, which the timeline sets', () {
        final faded = vhs.withFades(
          fadeIn: const Duration(milliseconds: 500),
          fadeOut: const Duration(seconds: 1),
        );
        final cubit = buildCubit()
          ..syncApplied([faded, vignette])
          ..startEditing(effectId: 'vhs')
          ..selectType(EditorEffectType.swirl)
          ..setIntensity(0.9);
        addTearDown(cubit.close);

        final edited = cubit.confirm().effects.first;
        expect(edited.type, EditorEffectType.swirl);
        expect(edited.fadeIn, const Duration(milliseconds: 500));
        expect(edited.fadeOut, const Duration(seconds: 1));
      });

      test('keeps the shape an edited effect is limited to, and previews it '
          'there', () {
        const mask = LayerShapeMask(
          shape: LayerShapeMaskShape.heart,
          keyframes: [
            LayerShapeMaskKeyframe(
              time: Duration(seconds: 1),
              center: Offset(0.75, 0.5),
            ),
          ],
        );
        final cubit = buildCubit()
          ..syncApplied([vhs.withShapeMask(mask), vignette])
          ..startEditing(effectId: 'vhs')
          ..selectType(EditorEffectType.swirl)
          ..setIntensity(0.9);
        addTearDown(cubit.close);

        // The pick previews over the whole video, so the mask's keyframe,
        // a second after the effect's start at 1 s, is 2 s from there.
        expect(
          cubit.state.selection!.shapeMask!.keyframes.single.time,
          const Duration(seconds: 2),
        );
        final edited = cubit.confirm().effects.first;
        expect(edited.type, EditorEffectType.swirl);
        expect(edited.shapeMask, mask);
      });

      group('an effect whose centre follows an object', () {
        final path = EffectCenterPath(const [
          (time: Duration.zero, center: Offset(0.2, 0.2)),
          (time: Duration(seconds: 1), center: Offset(0.8, 0.6)),
        ]);
        final swirl = EditorVideoEffect.of(
          id: 'swirl',
          type: EditorEffectType.swirl,
          intensity: 0.6,
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 3),
        ).withCenter(const Offset(0.5, 0.5)).withCenterPath(path);

        test('keeps following it when the pick has a centre too, and '
            'previews it there', () {
          final cubit = buildCubit()
            ..syncApplied([swirl, vignette])
            ..startEditing(effectId: 'swirl')
            ..selectType(EditorEffectType.ripple);
          addTearDown(cubit.close);

          expect(cubit.state.selectionCenterPath, path);
          // The pick previews over the whole video, so the place a second
          // after the effect's start at 1 s is 2 s from there.
          expect(
            cubit.state.selection!.centerPath!.points.last.time,
            const Duration(seconds: 2),
          );
          final edited = cubit.confirm().effects.first;
          expect(edited.type, EditorEffectType.ripple);
          expect(edited.centerPath, path);
        });

        test('leaves an unchanged effect as it is', () {
          final cubit = buildCubit()
            ..syncApplied([swirl, vignette])
            ..startEditing(effectId: 'swirl');
          addTearDown(cubit.close);

          expect(identical(cubit.confirm().effects.first, swirl), isTrue);
        });

        test('stops following it when the pick has no centre', () {
          final cubit = buildCubit()
            ..syncApplied([swirl, vignette])
            ..startEditing(effectId: 'swirl')
            ..selectType(EditorEffectType.rainbowCycle);
          addTearDown(cubit.close);

          expect(cubit.state.selectionCenterPath, isNull);
          expect(cubit.confirm().effects.first.centerPath, isNull);
        });

        test('stops following it when asked, the centre staying where it '
            'was marked', () {
          final marked = swirl.withCenter(const Offset(0.3, 0.7));
          final cubit = buildCubit()
            ..syncApplied([marked, vignette])
            ..startEditing(effectId: 'swirl')
            ..stopFollowing();
          addTearDown(cubit.close);

          expect(cubit.state.selectionCenterPath, isNull);
          final edited = cubit.confirm().effects.first;
          expect(edited.centerPath, isNull);
          expect(edited.centerAt(Duration.zero), const Offset(0.3, 0.7));
        });

        test('keeps where the object was marked across a switch to another '
            'effect with a centre', () {
          final marked = swirl.withCenter(const Offset(0.3, 0.7));
          final cubit = buildCubit()
            ..syncApplied([marked, vignette])
            ..startEditing(effectId: 'swirl')
            ..selectType(EditorEffectType.rainbowCycle)
            ..selectType(EditorEffectType.ripple)
            ..stopFollowing();
          addTearDown(cubit.close);

          final edited = cubit.confirm().effects.first;
          expect(edited.type, EditorEffectType.ripple);
          expect(edited.centerAt(Duration.zero), const Offset(0.3, 0.7));
        });

        test('keeps where the object was marked when its look is reset', () {
          final marked = swirl.withCenter(const Offset(0.3, 0.7));
          final cubit = buildCubit()
            ..syncApplied([marked, vignette])
            ..startEditing(effectId: 'swirl')
            ..setSetting(EffectSettingKeys.size, 1.8)
            ..resetSettings(EffectSettingGroup.look)
            ..stopFollowing();
          addTearDown(cubit.close);

          final edited = cubit.confirm().effects.first;
          expect(edited.centerAt(Duration.zero), const Offset(0.3, 0.7));
        });

        test('follows it again when editing starts anew', () {
          final cubit = buildCubit()
            ..syncApplied([swirl, vignette])
            ..startEditing(effectId: 'swirl')
            ..stopFollowing()
            ..startEditing(effectId: 'swirl');
          addTearDown(cubit.close);

          expect(cubit.state.selectionCenterPath, path);
        });
      });

      test('removes an edited effect dialed down to no intensity', () {
        final cubit = buildCubit()
          ..syncApplied(const [vhs, vignette])
          ..startEditing(effectId: 'vhs')
          ..setIntensity(0);
        addTearDown(cubit.close);
        expect(cubit.confirm().effects, const [vignette]);

        cubit
          ..startEditing(effectId: 'vignette')
          ..setIntensity(0);
        expect(cubit.confirm().effects, isEmpty);
        expect(cubit.state.applied, isEmpty);
      });

      group('names the effect it put on the video, for the recent effects', () {
        test('a new one', () {
          final cubit = buildCubit()
            ..startEditing()
            ..selectType(EditorEffectType.swirl);
          addTearDown(cubit.close);

          expect(cubit.confirm().used, EditorEffectType.swirl);
        });

        test('the type an edited effect was switched to', () {
          final cubit = buildCubit()
            ..syncApplied(const [vhs])
            ..startEditing(effectId: 'vhs')
            ..selectType(EditorEffectType.swirl);
          addTearDown(cubit.close);

          expect(cubit.confirm().used, EditorEffectType.swirl);
        });

        test('none when an edited effect only changed its intensity', () {
          final cubit = buildCubit()
            ..syncApplied(const [vhs])
            ..startEditing(effectId: 'vhs')
            ..setIntensity(0.2);
          addTearDown(cubit.close);

          final result = cubit.confirm();
          expect(result.effects.single.intensity, 0.2);
          expect(result.used, isNull);
        });

        test('none when nothing was picked', () {
          final cubit = buildCubit()..startEditing();
          addTearDown(cubit.close);

          expect(cubit.confirm().used, isNull);
        });
      });

      test('lets a new flashing effect play on top of another one', () {
        const negative = EditorVideoEffect(
          id: 'negative',
          effect: VideoEffect.negativeFlash(
            startTime: Duration(seconds: 1),
            endTime: Duration(seconds: 2),
          ),
        );
        final cubit = buildCubit()
          ..syncApplied(const [negative, vignette])
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.strobe));
        addTearDown(cubit.close);

        final result = cubit.confirm();

        expect(result.replaced, isNull);
        expect(result.effects.map((e) => e.id), [
          'negative',
          'vignette',
          'new',
        ]);
        expect(cubit.state.applied, result.effects);
      });

      test('reports no replacement when nothing flashes on top', () {
        final cubit = buildCubit()
          ..syncApplied(const [vhs])
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.strobe));
        addTearDown(cubit.close);

        expect(cubit.confirm().replaced, isNull);
      });

      test('lets a new Time effect replace another one in its window, and '
          'says so', () {
        final echo = EditorVideoEffect.of(
          id: 'echo',
          type: EditorEffectType.echo,
          intensity: 0.5,
        );
        final cubit = buildCubit()
          ..syncApplied([echo, vignette])
          ..startEditing()
          ..selectType(EditorEffectType.timeWarp);
        addTearDown(cubit.close);

        final result = cubit.confirm();

        expect(result.replaced, EditorEffectExclusiveGroup.earlierFrames);
        expect(result.effects.map((e) => e.id), ['vignette', 'new']);
      });

      test('lets a new datamosh replace a Time effect in its window, since '
          'it reads earlier frames too', () {
        final echo = EditorVideoEffect.of(
          id: 'echo',
          type: EditorEffectType.echo,
          intensity: 0.5,
        );
        final cubit = buildCubit()
          ..syncApplied([echo, vignette])
          ..startEditing()
          ..selectType(EditorEffectType.datamosh);
        addTearDown(cubit.close);

        final result = cubit.confirm();

        expect(result.replaced, EditorEffectExclusiveGroup.earlierFrames);
        expect(result.effects.map((e) => e.id), ['vignette', 'new']);
      });

      test('adds nothing when a new effect is left on "none"', () {
        final cubit = buildCubit()
          ..syncApplied(const [vhs])
          ..startEditing();
        addTearDown(cubit.close);

        expect(cubit.confirm().effects, const [vhs]);
      });
    });

    group('a look that is not in the app', () {
      const type = EditorEffectType.custom('divine.remoteLook.sunset');
      final first = RemoteLook(version: 1, tableHash: 'a' * 64);
      final second = RemoteLook(version: 2, tableHash: 'b' * 64);

      /// The look on the video after picking it in [first]'s version.
      EditorVideoEffect committed(VideoEditorEffectsCubit cubit) {
        cubit
          ..startEditing()
          ..selectType(type, remoteLook: first);
        final (:effects, replaced: _, :used) = cubit.confirm();
        expect(used, type);
        return effects.single;
      }

      test('is put on the video in the version that was picked', () {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(committed(cubit).remoteLook, first);
      });

      test('keeps its version while it is edited, until it is picked '
          'again', () {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final id = committed(cubit).id;

        cubit
          ..startEditing(effectId: id)
          ..setIntensity(0.3);
        final edited = cubit.confirm().effects.single;
        expect(edited.intensity, 0.3);
        expect(edited.remoteLook, first);

        cubit
          ..startEditing(effectId: id)
          ..selectType(type, remoteLook: second);
        final updated = cubit.confirm().effects.single;
        expect(updated.intensity, 0.3);
        expect(updated.remoteLook, second);
      });
    });

    group('on the beat', () {
      final music = AudioEvent(
        id: 'music',
        pubkey: 'a' * 64,
        createdAt: 1735689600,
        url: '/tmp/music.mp3',
        duration: 30,
      );
      final mutedClip = DivineVideoClip(
        id: 'clip',
        video: EditorVideo.file('${Directory.systemTemp.path}/clip.mp4'),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2026),
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
        volume: 0,
      );

      /// A cubit whose music reads as a kick every half second, or fails to
      /// read with [failure].
      VideoEditorEffectsCubit buildWithMusic({
        List<AudioExtractConfigs>? reads,
        Exception? failure,
      }) => VideoEditorEffectsCubit(
        createId: () => 'new',
        beatResolver: VideoEditorBeatResolver(
          extractAudio: (configs) async {
            reads?.add(configs);
            if (failure != null) throw failure;
            return drumLoopWav(configs);
          },
        ),
      );

      Future<VideoEditorEffectsState> settled(VideoEditorEffectsCubit cubit) =>
          cubit.state.beatStatus == VideoEditorBeatStatus.loading
          ? cubit.stream.firstWhere(
              (state) => state.beatStatus != VideoEditorBeatStatus.loading,
            )
          : Future.value(cubit.state);

      test('commits onBeat only for an effect that can fire on the beat', () {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(
            const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
          )
          ..setOnBeat(onBeat: true);
        expect(cubit.confirm().effects.single.onBeat, isTrue);

        cubit
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.vignette))
          ..setOnBeat(onBeat: true);
        expect(cubit.confirm().effects.last.onBeat, isFalse);
      });

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'opens an effect on the beat with the switch on',
        build: buildCubit,
        seed: () => const VideoEditorEffectsState(
          applied: [
            EditorVideoEffect(
              id: 'zoom',
              effect: VideoEffect.zoomPulse(),
              onBeat: true,
            ),
          ],
        ),
        act: (cubit) => cubit.startEditing(effectId: 'zoom'),
        verify: (cubit) => expect(cubit.state.onBeat, isTrue),
      );

      test('commits the zoom blur on the beat as a custom effect', () {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.zoomBlur)
          ..setOnBeat(onBeat: true);

        final committed = cubit.confirm().effects.single;

        expect(committed.custom?.id, zoomBlurVideoEffectId);
        expect(committed.onBeat, isTrue);
        expect(cubit.state.needsBeats, isTrue);
      });

      blocTest<VideoEditorEffectsCubit, VideoEditorEffectsState>(
        'opens a zoom blur on the beat with the switch on',
        build: buildCubit,
        seed: () => VideoEditorEffectsState(
          applied: [
            EditorVideoEffect.of(
              id: 'zoom',
              type: EditorEffectType.zoomBlur,
              intensity: 0.6,
              onBeat: true,
            ),
          ],
        ),
        act: (cubit) => cubit.startEditing(effectId: 'zoom'),
        verify: (cubit) {
          expect(cubit.state.selectedType, EditorEffectType.zoomBlur);
          expect(cubit.state.onBeat, isTrue);
          expect(cubit.state.selectionOnBeat, isTrue);
        },
      );

      test('finds the beats of the music once an effect needs them', () async {
        final reads = <AudioExtractConfigs>[];
        final cubit = buildWithMusic(reads: reads)
          ..syncBeatSource(sounds: [music], clips: [mutedClip]);
        expect(cubit.state.beatStatus, VideoEditorBeatStatus.idle);
        expect(reads, isEmpty);

        cubit
          ..startEditing()
          ..selectType(
            const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
          )
          ..setOnBeat(onBeat: true);
        final state = await settled(cubit);

        expect(state.beatStatus, VideoEditorBeatStatus.ready);
        // A kick every half second of the six-second video.
        expect(state.beats.length, inInclusiveRange(11, 12));
        expect(reads, hasLength(1));
        await cubit.close();
      });

      test('finds the beats through every clip the preview plays, while an '
          'outro is placed against where the export stops', () async {
        final cubit = buildWithMusic()
          ..syncBeatSource(
            sounds: [music],
            clips: [mutedClip.copyWith(duration: const Duration(seconds: 10))],
          )
          ..startEditing()
          ..selectType(
            const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
          )
          ..setOnBeat(onBeat: true);
        final state = await settled(cubit);

        expect(state.beats.last, greaterThan(VideoEditorConstants.maxDuration));
        expect(state.timelineEnd, VideoEditorConstants.maxDuration);
        await cubit.close();
      });

      test('finds the beats the export finds before where it stops, also '
          'when the music swells past it', () async {
        // Quiet kicks every half second, 46 dB louder from 8 s on: read
        // through all ten seconds, the quiet ones fall below the floor.
        Uint8List swellingDrums(AudioExtractConfigs configs) {
          final from = configs.startTime ?? Duration.zero;
          final to = configs.endTime ?? const Duration(seconds: 30);
          final samples = silentAudio(to - from);
          for (
            var kick = const Duration(milliseconds: 250);
            kick < to;
            kick += const Duration(milliseconds: 500)
          ) {
            if (kick < from) continue;
            addKick(
              samples,
              kick - from,
              level: kick < const Duration(seconds: 8) ? 0.02 : 4,
            );
          }
          return wavBytes(samples, bits: 32, float: true);
        }

        final cubit =
            VideoEditorEffectsCubit(
                createId: () => 'new',
                beatResolver: VideoEditorBeatResolver(
                  extractAudio: (configs) async => swellingDrums(configs),
                ),
              )
              ..syncBeatSource(
                sounds: [music],
                clips: [
                  mutedClip.copyWith(duration: const Duration(seconds: 10)),
                ],
              )
              ..startEditing()
              ..selectType(
                const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
              )
              ..setOnBeat(onBeat: true);
        final state = await settled(cubit);

        // A kick every half second from 0.25 s, as the export reads them.
        expect(
          state.beats.where((beat) => beat < VideoEditorConstants.maxDuration),
          hasLength(13),
        );
        expect(state.beats.last, greaterThan(const Duration(seconds: 8)));
        await cubit.close();
      });

      test('says when nothing makes a sound or the music cannot be '
          'read', () async {
        final silent = buildWithMusic()
          ..syncBeatSource(sounds: const [], clips: [mutedClip])
          ..startEditing()
          ..selectType(
            const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
          )
          ..setOnBeat(onBeat: true);
        expect(
          (await settled(silent)).beatStatus,
          VideoEditorBeatStatus.noSound,
        );

        final unreadable =
            buildWithMusic(failure: PlatformException(code: 'gone'))
              ..syncBeatSource(sounds: [music], clips: [mutedClip])
              ..startEditing()
              ..selectType(
                const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
              )
              ..setOnBeat(onBeat: true);
        expect(
          (await settled(unreadable)).beatStatus,
          VideoEditorBeatStatus.failed,
        );
        await silent.close();
        await unreadable.close();
      });
    });

    group('hit timing', () {
      const slow = HitTimingSettings(
        duration: Duration(seconds: 2),
        interval: Duration(seconds: 3),
        repeats: false,
      );

      HitTimingSettings timingOf(
        EditorEffectType type,
        Map<String, Object?> params,
      ) => HitTimingSettings.fromParams(params, defaults: type.hitTiming!);

      test('a new shockwave stores its timing and its default look next to '
          'its intensity', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.shockwave);
        slow.toParams().forEach(cubit.setSetting);

        final params = cubit.confirm().effects.single.custom!.params;

        expect(timingOf(EditorEffectType.shockwave, params), slow);
        expect(params, containsPair(EffectSettingKeys.centerX, 0.5));
        expect(params, containsPair(EffectSettingKeys.fringe, 1.0));
        expect(
          params,
          containsPair(
            EditorVideoEffect.intensityParam,
            VideoEditorEffectsCubit.defaultIntensity,
          ),
        );
        await cubit.close();
      });

      test('editing a committed effect starts from its timing', () async {
        final committed = EditorVideoEffect.of(
          id: 'plasma',
          type: EditorEffectType.plasma,
          intensity: 0.5,
          settings: slow.toParams(),
        );
        final cubit = buildCubit()
          ..syncApplied([committed])
          ..startEditing(effectId: 'plasma');

        expect(
          timingOf(EditorEffectType.plasma, cubit.state.selectedSettings),
          slow,
        );
        await cubit.close();
      });

      test(
        'starts another hit effect at its own timing',
        () async {
          final cubit = buildCubit()
            ..startEditing()
            ..selectType(EditorEffectType.shockwave);
          slow.toParams().forEach(cubit.setSetting);
          expect(
            timingOf(EditorEffectType.shockwave, cubit.state.selectedSettings),
            slow,
          );

          cubit.selectType(EditorEffectType.subwoofer);

          expect(
            timingOf(EditorEffectType.subwoofer, cubit.state.selectedSettings),
            EditorEffectType.subwoofer.hitTiming,
          );
          await cubit.close();
        },
      );
    });

    group('hit look', () {
      test('a new blast stores its look next to its timing', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.plasma)
          ..setSetting(EffectSettingKeys.color, 0xFF00FF00)
          ..setSetting(EffectSettingKeys.centerX, 0.2);

        final params = cubit.confirm().effects.single.custom!.params;

        expect(params, containsPair(EffectSettingKeys.color, 0xFF00FF00));
        expect(params, containsPair(EffectSettingKeys.centerX, 0.2));
        expect(params, containsPair(HitTimingSettings.hitParam, 800000));
        await cubit.close();
      });

      test('a blast keeps its own colour until the user picks one', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.energyWave);

        final params = cubit.confirm().effects.single.custom!.params;

        expect(params, containsPair(EffectSettingKeys.color, 0xFFFF290F));
        await cubit.close();
      });

      test('editing a committed effect starts from its look, and resetting '
          'the look puts its defaults back and leaves the timing', () async {
        final committed = EditorVideoEffect.of(
          id: 'smoke',
          type: EditorEffectType.smokeBurst,
          intensity: 0.5,
          settings: const {
            EffectSettingKeys.centerX: 0.2,
            EffectSettingKeys.reach: 0.5,
            EffectSettingKeys.color: 0xFF00FF00,
            HitTimingSettings.hitParam: 2000000,
          },
        );
        final cubit = buildCubit()
          ..syncApplied([committed])
          ..startEditing(effectId: 'smoke');
        expect(cubit.state.selectedSettings[EffectSettingKeys.centerX], 0.2);
        expect(cubit.state.selectedSettings[EffectSettingKeys.reach], 0.5);

        cubit.resetSettings(EffectSettingGroup.look);

        final settings = cubit.state.selectedSettings;
        expect(settings[EffectSettingKeys.centerX], 0.5);
        expect(settings[EffectSettingKeys.reach], 1.0);
        expect(settings[EffectSettingKeys.color], 0xFFD1CFC9);
        expect(settings[HitTimingSettings.hitParam], 2000000);
        await cubit.close();
      });
    });

    group('settings', () {
      test('confirming a legacy effect without changes keeps its history '
          'entry intact', () async {
        final committed = EditorVideoEffect.of(
          id: 'fisheye',
          type: EditorEffectType.fisheye,
          intensity: 0.6,
          startTime: const Duration(seconds: 1),
        );
        final cubit = buildCubit()
          ..syncApplied([committed])
          ..startEditing(effectId: committed.id);

        expect(cubit.confirm().effects, [committed]);
        await cubit.close();
      });

      test('open only for an effect that has any, and close when the editor '
          'opens or closes', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.introFade)
          ..setSettingsOpen(open: true);
        expect(cubit.state.showsSettings, isFalse);

        cubit.selectType(EditorEffectType.shockwave);
        expect(cubit.state.showsSettings, isTrue);

        cubit.cancel();
        expect(cubit.state.isSettingsOpen, isFalse);

        cubit
          ..startEditing()
          ..selectType(EditorEffectType.drops)
          ..setSettingsOpen(open: true)
          ..confirm();
        expect(cubit.state.isSettingsOpen, isFalse);
        await cubit.close();
      });

      test('setSetting brings a value into the range of its setting, and '
          'ignores a key the picked effect has no setting for', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.shockwave)
          ..setSetting(EffectSettingKeys.shake, 9)
          ..setSetting(DropsEffectSettings.countParam, 4);

        expect(cubit.state.settingValues, {EffectSettingKeys.shake: 2.0});
        await cubit.close();
      });

      test('starts another effect at its default settings and off the beat, '
          'and keeps them when the same effect is picked again', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.shockwave)
          ..setSetting(EffectSettingKeys.centerX, 0.2)
          ..setOnBeat(onBeat: true)
          ..selectType(EditorEffectType.shockwave);
        expect(cubit.state.settingValues, {EffectSettingKeys.centerX: 0.2});
        expect(cubit.state.onBeat, isTrue);

        // The energy wave has the very same centre setting, and still starts
        // at its default.
        cubit.selectType(EditorEffectType.energyWave);
        expect(cubit.state.settingValues, isEmpty);
        expect(cubit.state.onBeat, isFalse);
        await cubit.close();
      });

      test('resetting a group leaves the settings of the others', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.shockwave)
          ..setSetting(EffectSettingKeys.centerX, 0.2)
          ..setSetting(HitTimingSettings.hitParam, 2000000)
          ..resetSettings(EffectSettingGroup.timing);

        expect(cubit.state.settingValues, {EffectSettingKeys.centerX: 0.2});
        await cubit.close();
      });
    });

    group('built-in settings', () {
      test('a built-in effect keeps only the settings the user changed in its '
          'params', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.glitch))
          ..setSetting(VideoEffectParams.frequency, 2.0);

        final effect = cubit.confirm().effects.single.effect!;

        expect(effect.params, {VideoEffectParams.frequency: 2.0});
        await cubit.close();
      });

      test('an untouched built-in effect has no params', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.wave));

        expect(cubit.confirm().effects.single.effect!.params, isEmpty);
        await cubit.close();
      });

      test(
        'editing a committed built-in effect starts from its params',
        () async {
          const wave = EditorVideoEffect(
            id: 'wave',
            effect: VideoEffect.wave(params: {VideoEffectParams.speed: 2}),
          );
          final cubit = buildCubit()
            ..syncApplied(const [wave])
            ..startEditing(effectId: 'wave');

          expect(cubit.state.selectedSettings[VideoEffectParams.speed], 2.0);
          expect(
            cubit.confirm().effects.single.effect!.params,
            {VideoEffectParams.speed: 2.0},
          );
          await cubit.close();
        },
      );
    });

    group('emoji rain', () {
      const emojiKey = EffectSettingKeys.emoji;

      test('draws the default emoji once the editor opens, which a new emoji '
          'rain starts with, and draws each emoji only once', () async {
        final drawn = <String>[];
        final cubit = VideoEditorEffectsCubit(
          createId: () => 'new',
          drawEmoji: (emoji) async {
            drawn.add(emoji);
            return 'picture of $emoji';
          },
        )..startEditing();
        await pumpEventQueue();
        cubit.selectType(EditorEffectType.emojiRain);

        expect(cubit.state.selectedSettings[emojiKey], {
          'text': EffectEmojiSetting.defaultEmoji,
          'image': 'picture of ${EffectEmojiSetting.defaultEmoji}',
        });

        cubit
          ..cancel()
          ..startEditing();
        await pumpEventQueue();
        expect(drawn, [EffectEmojiSetting.defaultEmoji]);
        await cubit.close();
      });

      test('picks an emoji with its picture, a later pick winning over one '
          'still being drawn', () async {
        final drawing = <String, Completer<String?>>{};
        final cubit = VideoEditorEffectsCubit(
          drawEmoji: (emoji) => (drawing[emoji] = Completer<String?>()).future,
        )..startEditing();
        cubit.selectType(EditorEffectType.emojiRain);

        final first = cubit.pickEmoji(emojiKey, '🍕');
        final second = cubit.pickEmoji(emojiKey, '🔥');
        drawing['🔥']!.complete('fire');
        await second;
        drawing['🍕']!.complete('pizza');
        await first;

        expect(cubit.state.settingValues[emojiKey], {
          'text': '🔥',
          'image': 'fire',
        });
        expect(cubit.state.emojiImages, containsPair('🍕', 'pizza'));
        await cubit.close();
      });

      test(
        'keeps a picked emoji it could not draw, without a picture',
        () async {
          final cubit = VideoEditorEffectsCubit(
            drawEmoji: (emoji) async => throw Exception('no emoji font'),
          )..startEditing();
          cubit.selectType(EditorEffectType.emojiRain);

          await cubit.pickEmoji(emojiKey, '🌸');

          expect(cubit.state.settingValues[emojiKey], {'text': '🌸'});
          await cubit.close();
        },
      );

      test('ignores an emoji for an effect without an emoji setting', () async {
        final cubit = VideoEditorEffectsCubit(
          drawEmoji: (emoji) async => 'picture',
        )..startEditing();
        cubit.selectType(EditorEffectType.snow);

        await cubit.pickEmoji(emojiKey, '🌸');

        expect(cubit.state.settingValues, isEmpty);
        await cubit.close();
      });

      test('confirming an untouched emoji rain keeps its history entry, '
          'emoji and all', () async {
        final committed = EditorVideoEffect.of(
          id: 'rain',
          type: EditorEffectType.emojiRain,
          intensity: 0.6,
          settings: {
            emojiKey: EffectEmojiSetting.valueOf('🍕', image: 'cGl6emE='),
          },
        );
        final cubit = buildCubit()
          ..syncApplied([committed])
          ..startEditing(effectId: committed.id);

        expect(cubit.confirm().effects.single, same(committed));
        await cubit.close();
      });
    });

    group('syncBeatSource', () {
      test('ends the beats where the video stops', () async {
        final long = DivineVideoClip(
          id: 'long',
          video: EditorVideo.file('${Directory.systemTemp.path}/long.mp4'),
          duration: const Duration(seconds: 10),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );
        final single = VideoEditorEffectsCubit()
          ..syncBeatSource(sounds: const [], clips: [long]);
        final minute = VideoEditorEffectsCubit()
          ..syncBeatSource(
            sounds: const [],
            clips: [long],
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          );
        addTearDown(single.close);
        addTearDown(minute.close);

        expect(
          single.state.beatInput?.exportEnd,
          VideoEditorConstants.maxDuration,
        );
        expect(
          minute.state.beatInput?.exportEnd,
          const Duration(seconds: 10),
        );
      });
    });

    group('date stamp', () {
      DivineVideoClip clip(String id, DateTime recordedAt) => DivineVideoClip(
        id: id,
        video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: recordedAt,
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );

      VideoEditorEffectsCubit buildRecorded() =>
          VideoEditorEffectsCubit(
            createId: () => 'new',
            dateStampLayout: DateStampLayout.dayMonthYearDots,
          )..syncBeatSource(
            sounds: const [],
            clips: [
              clip('first', DateTime(1998, 12, 24, 18, 30)),
              clip('second', DateTime(2026, 12, 2)),
            ],
          );

      test('starts a new stamp at the day and time of day the first clip was '
          "recorded, written the creator's way", () async {
        final cubit = buildRecorded();

        expect(
          cubit.state.dateStamp,
          const DateStampDefaults(
            day: 19981224,
            layout: DateStampLayout.dayMonthYearDots,
            secondOfDay: 18 * 3600 + 30 * 60,
          ),
        );
        await cubit.close();
      });

      test('has no day before the editor says which clips it has', () async {
        final cubit = VideoEditorEffectsCubit(
          dateStampLayout: DateStampLayout.dayMonthYearDots,
        )..selectType(EditorEffectType.camcorder);

        expect(cubit.state.dateStamp, isNull);
        expect(cubit.state.selectedSettings[EffectSettingKeys.date], 0);
        await cubit.close();
      });

      test('stores the day and the way it is written with a new '
          'camcorder', () async {
        final cubit = buildRecorded()
          ..startEditing()
          ..selectType(EditorEffectType.camcorder);

        final added = cubit.confirm().effects.single;

        expect(added.custom!.params[EffectSettingKeys.date], 19981224);
        expect(
          added.custom!.params[EffectSettingKeys.dateFormat],
          DateStampLayout.dayMonthYearDots.index,
        );
        expect(camcorderStampGlyphs(added.custom!.params), [
          2, 4, 10, 1, 2, 10, 1, 9, 9, 8, //
        ]);
        await cubit.close();
      });

      test('stores the day and the time of day with a new security '
          'cam', () async {
        final cubit = buildRecorded()
          ..startEditing()
          ..selectType(EditorEffectType.cctv);

        final added = cubit.confirm().effects.single;

        expect(added.custom!.params[EffectSettingKeys.date], 19981224);
        expect(added.custom!.params[EffectSettingKeys.time], 66600);
        expect(
          cctvTimestampParams(
            added.custom!.params,
          )[EditorVideoEffect.stampParam],
          [2, 4, 10, 1, 2, 10, 1, 9, 9, 8],
        );
        await cubit.close();
      });

      test('keeps a day the user picked, and goes back to the recording day '
          'on a reset', () async {
        final cubit = buildRecorded()
          ..startEditing()
          ..selectType(EditorEffectType.camcorder)
          ..setSetting(EffectSettingKeys.date, 20001231)
          ..setSetting(
            EffectSettingKeys.dateFormat,
            DateStampLayout.yearMonthDayDashes.index,
          );
        expect(cubit.state.selectedSettings[EffectSettingKeys.date], 20001231);

        cubit.resetSettings(EffectSettingGroup.look);

        final settings = cubit.state.selectedSettings;
        expect(settings[EffectSettingKeys.date], 19981224);
        expect(
          settings[EffectSettingKeys.dateFormat],
          DateStampLayout.dayMonthYearDots.index,
        );
        await cubit.close();
      });

      test('keeps the stored day of a camcorder edited after the clips '
          'changed', () async {
        final committed = EditorVideoEffect.of(
          id: 'camcorder',
          type: EditorEffectType.camcorder,
          intensity: 0.7,
          settings: {
            EffectSettingKeys.date: 20001231,
            EffectSettingKeys.dateFormat:
                DateStampLayout.monthDayYearSlashes.index,
          },
        );
        final cubit = buildRecorded()
          ..syncApplied([committed])
          ..startEditing(effectId: 'camcorder')
          ..setIntensity(0.9);

        final edited = cubit.confirm().effects.single;

        expect(edited.custom!.params[EffectSettingKeys.date], 20001231);
        expect(
          edited.custom!.params[EffectSettingKeys.dateFormat],
          DateStampLayout.monthDayYearSlashes.index,
        );
        await cubit.close();
      });
    });

    group('drops settings', () {
      const custom = DropsEffectSettings(count: 2, size: 0.8, seed: 9);
      final committed = EditorVideoEffect.custom(
        id: 'drops',
        custom: CustomVideoEffect(
          id: dropsVideoEffectId,
          params: {
            ...custom.toParams(),
            EditorVideoEffect.intensityParam: 0.6,
          },
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 2),
        ),
      );

      test('a new drops effect stores the default settings next to its '
          'intensity', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.drops);

        final result = cubit.confirm();

        expect(result.effects.single.custom!.params, {
          ...const DropsEffectSettings().toParams(),
          EditorVideoEffect.intensityParam:
              VideoEditorEffectsCubit.defaultIntensity,
        });
        await cubit.close();
      });

      test(
        'the picked drops show their settings in the native preview',
        () async {
          final cubit = buildCubit()
            ..startEditing()
            ..selectType(EditorEffectType.drops);
          custom.toParams().forEach(cubit.setSetting);

          final preview = cubit.state.previewCustomEffects.single;

          expect(preview.id, dropsVideoEffectId);
          expect(DropsEffectSettings.fromParams(preview.params), custom);
          await cubit.close();
        },
      );

      test('editing committed drops starts from their settings and keeps '
          'them, and their window, on confirm', () async {
        final cubit = buildCubit()
          ..syncApplied([committed])
          ..startEditing(effectId: 'drops');
        expect(
          DropsEffectSettings.fromParams(cubit.state.selectedSettings),
          custom,
        );

        cubit.setIntensity(0.9);
        final edited = cubit.confirm().effects.single;

        expect(DropsEffectSettings.fromParams(edited.custom!.params), custom);
        expect(edited.intensity, 0.9);
        expect(edited.startTime, const Duration(seconds: 1));
        expect(edited.endTime, const Duration(seconds: 2));
        await cubit.close();
      });

      test('a new effect starts from the default settings again', () async {
        final cubit = buildCubit()
          ..syncApplied([committed])
          ..startEditing(effectId: 'drops');
        expect(cubit.state.settingValues, isNotEmpty);

        cubit
          ..cancel()
          ..startEditing();

        expect(cubit.state.settingValues, isEmpty);
        await cubit.close();
      });

      test('other effects store none of the drops settings', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.tealOrange);
        custom.toParams().forEach(cubit.setSetting);

        expect(cubit.confirm().effects.single.custom!.params, {
          EditorVideoEffect.intensityParam:
              VideoEditorEffectsCubit.defaultIntensity,
        });
        await cubit.close();
      });

      test('shuffle picks a seed other than the current one', () async {
        final seeds = [9, 9, 4];
        final cubit =
            VideoEditorEffectsCubit(
                createId: () => 'new',
                createSeed: () => seeds.removeAt(0),
              )
              ..startEditing()
              ..selectType(EditorEffectType.drops);
        custom.toParams().forEach(cubit.setSetting);

        cubit.shuffle(DropsEffectSettings.seedParam);

        expect(
          DropsEffectSettings.fromParams(cubit.state.selectedSettings),
          custom.copyWith(seed: 4),
        );
        await cubit.close();
      });

      test(
        'shuffle changes nothing for a setting that does not shuffle',
        () async {
          final cubit =
              VideoEditorEffectsCubit(
                  createId: () => 'new',
                  createSeed: () => fail('no seed is drawn'),
                )
                ..startEditing()
                ..selectType(EditorEffectType.drops);

          cubit.shuffle(DropsEffectSettings.sizeParam);

          expect(cubit.state.settingValues, isEmpty);
          await cubit.close();
        },
      );
    });

    group('intros and outros', () {
      const videoEnd = Duration(seconds: 6);
      const editorState = VideoEditorEffectsState(timelineEnd: videoEnd);

      VideoEditorEffectsCubit editing({
        List<EditorVideoEffect> applied = const [],
        String? effectId,
      }) {
        final cubit = VideoEditorEffectsCubit(createId: () => 'new')
          ..emit(editorState.copyWith(applied: applied))
          ..startEditing(effectId: effectId);
        addTearDown(cubit.close);
        return cubit;
      }

      EditorVideoEffect introOutro(
        String id,
        EditorEffectType type, {
        double? intensity,
        Duration? startTime,
        Duration? endTime,
        EffectSettingValues settings = const {},
      }) => EditorVideoEffect.of(
        id: id,
        type: type,
        intensity: intensity ?? type.introOutroLook!.startingIntensity,
        startTime: startTime,
        endTime: endTime,
        settings: effectSettingValuesOf(type, settings),
      );

      test('learns where the video ends on the editor timeline from its '
          'clips', () {
        DivineVideoClip clip(String id, {ClipTransition? transition}) =>
            DivineVideoClip(
              id: id,
              video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
              duration: const Duration(seconds: 2),
              recordedAt: DateTime(2026),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
              transition: transition,
            );
        // The dissolve overlaps the clips, so the exported video ends half a
        // second before the editor timeline does.
        final cubit = buildCubit()
          ..syncBeatSource(
            sounds: const [],
            clips: [
              clip(
                'a',
                transition: const ClipTransition(
                  type: ClipTransitionType.dissolve,
                ),
              ),
              clip('b'),
            ],
          );
        addTearDown(cubit.close);

        expect(cubit.state.timelineEnd, const Duration(seconds: 4));
      });

      test("adds a new intro over the first second, at its look's starting "
          'structure', () {
        final cubit = editing()..selectType(EditorEffectType.introCircle);

        expect(
          cubit.state.intensity,
          IntroOutroLook.circle.startingIntensity,
        );
        expect(cubit.confirm().effects, [
          introOutro(
            'new',
            EditorEffectType.introCircle,
            startTime: Duration.zero,
            endTime: const Duration(seconds: 1),
          ),
        ]);
      });

      test('adds a new countdown over the first second and a half, half a '
          'second for each number, at its starting wear', () {
        final cubit = editing()..selectType(EditorEffectType.introCountdown);

        expect(
          cubit.state.intensity,
          IntroOutroLook.countdown.startingIntensity,
        );
        expect(cubit.confirm().effects, [
          introOutro(
            'new',
            EditorEffectType.introCountdown,
            startTime: Duration.zero,
            endTime: const Duration(milliseconds: 1500),
          ),
        ]);
      });

      test('stores the shape of a new circle, a circle unless another is '
          'picked, and keeps it switching between its intro and outro but '
          'for no other look', () {
        final cubit = editing()..selectType(EditorEffectType.introCircle);
        expect(cubit.state.selectedSettings, {
          EffectSettingKeys.iris: IrisShape.circle.index,
        });

        cubit
          ..setSetting(EffectSettingKeys.iris, IrisShape.heart.index)
          ..selectType(EditorEffectType.outroCircle);
        expect(cubit.state.selectedSettings, {
          EffectSettingKeys.iris: IrisShape.heart.index,
        });
        expect(
          cubit.state.selection!.custom!.params[EffectSettingKeys.iris],
          IrisShape.heart.index,
        );

        cubit.selectType(EditorEffectType.outroFade);
        expect(cubit.state.selectedSettings, isEmpty);
        cubit.selectType(EditorEffectType.outroCircle);
        expect(cubit.state.selectedSettings, {
          EffectSettingKeys.iris: IrisShape.circle.index,
        });
      });

      test('adds a new outro over the last second, open to the end', () {
        final cubit = editing(applied: const [vignette])
          ..selectType(EditorEffectType.outroFade);

        expect(cubit.confirm().effects, [
          vignette,
          introOutro(
            'new',
            EditorEffectType.outroFade,
            startTime: const Duration(seconds: 5),
          ),
        ]);
      });

      test('previews a picked intro where it goes, not over the whole '
          'video', () {
        final cubit = editing(applied: const [echo])
          ..selectType(EditorEffectType.introFocus);

        expect(cubit.state.previewCustomEffects, [
          echo.custom,
          introOutro(
            'picked',
            EditorEffectType.introFocus,
            startTime: Duration.zero,
            endTime: const Duration(seconds: 1),
          ).custom,
        ]);
      });

      test('keeps the structure switching between the intro and the outro '
          'of a look, starts any other look or effect fresh, and restores '
          'what one was left at', () {
        final cubit = editing()
          ..selectType(EditorEffectType.introCurtain)
          ..setIntensity(0.9)
          ..selectType(EditorEffectType.outroCurtain);
        expect(cubit.state.intensity, 0.9);

        cubit.selectType(EditorEffectType.outroFocus);
        expect(cubit.state.intensity, IntroOutroLook.focus.startingIntensity);

        cubit.selectType(EditorEffectType.snow);
        expect(cubit.state.intensity, VideoEditorEffectsCubit.defaultIntensity);

        cubit
          ..setIntensity(0.2)
          ..selectType(EditorEffectType.outroCinema);
        expect(cubit.state.intensity, IntroOutroLook.cinema.startingIntensity);

        cubit.selectType(const EditorEffectType.builtIn(VideoEffectType.vhs));
        expect(cubit.state.intensity, 0.2);

        cubit.selectType(EditorEffectType.introCurtain);
        expect(cubit.state.intensity, 0.9);
      });

      test('brings an edited intro or outro back to its own structure after '
          'trying other effects', () {
        final cubit =
            editing(
                applied: [
                  introOutro(
                    'outro',
                    EditorEffectType.outroFade,
                    intensity: 1,
                    startTime: const Duration(seconds: 5),
                  ),
                ],
                effectId: 'outro',
              )
              ..selectType(EditorEffectType.outroCircle)
              ..selectType(EditorEffectType.outroFade);

        expect(cubit.state.intensity, 1);
      });

      test('adds an intro at no intensity, which is a structure of its '
          'look, and keeps an edited one dialed down to it', () {
        final added = editing()
          ..selectType(EditorEffectType.introFade)
          ..setIntensity(0);
        expect(added.confirm().effects.single.intensity, 0);

        final edited = editing(
          applied: [
            introOutro(
              'outro',
              EditorEffectType.outroCircle,
              intensity: 0.8,
              startTime: const Duration(seconds: 5),
            ),
          ],
          effectId: 'outro',
        )..setIntensity(0);
        expect(edited.confirm().effects, [
          introOutro(
            'outro',
            EditorEffectType.outroCircle,
            intensity: 0,
            startTime: const Duration(seconds: 5),
          ),
        ]);
      });

      test('keeps the shape of an outro turned into an effect over the whole '
          'video on the frames it was set on, as it previews it', () {
        const mask = LayerShapeMask(
          shape: LayerShapeMaskShape.heart,
          keyframes: [
            LayerShapeMaskKeyframe(
              time: Duration(milliseconds: 500),
              center: Offset(0.75, 0.5),
            ),
          ],
        );
        final outro = introOutro(
          'outro',
          EditorEffectType.outroFade,
          startTime: const Duration(seconds: 5),
        ).withShapeMask(mask);
        final cubit = editing(applied: [outro], effectId: 'outro')
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.vhs));

        // Half a second into the outro at 5 s is 5.5 s into the whole video.
        const onFrames = Duration(milliseconds: 5500);
        expect(
          cubit.state.selection!.shapeMask!.keyframes.single.time,
          onFrames,
        );
        final edited = cubit.confirm().effects.single;
        expect(edited.startTime, isNull);
        expect(edited.shapeMask!.keyframes.single.time, onFrames);
      });

      test('keeps the trimmed window of an intro switched to another '
          'intro', () {
        final trimmed = introOutro(
          'intro',
          EditorEffectType.introFade,
          startTime: Duration.zero,
          endTime: const Duration(milliseconds: 2500),
        );
        final cubit = editing(applied: [trimmed], effectId: 'intro')
          ..selectType(EditorEffectType.introCinema);

        // The preview already shows it there, in the middle of its window.
        expect(
          cubit.state.introOutroPreviewPosition(playing: false),
          const Duration(milliseconds: 1250),
        );
        expect(cubit.confirm().effects, [
          introOutro(
            'intro',
            EditorEffectType.introCinema,
            startTime: Duration.zero,
            endTime: const Duration(milliseconds: 2500),
          ),
        ]);
      });

      test('gives an untrimmed intro switched to or from the countdown '
          "the picked look's own window, and a trimmed one its own", () {
        final fade = introOutro(
          'intro',
          EditorEffectType.introFade,
          startTime: Duration.zero,
          endTime: const Duration(seconds: 1),
        );
        final toCountdown = editing(applied: [fade], effectId: 'intro')
          ..selectType(EditorEffectType.introCountdown);
        // The preview already shows it there, in the middle of its window.
        expect(
          toCountdown.state.introOutroPreviewPosition(playing: false),
          const Duration(milliseconds: 750),
        );
        expect(
          toCountdown.confirm().effects.single.endTime,
          const Duration(milliseconds: 1500),
        );

        final countdown = introOutro(
          'intro',
          EditorEffectType.introCountdown,
          startTime: Duration.zero,
          endTime: const Duration(milliseconds: 1500),
        );
        final toFade = editing(applied: [countdown], effectId: 'intro')
          ..selectType(EditorEffectType.introFade);
        expect(
          toFade.confirm().effects.single.endTime,
          const Duration(seconds: 1),
        );

        final trimmed = introOutro(
          'intro',
          EditorEffectType.introFade,
          startTime: Duration.zero,
          endTime: const Duration(milliseconds: 1200),
        );
        final trimmedToCountdown = editing(
          applied: [trimmed],
          effectId: 'intro',
        )..selectType(EditorEffectType.introCountdown);
        expect(
          trimmedToCountdown.confirm().effects.single.endTime,
          const Duration(milliseconds: 1200),
        );
      });

      test('moves an intro switched to an outro to the end of the '
          'video', () {
        final intro = introOutro(
          'intro',
          EditorEffectType.introFade,
          startTime: Duration.zero,
          endTime: const Duration(seconds: 1),
        );
        final cubit = editing(applied: [intro], effectId: 'intro')
          ..selectType(EditorEffectType.outroFade);

        expect(cubit.confirm().effects, [
          introOutro(
            'intro',
            EditorEffectType.outroFade,
            startTime: const Duration(seconds: 5),
          ),
        ]);
      });

      test('places an effect over the whole video switched to an intro as '
          'a new intro, and an intro switched back over the whole video', () {
        final toIntro = editing(applied: const [echo], effectId: 'echo')
          ..selectType(EditorEffectType.introCurtain);
        expect(toIntro.confirm().effects.single.startTime, Duration.zero);
        expect(
          toIntro.state.applied.single.endTime,
          const Duration(seconds: 1),
        );

        final intro = introOutro(
          'intro',
          EditorEffectType.introCurtain,
          startTime: Duration.zero,
          endTime: const Duration(seconds: 1),
        );
        final toWhole = editing(applied: [intro], effectId: 'intro')
          ..selectType(EditorEffectType.snow);
        final whole = toWhole.confirm().effects.single;
        expect(whole.type, EditorEffectType.snow);
        expect(whole.startTime, isNull);
        expect(whole.endTime, isNull);
      });

      group('introOutroPreviewPosition', () {
        test('is the start of a picked intro while the video plays', () {
          final cubit = editing()..selectType(EditorEffectType.introFade);

          expect(
            cubit.state.introOutroPreviewPosition(playing: true),
            Duration.zero,
          );
        });

        test('is a second before a picked outro while the video plays', () {
          final cubit = editing()..selectType(EditorEffectType.outroFade);

          expect(
            cubit.state.introOutroPreviewPosition(playing: true),
            const Duration(seconds: 4),
          );
        });

        test('is the middle of its window while the video is paused', () {
          final cubit = editing()..selectType(EditorEffectType.outroCircle);

          expect(
            cubit.state.introOutroPreviewPosition(playing: false),
            const Duration(milliseconds: 5500),
          );
        });

        test('is null for an effect over the whole video, or none', () {
          final cubit = editing();
          expect(cubit.state.introOutroPreviewPosition(playing: true), isNull);

          cubit.selectType(EditorEffectType.snow);
          expect(cubit.state.introOutroPreviewPosition(playing: true), isNull);
        });
      });
    });

    group('following the sound', () {
      final glow = EditorVideoEffect.of(
        id: 'glow',
        type: EditorEffectType.tealOrange,
        intensity: 0.5,
        soundBand: EffectSoundBand.mids,
      );

      test('setSoundBand makes the picked effect follow a part of the sound, '
          'which confirm commits', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.tealOrange)
          ..setSoundBand(EffectSoundBand.bass);

        expect(cubit.state.selection?.soundBand, EffectSoundBand.bass);
        expect(cubit.state.hasSettings, isTrue);
        expect(cubit.confirm().effects.single.soundBand, EffectSoundBand.bass);
        await cubit.close();
      });

      test('startEditing restores the part a committed effect follows, and '
          'an untouched one is committed as it was', () async {
        final cubit = buildCubit()
          ..syncApplied([glow])
          ..startEditing(effectId: glow.id);

        expect(cubit.state.soundBand, EffectSoundBand.mids);
        expect(cubit.confirm().effects, [glow]);

        cubit
          ..startEditing()
          ..selectType(EditorEffectType.tealOrange);
        expect(cubit.state.soundBand, isNull);
        await cubit.close();
      });

      test('commits an effect turned back to its intensity', () async {
        final cubit = buildCubit()
          ..syncApplied([glow])
          ..startEditing(effectId: glow.id)
          ..setSoundBand(null);

        expect(cubit.confirm().effects.single.soundBand, isNull);
        await cubit.close();
      });

      test('keeps the part when another effect that can follow it is '
          'picked, and ignores it for one that cannot', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.tealOrange)
          ..setSoundBand(EffectSoundBand.highs)
          ..selectType(EditorEffectType.shockwave);
        expect(cubit.state.selection?.soundBand, EffectSoundBand.highs);

        cubit.selectType(EditorEffectType.introFade);
        expect(cubit.state.selection?.soundBand, isNull);
        expect(cubit.state.needsSoundLevels, isFalse);
        await cubit.close();
      });

      test('needs the sound read while a committed or picked effect follows '
          'it', () async {
        final cubit = buildCubit()
          ..startEditing()
          ..selectType(EditorEffectType.tealOrange);
        expect(cubit.state.needsSoundLevels, isFalse);

        cubit.setSoundBand(EffectSoundBand.whole);
        expect(cubit.state.needsSoundLevels, isTrue);

        cubit.cancel();
        expect(cubit.state.needsSoundLevels, isFalse);

        cubit.syncApplied([glow]);
        expect(cubit.state.needsSoundLevels, isTrue);
        await cubit.close();
      });
    });

    group('styles', () {
      const videoEnd = Duration(seconds: 3);
      final outro = EditorVideoEffect.of(
        id: 'outro',
        type: EditorEffectType.outroFade,
        intensity: 1,
        startTime: const Duration(seconds: 5),
      );

      VideoEditorEffectsCubit buildNumbered() {
        var next = 0;
        final cubit = VideoEditorEffectsCubit(createId: () => 'style-${++next}')
          ..emit(
            const VideoEditorEffectsState(
              timelineEnd: videoEnd,
              applied: [vignette, vhs],
            ),
          );
        addTearDown(cubit.close);
        return cubit;
      }

      test('lifts the committed effects off with where the video ends', () {
        final cubit = buildNumbered();

        expect(
          cubit.state.appliedStyle,
          const EffectStyle(effects: [vignette, vhs], videoEnd: videoEnd),
        );
      });

      test('leaves a switched-off effect out of the style to save', () {
        final cubit = buildNumbered()
          ..startEditing()
          ..toggleApplied(vhs.type);
        expect(
          cubit.state.appliedStyle,
          const EffectStyle(effects: [vignette], videoEnd: videoEnd),
        );

        cubit.toggleApplied(vignette.type);
        expect(cubit.state.appliedStyle.isEmpty, isTrue);
      });

      test('replaces every committed effect with the style placed on this '
          'video', () {
        final cubit = buildNumbered();

        final effects = cubit.applyStyle(
          EffectStyle(effects: [outro], videoEnd: const Duration(seconds: 6)),
        );

        expect(effects.map((e) => e.id), ['style-1']);
        expect(effects.single.startTime, const Duration(seconds: 2));
        expect(cubit.state.applied, effects);
      });

      test('closes the editor and drops the picked effect', () {
        final cubit = buildNumbered()
          ..startEditing()
          ..selectType(const EditorEffectType.builtIn(VideoEffectType.glitch));
        expect(cubit.state.isEditing, isTrue);

        final effects = cubit.applyStyle(
          const EffectStyle(effects: [vhs], videoEnd: Duration(seconds: 6)),
        );

        expect(cubit.state.isEditing, isFalse);
        expect(effects.map((e) => e.type), [vhs.type]);
        expect(cubit.state.previewEffects, effects);
      });
    });
  });
}
