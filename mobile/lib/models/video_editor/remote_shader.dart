// ABOUTME: A shader effect Divine publishes without an app release (#12856), as
// ABOUTME: an effect on the timeline stores it and as the renderers draw it.

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show CustomVideoEffect;

/// The id the native `ShaderFileVideoEffect` draws every loaded shader effect
/// under, on Android, iOS and macOS, from the file [shaderPathParam] names.
///
/// Only [shaderFileEffect] makes one. A stored effect with this id is none the
/// app wrote, so it is neither read nor drawn.
const shaderFileRendererId = 'divine.shaderFile';

/// The param [shaderFileRendererId] reads the path of its shader text from. A
/// draft never stores it: the path changes with app updates on iOS.
const shaderPathParam = 'shaderPath';

/// The param [shaderFileRendererId] reads the effect's settings from, as its
/// shader reads them.
const shaderInputsParam = 'shaderInputs';

/// Whether [id] is a loaded shader effect's, as a draft stores it. It tells
/// without the catalog, so a draft opens offline.
bool isRemoteShaderId(String? id) =>
    id != null && id.startsWith(CatalogShader.idPrefix);

/// The shader text the app draws with on this platform.
CatalogFile get platformShaderFile =>
    defaultTargetPlatform == TargetPlatform.android
    ? CatalogFile.glsl
    : CatalogFile.metal;

/// One version of a loaded shader effect, as the editor shows it. An effect on
/// the timeline keeps the one it was made with, until it is picked again.
@immutable
class RemoteShader extends Equatable {
  const RemoteShader._(
    this.spec, {
    required this.category,
    required this.settings,
  });

  /// [spec] as the editor shows it, or `null` when it asks for something this
  /// build does not have, such as a setting with a new name.
  static RemoteShader? of(ShaderSpec spec) {
    final category = EditorEffectCategory.values.asNameMap()[spec.category];
    if (category == null || _nativeOnly.contains(category)) return null;
    final settings = <EffectSetting>[];
    for (final setting in spec.settings) {
      final shown = _settingOf(setting);
      if (shown == null) return null;
      settings.add(shown);
    }
    return RemoteShader._(
      spec,
      category: category,
      settings: List.unmodifiable(settings),
    );
  }

  /// Reads the version [effect] shows, or `null` when it is no loaded shader
  /// effect or does not say what it is.
  static RemoteShader? ofEffect(CustomVideoEffect effect) {
    if (!isRemoteShaderId(effect.id) && effect.id != shaderFileRendererId) {
      return null;
    }
    final stored = effect.params[param];
    if (stored is! Map) return null;
    return (_read[stored] ??= _Read(
      switch (ShaderSpec.fromJson(stored)) {
        final spec? => of(spec),
        null => null,
      },
    )).shader;
  }

  /// What was read of each stored map, which the editor asks for again with
  /// every frame it builds.
  static final Expando<_Read> _read = Expando();

  /// The param an effect stores its version under.
  static const param = 'shader';

  /// The categories whose effects need code of their own.
  static const Set<EditorEffectCategory> _nativeOnly = {
    EditorEffectCategory.time,
    EditorEffectCategory.intro,
    EditorEffectCategory.outro,
  };

  /// What the catalog says about this version.
  final ShaderSpec spec;

  /// The category the effects picker lists it under.
  final EditorEffectCategory category;

  /// What the user can change beyond its intensity.
  final List<EffectSetting> settings;

  /// The hash of the shader text this platform draws it with.
  String get textHash => switch (platformShaderFile) {
    CatalogFile.glsl => spec.glslHash,
    _ => spec.metalHash,
  };

  /// What an effect stores next to its intensity and settings, so it opens and
  /// exports without the catalog.
  Map<String, Object> get params => {param: spec.toJson()};

  /// The effect's settings in [params] as its shader reads them.
  List<Map<String, Object>> inputsOf(Map<String, Object?> params) => [
    for (final (index, input) in spec.settings.indexed)
      if (!input.placesCenter)
        {
          'name': input.inputName,
          'values': input.inputValuesOf(
            switch (settings[index].read(params[input.key])) {
              final num number => number,
              final Object other => other == true ? 1 : 0,
            },
          ),
        },
  ];

