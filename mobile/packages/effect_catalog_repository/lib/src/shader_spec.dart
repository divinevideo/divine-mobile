import 'package:effect_catalog_repository/src/catalog_file.dart';
import 'package:equatable/equatable.dart';

/// How a setting of a shader effect is changed and handed to the shader.
enum ShaderSettingType {
  /// A number between two others.
  slider,

  /// A color, as an ARGB integer.
  color,

  /// On or off.
  toggle,

  /// A button for a new random arrangement.
  shuffle,
}

/// One setting of a shader effect beyond its intensity.
///
/// The app knows what [label], [group] and [unit] name; a shader effect with
/// one it does not know is for a newer build.
class ShaderSetting extends Equatable {
  /// Creates a setting.
  const ShaderSetting({
    required this.type,
    required this.key,
    required this.label,
    required this.defaultValue,
    this.group,
    this.unit,
    this.min = 0,
    this.max = 1,
  });

  /// Reads a setting written by [toJson], or `null` when [json] is none this
  /// build can show.
  static ShaderSetting? fromJson(Object? json) {
    if (json case {
      'type': final String typeName,
      'key': final String key,
      'label': final String label,
    } when _keyPattern.hasMatch(key) && !reservedKeys.contains(key)) {
      final type = ShaderSettingType.values.asNameMap()[typeName];
      final group = json['group'];
      final unit = json['unit'];
      final min = json['min'] ?? 0;
      final max = json['max'] ?? 1;
      final value = json['default'];
      final defaultValue = switch (type) {
        ShaderSettingType.toggle when value is bool => value ? 1 : 0,
        ShaderSettingType.color when value is int => value,
        ShaderSettingType.shuffle => 0,
        ShaderSettingType.slider when value is num => value,
        _ => null,
      };
      if (type == null ||
          defaultValue == null ||
          group is! String? ||
          unit is! String? ||
          min is! num ||
          max is! num) {
        return null;
      }
      if (type == ShaderSettingType.slider &&
          !(min < max && defaultValue >= min && defaultValue <= max)) {
        return null;
      }
      final setting = ShaderSetting(
        type: type,
        key: key,
        label: label,
        group: group,
        unit: unit,
        defaultValue: defaultValue,
        min: min,
        max: max,
      );
      return setting.placesCenter && type != ShaderSettingType.slider
          ? null
          : setting;
    }
    return null;
  }

  /// The keys no setting may have: the app stores something else of an effect
  /// under them, or hands it to the renderers.
  static const reservedKeys = {
    'intensity',
    'onBeat',
    'beatsUs',
    'periodUs',
    'stamp',
    'durationUs',
    'strikesUs',
    'bolts',
    'followSound',
    'soundLevels',
    'soundLevelStepUs',
    'fadeInUs',
    'fadeOutUs',
    'centerTrack',
    'centerPath',
    'centerPathStepUs',
    'shader',
    'shaderPath',
    'shaderInputs',
  };

  /// How it is changed.
  final ShaderSettingType type;

  /// The param the effect stores it under; see [inputName].
  final String key;

  /// What it is called, by the name of one of the app's setting labels.
  final String label;

  /// The card of the settings panel it shows in, by name.
  final String? group;

  /// How a slider's number is written, by name.
  final String? unit;

  /// What a new effect starts with; 1 or 0 for a toggle.
  final num defaultValue;

  /// The lowest number of a slider.
  final num min;

  /// The highest number of a slider.
  final num max;

  /// Whether it says where the effect sits. The shader reads that as
  /// `uCenter`, which can also follow an object, instead of as an input.
  bool get placesCenter => key == 'centerX' || key == 'centerY';

  /// The name the shader reads it under: `size` as `pSize`.
  String get inputName => 'p${key[0].toUpperCase()}${key.substring(1)}';

  /// What the shader reads for [value]: the number itself, or the red, green
  /// and blue of a color, from 0 to 1.
  List<double> inputValuesOf(num value) => type == ShaderSettingType.color
      ? [
          for (final shift in const [16, 8, 0])
            ((value.toInt() >> shift) & 0xff) / 255,
        ]
      : [value.toDouble()];

  /// What [fromJson] reads.
  Map<String, Object?> toJson() => {
    'type': type.name,
    'key': key,
    'label': label,
    'group': ?group,
    'unit': ?unit,
    if (type == ShaderSettingType.toggle)
      'default': defaultValue != 0
    else if (type != ShaderSettingType.shuffle)
      'default': defaultValue,
    if (type == ShaderSettingType.slider) ...{'min': min, 'max': max},
  };

  @override
  List<Object?> get props => [
    type,
    key,
    label,
    group,
    unit,
    defaultValue,
    min,
    max,
  ];
}

/// One version of a shader effect: its two shader texts and what the app has
/// to know to offer and draw it. A draft keeps it, so it opens and exports
/// without the catalog.
class ShaderSpec extends Equatable {
  /// Creates a version of a shader effect.
  const ShaderSpec({
    required this.version,
    required this.category,
    required this.flashes,
    required this.glslHash,
    required this.metalHash,
    this.settings = const [],
  });

  /// Reads what [toJson] wrote or the catalog publishes, or `null` when
  /// [json] is no shader effect this build can draw.
  static ShaderSpec? fromJson(Object? json) {
    if (json case {
      'version': final int version,
      'category': final String category,
      'flashes': final bool flashes,
      'glsl': {'sha256': final String glslHash},
      'metal': {'sha256': final String metalHash},
    } when isCatalogFileHash(glslHash) && isCatalogFileHash(metalHash)) {
      final written = json['settings'] ?? const <Object?>[];
      if (written is! List || written.length > maxSettings) return null;
      final settings = [
        for (final setting in written) ?ShaderSetting.fromJson(setting),
      ];
      // The shader reads every one of them, so one that is left out would
      // draw something else than what was checked.
      if (settings.length != written.length ||
          {for (final setting in settings) setting.key}.length !=
              settings.length) {
        return null;
      }
      return ShaderSpec(
        version: version,
        category: category,
        flashes: flashes,
        glslHash: glslHash,
        metalHash: metalHash,
        settings: List.unmodifiable(settings),
      );
    }
    return null;
  }

  /// The most settings an effect may have.
  static const maxSettings = 16;

  /// Goes up when the effect changes visually.
  final int version;

  /// The category of the effects picker it shows under, by name.
  final String category;

  /// Whether its light flashes, so a post with it needs a warning.
  final bool flashes;

  /// The SHA-256 hash of the shader text Android draws it with.
  final String glslHash;

  /// The SHA-256 hash of the shader text iOS and macOS draw it with.
  final String metalHash;

  /// What the user can change beyond its intensity, in panel order.
  final List<ShaderSetting> settings;

  /// The settings the shader reads by name, in the order the renderers hand
  /// them over.
  Iterable<ShaderSetting> get inputs =>
      settings.where((setting) => !setting.placesCenter);

  /// What [fromJson] reads.
  Map<String, Object?> toJson() => {
    'version': version,
    'category': category,
    'flashes': flashes,
    'glsl': {'sha256': glslHash},
    'metal': {'sha256': metalHash},
    if (settings.isNotEmpty)
      'settings': [for (final setting in settings) setting.toJson()],
  };

  @override
  List<Object?> get props => [
    version,
    category,
    flashes,
    glslHash,
    metalHash,
    settings,
  ];
}

/// The key becomes part of a name in the shader text.
final _keyPattern = RegExp(r'^[a-z][A-Za-z0-9]{0,30}$');
