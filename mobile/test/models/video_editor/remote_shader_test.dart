import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/fake_effect_catalog.dart';

void main() {
  const snow = CustomVideoEffect(id: snowVideoEffectId);

  ShaderSetting setting({
    ShaderSettingType type = ShaderSettingType.slider,
    String key = 'size',
    String label = 'size',
    String? group = 'look',
    String? unit,
    num defaultValue = 0.5,
  }) => ShaderSetting(
    type: type,
    key: key,
    label: label,
    group: group,
    unit: unit,
    defaultValue: defaultValue,
  );

  group(RemoteShader, () {
    test('shows each kind of setting as the panel does', () {
      final shader = RemoteShader.of(
        shaderSpec(
          settings: [
            setting(unit: 'degrees'),
            setting(
              type: ShaderSettingType.color,
              key: 'tint',
              label: 'color',
              defaultValue: 0xff00ff00,
            ),
            setting(
              type: ShaderSettingType.toggle,
              key: 'edges',
              label: 'outline',
              defaultValue: 1,
            ),
            setting(
              type: ShaderSettingType.shuffle,
              key: 'seed',
              label: 'shuffle',
              defaultValue: 0,
            ),
          ],
        ),
      )!;

      expect(shader.category, EditorEffectCategory.art);
      final [size, tint, edges, seed] = shader.settings;
      expect(
        size,
        isA<EffectSliderSetting>()
            .having((s) => s.unit, 'unit', EffectSliderUnit.degrees)
            .having((s) => s.defaultValue, 'defaultValue', 0.5),
      );
      expect(
        tint,
        isA<EffectColorSetting>().having(
          (s) => s.defaultColor,
          'defaultColor',
          0xff00ff00,
        ),
      );
      expect(
        edges,
        isA<EffectToggleSetting>().having(
          (s) => s.defaultValue,
          'defaultValue',
          isTrue,
        ),
      );
      expect(seed, isA<EffectShuffleSetting>());
    });

    test('is none when it asks for something this build does not have', () {
      expect(RemoteShader.of(shaderSpec()), isNotNull);
      for (final category in ['fromTheFuture', 'time', 'intro', 'outro']) {
        expect(
          RemoteShader.of(shaderSpec(category: category)),
          isNull,
          reason: category,
        );
      }
      for (final unknown in [
        setting(label: 'fromTheFuture'),
        setting(group: 'fromTheFuture'),
        setting(group: null),
        setting(unit: 'fromTheFuture'),
        // Stored in microseconds, which the shader would read.
        setting(unit: 'seconds'),
      ]) {
        expect(
          RemoteShader.of(shaderSpec(settings: [unknown])),
          isNull,
          reason: '$unknown',
        );
      }
    });

    test('never shares a param with something else an effect stores', () {
      expect(
        ShaderSetting.reservedKeys,
        containsAll([
          EditorVideoEffect.intensityParam,
          EditorVideoEffect.onBeatParam,
          EditorVideoEffect.beatsParam,
          EditorVideoEffect.periodParam,
          EditorVideoEffect.stampParam,
          EditorVideoEffect.durationParam,
          EditorVideoEffect.strikesParam,
          EditorVideoEffect.boltsParam,
          EditorVideoEffect.soundBandParam,
          EditorVideoEffect.soundLevelsParam,
          EditorVideoEffect.soundLevelStepParam,
          EditorVideoEffect.fadeInParam,
          EditorVideoEffect.fadeOutParam,
          EditorVideoEffect.centerPathParam,
          EditorVideoEffect.renderedCenterPathParam,
          EditorVideoEffect.centerPathStepParam,
          RemoteShader.param,
          shaderPathParam,
          shaderInputsParam,
        ]),
      );
    });

    test('draws with the text of the platform', () {
      final shader = RemoteShader.of(shaderSpec())!;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(
        (platformShaderFile, shader.textHash),
        (
          CatalogFile.glsl,
          'c' * 64,
        ),
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(
        (platformShaderFile, shader.textHash),
        (
          CatalogFile.metal,
          'd' * 64,
        ),
      );
    });
  });

  group('a shader effect on the timeline', () {
    test('opens again without the catalog, settings included', () {
      final effect = shaderEffect(
        intensity: 0.4,
        settings: {'size': 0.8, 'tint': 0xff0000ff},
      );

      final opened = EditorVideoEffect.fromMap(
        effect.toMap(),
        fallbackId: 'other',
      );

      expect(opened, effect);
      expect(opened.type.remoteShader, RemoteShader.of(shaderSpec()));
      expect(effectSettingsOf(opened.type), hasLength(2));
      expect(opened.custom!.params['size'], 0.8);
    });

    test('is none this build can read without what it is', () {
      final map = shaderEffect().toMap();
      (map['custom'] as Map)['params'] = {'intensity': 1.0};

      expect(
        () => EditorVideoEffect.fromMap(map, fallbackId: 'a'),
        throwsArgumentError,
      );
    });

    test('is not read under the id only the renderers use', () {
      final map = shaderEffect().toMap();
      (map['custom'] as Map)['id'] = shaderFileRendererId;

      expect(
        () => EditorVideoEffect.fromMap(map, fallbackId: 'a'),
        throwsArgumentError,
      );
    });

    test('is a type by its id, whatever version it shows', () {
      final first = shaderEffect().type;
      final second = shaderEffect(spec: shaderSpec(version: 2)).type;

      expect(first, second);
      expect(first.remoteShader, isNot(second.remoteShader));
      expect(EditorEffectType.byName(honeycombId), first);
    });

    test('fades, but neither hits on the beat nor follows the sound', () {
      final type = shaderEffect().type;

      expect(type.canFade, isTrue);
      expect(type.supportsOnBeat, isFalse);
      expect(type.canFollowSound, isFalse);
      expect(type.canFollowObject, isFalse);
    });

    test('can follow an object once its center can be moved', () {
      final spec = shaderSpec(
        settings: [
          setting(key: 'centerX', label: 'horizontal'),
          setting(key: 'centerY', label: 'vertical'),
        ],
      );

      expect(shaderEffect(spec: spec).type.canFollowObject, isTrue);
    });

    test('needs the flashing lights warning when it says it flashes', () {
      final flashing = shaderEffect(spec: shaderSpec(flashes: true));

      expect(flashing.type.isFlashing, isTrue);
      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: [flashing.custom!],
        ),
        {ContentLabel.flashingLights},
      );
      expect(shaderEffect().type.isFlashing, isFalse);
      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: [shaderEffect().custom!],
        ),
        isEmpty,
      );
    });
  });

  group('withShaderFiles', () {
    test('hands the renderer the text and the settings as it reads them', () {
      final effect = shaderEffect(settings: {'size': 0.8, 'tint': 0xffff0000});
      final shader = effect.type.remoteShader!;

      final drawn = withShaderFiles(
        [snow, effect.custom!],
        paths: {shader: '/looks/honeycomb.glsl'},
      );

      expect(drawn.first, snow);
      expect(drawn.last.id, shaderFileRendererId);
      expect(drawn.last.params[shaderPathParam], '/looks/honeycomb.glsl');
      expect(drawn.last.params[shaderInputsParam], [
        {
          'name': 'pSize',
          'values': [0.8],
        },
        {
          'name': 'pTint',
          'values': [1.0, 0.0, 0.0],
        },
      ]);
      expect(EditorEffectType.ofCustom(drawn.last)?.remoteShader, shader);
    });

    test('hands a toggle over as 1 or 0, and the center on its own', () {
      final spec = shaderSpec(
        settings: [
          setting(key: 'centerX', label: 'horizontal'),
          setting(
            type: ShaderSettingType.toggle,
            key: 'edges',
            label: 'outline',
            defaultValue: 1,
          ),
        ],
      );
      List<Object?> valuesWith(EffectSettingValues settings) {
        final effect = shaderEffect(spec: spec, settings: settings);
        return effect.type.remoteShader!.inputsOf(effect.custom!.params);
      }

      expect(valuesWith({'edges': true}), [
        {
          'name': 'pEdges',
          'values': [1.0],
        },
      ]);
      expect(valuesWith({'edges': false}), [
        {
          'name': 'pEdges',
          'values': [0.0],
        },
      ]);
    });

    test('leaves out one that is blocked or has no text', () {
      final effect = shaderEffect();
      final paths = {effect.type.remoteShader!: '/looks/honeycomb.glsl'};

      expect(withShaderFiles([snow, effect.custom!], paths: const {}), [snow]);
      expect(
        withShaderFiles(
          [snow, effect.custom!],
          paths: paths,
          blocked: {honeycombId},
        ),
        [snow],
      );
    });
  });

  group('withoutRendererShaders', () {
    test('and withShaderFiles leave out one that was not made here', () {
      final effect = shaderEffect();
      final shader = effect.type.remoteShader!;
      final foreign = shaderFileEffect(shader, effect.custom!, path: '/other');

      expect(withoutRendererShaders([foreign, snow]), [snow]);
      expect(
        withShaderFiles([foreign, snow], paths: {shader: '/looks/a.glsl'}),
        [snow],
      );
    });
  });

  group('blockedEffectsAmong', () {
    test('names one with the text of a withdrawn one under another id', () {
      final renamed = shaderEffect(shaderId: 'divine.remoteShader.other');
      final catalog = EffectCatalog(
        revision: 1,
        looks: const [],
        shaders: [catalogShader(state: CatalogEntryState.blocked)],
      );

      expect(blockedEffectsAmong([snow, renamed.custom!], catalog), {
        'divine.remoteShader.other',
      });
    });

    test('names the withdrawn ones, and every one where they are off', () {
      final effects = [snow, shaderEffect().custom!];

      expect(blockedEffectsAmong(effects, null), isEmpty);
      expect(
        blockedEffectsAmong(
          effects,
          EffectCatalog(
            revision: 1,
            looks: const [],
            shaders: [catalogShader()],
          ),
        ),
        isEmpty,
      );
      for (final catalog in [
        EffectCatalog(
          revision: 1,
          looks: const [],
          shaders: [catalogShader(state: CatalogEntryState.blocked)],
        ),
        const EffectCatalog(revision: 1, looks: [], areShadersOff: true),
      ]) {
        expect(blockedEffectsAmong(effects, catalog), {honeycombId});
      }
    });
  });
}