  @override
  List<Object?> get props => [spec];
}

class _Read {
  const _Read(this.shader);

  final RemoteShader? shader;
}

EffectSetting? _settingOf(ShaderSetting setting) {
  final label = EffectSettingLabel.values.asNameMap()[setting.label];
  final group = EffectSettingGroup.values.asNameMap()[setting.group];
  if (label == null || group == null) return null;
  switch (setting.type) {
    case ShaderSettingType.slider:
      final unit = EffectSliderUnit.values
          .asNameMap()[setting.unit ?? EffectSliderUnit.share.name];
      // A length of time is stored in another unit than it is shown in.
      if (unit == null || unit == EffectSliderUnit.seconds) return null;
      return EffectSliderSetting(
        key: setting.key,
        label: label,
        group: group,
        unit: unit,
        defaultValue: setting.defaultValue.toDouble(),
        min: setting.min.toDouble(),
        max: setting.max.toDouble(),
      );
    case ShaderSettingType.color:
      return EffectColorSetting(
        key: setting.key,
        label: label,
        group: group,
        defaultColor: setting.defaultValue.toInt(),
      );
    case ShaderSettingType.toggle:
      return EffectToggleSetting(
        key: setting.key,
        label: label,
        group: group,
        defaultValue: setting.defaultValue != 0,
      );
    case ShaderSettingType.shuffle:
      return EffectShuffleSetting(
        key: setting.key,
        label: label,
        group: group,
      );
  }
}

/// The versions of the loaded shader effects among [effects], each once.
Set<RemoteShader> remoteShadersOf(Iterable<CustomVideoEffect> effects) => {
  for (final effect in effects) ?RemoteShader.ofEffect(effect),
};

/// The ids of the [effects] nothing draws any more, as [catalog] says: the
/// looks and shader effects it blocks, those with the shader text of a blocked
/// one, and every shader effect where they are switched off.
Set<String> blockedEffectsAmong(
  Iterable<CustomVideoEffect> effects,
  EffectCatalog? catalog,
) => {
  if (catalog != null)
    for (final effect in effects)
      if (catalog.isBlocked(effect.id) ||
          catalog.isTextBlocked(RemoteShader.ofEffect(effect)?.textHash))
        effect.id,
};

/// [effects] as the renderers draw them: a loaded shader effect under
/// [shaderFileRendererId] with the path of its shader text, from [paths].
///
/// One without a path is left out, and so are the [blocked] ones, by id, and
/// any that comes with [shaderFileRendererId] already.
List<CustomVideoEffect> withShaderFiles(
  Iterable<CustomVideoEffect> effects, {
  required Map<RemoteShader, String> paths,
  Set<String> blocked = const {},
}) => [
  for (final effect in withoutRendererShaders(effects))
    if (!isRemoteShaderId(effect.id))
      effect
    else if (!blocked.contains(effect.id))
      if (RemoteShader.ofEffect(effect) case final shader?)
        if (paths[shader] case final path?)
          shaderFileEffect(shader, effect, path: path),
];

/// The [effects] that do not come with [shaderFileRendererId].
List<CustomVideoEffect> withoutRendererShaders(
  Iterable<CustomVideoEffect> effects,
) => [
  for (final effect in effects)
    if (effect.id != shaderFileRendererId) effect,
];

/// [effect], which shows [shader], as the renderers draw it from the shader
/// text at [path].
CustomVideoEffect shaderFileEffect(
  RemoteShader shader,
  CustomVideoEffect effect, {
  required String path,
}) => CustomVideoEffect(
  id: shaderFileRendererId,
  params: {
    ...effect.params,
    shaderPathParam: path,
    shaderInputsParam: shader.inputsOf(effect.params),
  },
  startTime: effect.startTime,
  endTime: effect.endTime,
  shapeMask: effect.shapeMask,
);
