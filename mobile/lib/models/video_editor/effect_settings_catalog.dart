// ABOUTME: Which settings each video effect has beyond its intensity, with
// ABOUTME: their ranges and defaults, as the native renderers read them.

import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/drops_effect_settings.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/hit_timing_settings.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show VideoEffectParams, VideoEffectType;

/// The param names of the effect settings that no settings class of their
/// own names, as the native renderers read them.
abstract final class EffectSettingKeys {
  /// Where an effect sits, as a share of the frame's width from its left
  /// edge and of its height from its top edge.
  static const centerX = 'centerX';
  static const centerY = 'centerY';

  /// How far a hit spreads: at 1 a ring passes the farthest corner, and a
  /// subwoofer's cone is half the shorter side wide. For the speed lines, how
  /// far in from the edge the longest of them reach, as a share of the way to
  /// their centre. For the aurora, how far down its front curtain hangs, as a
  /// share of the height from the top. For the firelight, how far up its glow
  /// rises, as a share of the height. For the pixel stretch, how much of the
  /// frame its streaks cover, as a share of the frame along them. For the
  /// confetti cannon, how far it shoots, as a share of the default.
  static const reach = 'reach';

  /// How strongly and how far the black light's glow spreads around what
  /// fluoresces, as a share of the default: 0 leaves no glow.
  static const glow = 'glow';

  /// How hard a hit rattles the picture, how far it punches in and how far
  /// the shockwave splits the colours: 1 is the effect's own, 0 leaves it
  /// out and 2 doubles it.
  static const shake = 'shake';
  static const punch = 'punch';
  static const fringe = 'fringe';

  /// An effect's colour, as an ARGB integer.
  static const color = 'color';

  /// How large an effect is, as a share of its default size.
  static const size = 'size';

  /// How fast an effect moves, as a share of its default pace.
  static const speed = 'speed';

  /// Which way an effect turns, zooms or blows: 1 its default way, -1 the
  /// other. For the pixel sort and the pixel stretch, which way their streaks
  /// run: 0 down, 1 up, 2 right, 3 left.
  static const direction = 'direction';

  /// How many whole turns the tiny planet spins through over its window: 0
  /// holds it still.
  static const spin = 'spin';

  /// Where tilt-shift's sharp band lies, as a share of the frame.
  static const focus = 'focus';

  /// How wide a band or the ribs are, as a share of the default.
  static const width = 'width';

  /// Whether tilt-shift's band lies across (0) or upright (1).
  static const orientation = 'orientation';

  /// How far apart the ripple's rings are, as a share of the default.
  static const spacing = 'spacing';

  /// How far an effect turns, in degrees: the fluted glass's ribs from
  /// upright, the window light's slats from level.
  static const angle = 'angle';

  /// How far the light leak's colours turn around the colour wheel, in
  /// degrees.
  static const hue = 'hue';

  /// How far rays or streaks reach, as a share of the default.
  static const length = 'length';

  /// How easily an effect reacts, 0 to 1, 0.5 by default.
  static const sensitivity = 'sensitivity';

  /// Where along the frame an effect lies, 0 to 1.
  static const position = 'position';

  /// How many of something an effect draws.
  static const count = 'count';

  /// How hard the wind blows particles sideways: -1 to the left, 1 to the
  /// right.
  static const wind = 'wind';

  /// How dark or wide an effect's outlines are, as a share of the default.
  static const outline = 'outline';

  /// How deep the emboss presses the picture into its plate, as a share of
  /// the default: 0 leaves the plate flat.
  static const depth = 'depth';

  /// How many shades or bands an effect uses.
  static const levels = 'levels';

  /// How far an effect's layers of colour part, as a share of the default.
  static const offset = 'offset';

  /// An effect's second colour, as an ARGB integer.
  static const color2 = 'color2';

  /// 1 for an effect drawn in one colour, 0 in the picture's own.
  static const single = 'single';

  /// How close together an effect's lines lie, as a share of the default.
  static const density = 'density';

  /// How much grain an effect adds, as a share of the default.
  static const grain = 'grain';

  /// How far the frosted glass scatters the picture, as a share of the
  /// default.
  static const frost = 'frost';

  /// How many copies the pop art lines up along each side.
  static const grid = 'grid';

  /// How many sheets the paper cut stacks.
  static const layers = 'layers';

  /// How long the paper cut's shadows are, as a share of the default.
  static const shadow = 'shadow';

  /// How far back the earlier frames an effect shows lie, as a share of the
  /// default.
  static const delay = 'delay';

  /// Whether the camcorder shows its blinking REC.
  static const rec = 'rec';

  /// Whether the camcorder shows its date stamp, or the security cam its
  /// timestamp.
  static const stamp = 'stamp';

  /// The day the camcorder's date stamp or the security cam's timestamp
  /// shows, as `yyyymmdd`.
  static const date = 'date';

  /// How the camcorder's date stamp or the security cam's timestamp writes
  /// its day, as the index of a [DateStampLayout].
  static const dateFormat = 'dateFormat';

  /// The time of day the security cam's clock starts at, in whole seconds
  /// since midnight.
  static const time = 'time';

  /// How green the security cam's picture turns, 0 (grey) to 1.
  static const tint = 'tint';

  /// How strongly the gaps between the handheld screen's pixels show, as a
  /// share of the default.
  static const pixelGrid = 'pixelGrid';

  /// How far around the colour wheel, in degrees to either side, a colour
  /// still counts as the colour splash's own and keeps its colour.
  static const range = 'range';

  /// How many degrees beyond its range the colour splash's colour fades into
  /// black and white.
  static const softness = 'softness';

  /// The shape the circle intro or outro opens or closes in, as the index of
  /// an [IrisShape].
  static const iris = 'iris';

  /// What the sparkler draws: 0 a heart, 1 a loop, 2 a star.
  static const figure = 'figure';

  /// The emoji the emoji rain rains; see [EffectEmojiSetting].
  static const emoji = 'emoji';

  /// How long the instant photo takes to develop, or the frost to grow, in
  /// microseconds.
  static const develop = 'developUs';

  /// How far the handheld sway rolls the picture, as a share of the default.
  static const roll = 'roll';
}

/// The settings of [type] beyond its intensity, in the order they show; empty
/// for an effect that has none.
///
/// Every setting's default is what the native renderer draws when the param
/// is missing, so an effect saved before a setting existed looks the same.
/// A built-in effect's settings are its `VideoEffect.params`, by the names in
/// [VideoEffectParams].
///
/// A loaded shader effect brings its own (see [RemoteShader.settings]).
List<EffectSetting> effectSettingsOf(EditorEffectType type) {
  final loaded = type.remoteShader;
  if (loaded != null) return loaded.settings;
  final builtIn = type.builtIn;
  return builtIn != null
      ? _builtInSettingsOf(builtIn)
      : _customSettingsOf(type);
}

List<EffectSetting> _customSettingsOf(EditorEffectType type) =>
    switch (type.customId) {
      dropsVideoEffectId => _dropsSettings,
      fisheyeVideoEffectId => _fisheyeSettings,
      pinchVideoEffectId => _pinchSettings,
      tiltShiftVideoEffectId => _tiltShiftSettings,
      swirlVideoEffectId => _swirlSettings,
      rippleVideoEffectId => _rippleSettings,
      flutedGlassVideoEffectId => _flutedGlassSettings,
      frostedGlassVideoEffectId => _frostedGlassSettings,
      tunnelVideoEffectId || spiralTunnelVideoEffectId => _tunnelSettings,
      heatHazeVideoEffectId => _heatHazeSettings,
      shatteredGlassVideoEffectId => _shatteredGlassSettings,
      tinyPlanetVideoEffectId => _tinyPlanetSettings,
      zoomBlurVideoEffectId || spinBlurVideoEffectId => _centerSettings,
      handheldSwayVideoEffectId => _handheldSwaySettings,
      speedLinesVideoEffectId => _speedLinesSettings,
      lightLeakVideoEffectId => _lightLeakSettings,
      lightRaysVideoEffectId => _lightRaysSettings,
      anamorphicVideoEffectId => _anamorphicSettings,
      prismVideoEffectId => _prismSettings,
      windowLightVideoEffectId => _windowLightSettings,
      spotlightVideoEffectId => _spotlightSettings,
      discoVideoEffectId => _discoSettings,
      laserVideoEffectId => _laserSettings,
      lightningVideoEffectId => _lightningSettings,
      lensFlareVideoEffectId => _lensFlareSettings,
      policeLightsVideoEffectId => _policeLightsSettings,
      auroraVideoEffectId => _auroraSettings,
      firelightVideoEffectId => _firelightSettings,
      blackLightVideoEffectId => _blackLightSettings,
      instantPhotoVideoEffectId => _instantPhotoSettings,
      frostVideoEffectId => _instantPhotoSettings,
      webcamVideoEffectId => _webcamSettings,
      brokenScreenVideoEffectId => _brokenScreenSettings,
      digitalRainVideoEffectId => _digitalRainSettings,
      chalkboardVideoEffectId => _chalkboardSettings,
      underwaterVideoEffectId => _underwaterSettings,
      blackHoleVideoEffectId => _blackHoleSettings,
      insectEyeVideoEffectId => _insectEyeSettings,
      starGlintVideoEffectId => _starGlintSettings,
      tilt3dVideoEffectId => _tilt3dSettings,
      frozenWindowVideoEffectId => _frozenWindowSettings,
      pixelDustVideoEffectId => _pixelDustSettings,
      robotVisionVideoEffectId => _robotVisionSettings,
      knittedVideoEffectId => _knittedSettings,
      lineReliefVideoEffectId => _lineReliefSettings,
      funhouseMirrorVideoEffectId => _funhouseMirrorSettings,
      mirrorLakeVideoEffectId => _mirrorLakeSettings,
      neonFrameVideoEffectId => _neonFrameSettings,
      passingCarVideoEffectId => _passingCarSettings,
      photoRainVideoEffectId => _photoRainSettings,
      scratchArtVideoEffectId => _scratchArtSettings,
      vinylVideoEffectId => _vinylSettings,
      sandstormVideoEffectId => _sandstormSettings,
      fourSeasonsVideoEffectId || snowCoverVideoEffectId => _fallingSettings,
      videoCubeVideoEffectId => _videoCubeSettings,
      burningMotionVideoEffectId => _burningMotionSettings,
      emojiMosaicVideoEffectId => _emojiMosaicSettings,
      sandDrawingVideoEffectId => _sandDrawingSettings,
      ghostsVideoEffectId => _ghostsSettings,
      sparklerVideoEffectId => _sparklerSettings,
      endlessZoomVideoEffectId => _endlessZoomSettings,
      zoetropeVideoEffectId => _zoetropeSettings,
      doodleNotebookVideoEffectId => _doodleNotebookSettings,
      heartBokehVideoEffectId => _heartBokehSettings,
      confettiCannonVideoEffectId => _confettiCannonSettings,
      lenticularVideoEffectId => _lenticularSettings,
      snowVideoEffectId ||
      confettiVideoEffectId ||
      heartsVideoEffectId ||
      sparklesVideoEffectId ||
      rainVideoEffectId ||
      leavesVideoEffectId ||
      blossomsVideoEffectId ||
      bubblesVideoEffectId ||
      bokehVideoEffectId ||
      notesVideoEffectId ||
      starsVideoEffectId ||
      firefliesVideoEffectId ||
      embersVideoEffectId ||
      moneyVideoEffectId ||
      balloonsVideoEffectId ||
      fireworksVideoEffectId ||
      fogVideoEffectId ||
      butterfliesVideoEffectId ||
      flamesVideoEffectId ||
      shootingStarsVideoEffectId ||
      paperPlanesVideoEffectId ||
      streamersVideoEffectId ||
      dandelionsVideoEffectId ||
      batsVideoEffectId ||
      starFlightVideoEffectId ||
      colorPowderVideoEffectId => _particleSettings,
      emojiRainVideoEffectId => _emojiRainSettings,
      comicVideoEffectId => _comicSettings,
      eightBitVideoEffectId => _eightBitSettings,
      camcorderVideoEffectId => _camcorderSettings,
      handheldVideoEffectId => _handheldSettings,
      filmBurnVideoEffectId => _filmBurnSettings,
      ledWallVideoEffectId => _ledWallSettings,
      cctvVideoEffectId => _cctvSettings,
      anaglyphVideoEffectId => _anaglyphSettings,
      risoVideoEffectId => _risoSettings,
      colorSplashVideoEffectId => _colorSplashSettings,
      rainbowCycleVideoEffectId => _rainbowCycleSettings,
      introCircleVideoEffectId || outroCircleVideoEffectId => _irisSettings,
      watercolorVideoEffectId || oilPaintVideoEffectId => _paintSettings,
      pencilSketchVideoEffectId => _pencilSketchSettings,
      neonEdgesVideoEffectId => _neonEdgesSettings,
      asciiVideoEffectId => _asciiSettings,
      stainedGlassVideoEffectId => _stainedGlassSettings,
      thermalVideoEffectId => _thermalSettings,
      nightVisionVideoEffectId => _nightVisionSettings,
      xRayVideoEffectId => _xRaySettings,
      hologramVideoEffectId => _hologramSettings,
      embossVideoEffectId => _embossSettings,
      blueprintVideoEffectId => _blueprintSettings,
      popArtVideoEffectId => _popArtSettings,
      paperCutVideoEffectId => _paperCutSettings,
      crossStitchVideoEffectId => _crossStitchSettings,
      bricksVideoEffectId => _bricksSettings,
      echoVideoEffectId => _echoSettings,
      timeSplitVideoEffectId || timeMirrorVideoEffectId => _timeSplitSettings,
      longExposureVideoEffectId => _longExposureSettings,
      motionOnlyVideoEffectId => _motionOnlySettings,
      timeWarpVideoEffectId => _timeWarpSettings,
      cloneTrailVideoEffectId => _cloneTrailSettings,
      pixelSortVideoEffectId => _pixelSortSettings,
      deepFriedVideoEffectId => _deepFriedSettings,
      pixelStretchVideoEffectId => _pixelStretchSettings,
      shockwaveVideoEffectId => _shockwaveSettings,
      subwooferVideoEffectId => _subwooferSettings,
      heartbeatVideoEffectId => _heartbeatSettings,
      slowZoomVideoEffectId => _slowZoomSettings,
      plasmaVideoEffectId => _plasmaSettings,
      energyWaveVideoEffectId => _energyWaveSettings,
      smokeBurstVideoEffectId => _smokeBurstSettings,
      _ => const [],
    };

/// The setting of [type] stored under [key], or `null` for none.
EffectSetting? effectSettingOf(EditorEffectType type, String key) {
  for (final setting in effectSettingsOf(type)) {
    if (setting.key == key) return setting;
  }
  return null;
}

/// Every setting of [type], read from [params]: what the user set where
/// [params] holds it, and where not what a new effect starts with (see
/// [effectSettingStartsOf]).
EffectSettingValues effectSettingValuesOf(
  EditorEffectType type,
  Map<String, Object?> params, {
  DateStampDefaults? dateStamp,
  Map<String, String> emojiImages = const {},
}) {
  final starts = effectSettingStartsOf(
    type,
    dateStamp: dateStamp,
    emojiImages: emojiImages,
  );
  return {
    for (final setting in effectSettingsOf(type))
      setting.key: params.containsKey(setting.key)
          ? setting.read(params[setting.key])
          : starts[setting.key]!,
  };
}

/// What each setting of a new effect of [type] starts at: its default,
/// except that a date, how it is written and a time of day start at
/// [dateStamp]'s day, layout and time, when the video was recorded in the
/// creator's locale, when the editor knows them, and an emoji takes its
/// picture from [emojiImages], the pictures the editor drew by emoji, once it
/// has drawn it.
EffectSettingValues effectSettingStartsOf(
  EditorEffectType type, {
  DateStampDefaults? dateStamp,
  Map<String, String> emojiImages = const {},
}) => {
  for (final setting in effectSettingsOf(type))
    setting.key: switch (setting) {
      EffectDateSetting() when dateStamp != null => setting.read(
        dateStamp.day,
      ),
      EffectDateFormatSetting() when dateStamp != null =>
        dateStamp.layout.index,
      EffectTimeSetting() when dateStamp?.secondOfDay != null => setting.read(
        dateStamp!.secondOfDay,
      ),
      EffectEmojiSetting() => EffectEmojiSetting.valueOf(
        EffectEmojiSetting.defaultEmoji,
        image: emojiImages[EffectEmojiSetting.defaultEmoji],
      ),
      _ => setting.defaultParam,
    },
};

/// The default of the setting of [type] stored under [key], or [fallback]
/// for an effect without it.
T effectSettingDefaultOf<T extends Object>(
  EditorEffectType type,
  String key, {
  required T fallback,
}) {
  final value = effectSettingOf(type, key)?.defaultParam;
  return value is T ? value : fallback;
}

bool _whenNotOnBeat(EffectSettingValues values, {required bool onBeat}) =>
    !onBeat;

bool _whenRepeating(EffectSettingValues values, {required bool onBeat}) =>
    !onBeat && values[HitTimingSettings.repeatParam] == true;

const _dropsSettings = <EffectSetting>[
  EffectSliderSetting(
    key: DropsEffectSettings.countParam,
    label: EffectSettingLabel.count,
    group: EffectSettingGroup.look,
    defaultValue: DropsEffectSettings.defaultCount + 0.0,
    min: DropsEffectSettings.minCount + 0.0,
    max: DropsEffectSettings.maxCount + 0.0,
    divisions: DropsEffectSettings.maxCount - DropsEffectSettings.minCount,
    unit: EffectSliderUnit.count,
  ),
  EffectSliderSetting(
    key: DropsEffectSettings.sizeParam,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  EffectSliderSetting(
    key: DropsEffectSettings.speedParam,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  EffectSliderSetting(
    key: DropsEffectSettings.frostParam,
    label: EffectSettingLabel.frost,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  EffectSliderSetting(
    key: DropsEffectSettings.fringesParam,
    label: EffectSettingLabel.fringes,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  EffectShuffleSetting(
    key: DropsEffectSettings.seedParam,
    label: EffectSettingLabel.shuffle,
    group: EffectSettingGroup.look,
  ),
];

/// How long a hit lasts, from [HitTimingSettings.minDuration] to
/// [HitTimingSettings.maxDuration] in tenths of a second.
const _bassHitDuration = EffectSliderSetting(
  key: HitTimingSettings.hitParam,
  label: EffectSettingLabel.duration,
  group: EffectSettingGroup.timing,
  defaultValue: 0.5,
  min: 0.2,
  max: 3,
  divisions: 28,
  unit: EffectSliderUnit.seconds,
);

const _blastDuration = EffectSliderSetting(
  key: HitTimingSettings.hitParam,
  label: EffectSettingLabel.duration,
  group: EffectSettingGroup.timing,
  defaultValue: 0.8,
  min: 0.2,
  max: 3,
  divisions: 28,
  unit: EffectSliderUnit.seconds,
);

/// Whether a hit comes again and again, or once where the effect starts; on
/// the beat it hits on every beat instead.
const _hitRepeat = EffectToggleSetting(
  key: HitTimingSettings.repeatParam,
  label: EffectSettingLabel.repeat,
  group: EffectSettingGroup.timing,
  defaultValue: true,
  offHint: EffectSettingHint.once,
  shownWhen: _whenNotOnBeat,
);

/// How long after one hit the next comes, from
/// [HitTimingSettings.minInterval] to [HitTimingSettings.maxInterval] in
/// tenths of a second.
const _bassHitInterval = EffectSliderSetting(
  key: HitTimingSettings.intervalParam,
  label: EffectSettingLabel.interval,
  group: EffectSettingGroup.timing,
  defaultValue: 0.5,
  min: 0.4,
  max: 4,
  divisions: 36,
  unit: EffectSliderUnit.seconds,
  shownWhen: _whenRepeating,
);

const _blastInterval = EffectSliderSetting(
  key: HitTimingSettings.intervalParam,
  label: EffectSettingLabel.interval,
  group: EffectSettingGroup.timing,
  defaultValue: 0.8,
  min: 0.4,
  max: 4,
  divisions: 36,
  unit: EffectSliderUnit.seconds,
  shownWhen: _whenRepeating,
);

/// Where an effect sits, as shares of the width from the left and of the
/// height from the top; the same setting on every effect, so moving one and
/// picking another keeps the spot.
const _centerX = EffectSliderSetting(
  key: EffectSettingKeys.centerX,
  label: EffectSettingLabel.horizontal,
  group: EffectSettingGroup.look,
  defaultValue: 0.5,
);

const _centerY = EffectSliderSetting(
  key: EffectSettingKeys.centerY,
  label: EffectSettingLabel.vertical,
  group: EffectSettingGroup.look,
  defaultValue: 0.5,
);

/// How far a ring or a blast spreads, down to a fifth.
const _hitReach = EffectSliderSetting(
  key: EffectSettingKeys.reach,
  label: EffectSettingLabel.reach,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.2,
);

/// How wide the subwoofer's cone is, down to a fifth.
const _subwooferSize = EffectSliderSetting(
  key: EffectSettingKeys.reach,
  label: EffectSettingLabel.size,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.2,
);

const _hitShake = EffectSliderSetting(
  key: EffectSettingKeys.shake,
  label: EffectSettingLabel.shake,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  max: 2,
);

const _hitPunch = EffectSliderSetting(
  key: EffectSettingKeys.punch,
  label: EffectSettingLabel.punch,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  max: 2,
);

const _shockwaveFringe = EffectSliderSetting(
  key: EffectSettingKeys.fringe,
  label: EffectSettingLabel.fringes,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  max: 2,
);

const _shockwaveSettings = <EffectSetting>[
  _bassHitDuration,
  _hitRepeat,
  _bassHitInterval,
  _centerX,
  _centerY,
  _hitReach,
  _hitShake,
  _hitPunch,
  _shockwaveFringe,
];

/// The subwoofer's cone is its punch, so it has none of its own.
const _subwooferSettings = <EffectSetting>[
  _bassHitDuration,
  _hitRepeat,
  _bassHitInterval,
  _centerX,
  _centerY,
  _subwooferSize,
  _hitShake,
];

/// How long a heartbeat lasts and how long after one the next comes: 0.7 s,
/// about 86 beats a minute, as its [EditorEffectType.hitTiming] says.
const _heartbeatDuration = EffectSliderSetting(
  key: HitTimingSettings.hitParam,
  label: EffectSettingLabel.duration,
  group: EffectSettingGroup.timing,
  defaultValue: 0.7,
  min: 0.2,
  max: 3,
  divisions: 28,
  unit: EffectSliderUnit.seconds,
);

const _heartbeatInterval = EffectSliderSetting(
  key: HitTimingSettings.intervalParam,
  label: EffectSettingLabel.interval,
  group: EffectSettingGroup.timing,
  defaultValue: 0.7,
  min: 0.4,
  max: 4,
  divisions: 36,
  unit: EffectSliderUnit.seconds,
  shownWhen: _whenRepeating,
);

/// How far the heartbeat pumps the picture in; the corner vignette has no
/// separate setting.
const _heartbeatSettings = <EffectSetting>[
  _heartbeatDuration,
  _hitRepeat,
  _heartbeatInterval,
  _hitPunch,
];

/// Whether the slow zoom zooms in or out over its window, and the point it
/// zooms towards, the middle by default. Zoomed out it starts close in on
/// that point and opens out to the whole frame. How far it zooms is its
/// intensity.
const _slowZoomSettings = <EffectSetting>[
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.motion,
    choices: [
      (value: 1, label: EffectSettingLabel.zoomIn),
      (value: -1, label: EffectSettingLabel.zoomOut),
    ],
    defaultValue: 1,
  ),
  _centerX,
  _centerY,
];

/// The colour of a blast's glow, liquid or smoke: electric blue for the
/// plasma, red for the energy wave and light grey for the smoke burst. The
/// native `BlastVideoEffect` falls back to the same.
const _plasmaColor = EffectColorSetting(
  key: EffectSettingKeys.color,
  label: EffectSettingLabel.color,
  group: EffectSettingGroup.look,
  defaultColor: 0xFF4CBFFF,
);

const _energyWaveColor = EffectColorSetting(
  key: EffectSettingKeys.color,
  label: EffectSettingLabel.color,
  group: EffectSettingGroup.look,
  defaultColor: 0xFFFF290F,
);

const _smokeBurstColor = EffectColorSetting(
  key: EffectSettingKeys.color,
  label: EffectSettingLabel.color,
  group: EffectSettingGroup.look,
  defaultColor: 0xFFD1CFC9,
);

const _plasmaSettings = <EffectSetting>[
  _blastDuration,
  _hitRepeat,
  _blastInterval,
  _plasmaColor,
  _centerX,
  _centerY,
  _hitReach,
  _hitShake,
  _hitPunch,
];

const _energyWaveSettings = <EffectSetting>[
  _blastDuration,
  _hitRepeat,
  _blastInterval,
  _energyWaveColor,
  _centerX,
  _centerY,
  _hitReach,
  _hitShake,
  _hitPunch,
];

const _smokeBurstSettings = <EffectSetting>[
  _blastDuration,
  _hitRepeat,
  _blastInterval,
  _smokeBurstColor,
  _centerX,
  _centerY,
  _hitReach,
  _hitShake,
  _hitPunch,
];

const _centerSettings = <EffectSetting>[_centerX, _centerY];

/// How far the handheld sway rolls the picture, from not at all to twice as
/// far, and how fast it drifts, from a quarter to twice its pace.
const _handheldSwaySettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.roll,
    label: EffectSettingLabel.roll,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    max: 2,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    min: 0.25,
    max: 2,
  ),
];

/// The speed lines' colour, white by default, where they point, how many
/// there are (16 to 96, in steps of 8), how thick they are (40% to 150% of
/// the default) and how far in the longest reach, from a fifth to nine tenths
/// of the way from the edge to their centre; off the beat also how fast they
/// rush in. At their thickest and longest they still cover under a quarter of
/// the picture, so they do not flash.
const _speedLinesSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFFFFFF,
  ),
  _centerX,
  _centerY,
  EffectSliderSetting(
    key: EffectSettingKeys.count,
    label: EffectSettingLabel.count,
    group: EffectSettingGroup.look,
    defaultValue: 48,
    min: 16,
    max: 96,
    divisions: 10,
    unit: EffectSliderUnit.count,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.width,
    label: EffectSettingLabel.width,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.4,
    max: 1.5,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.reach,
    label: EffectSettingLabel.reach,
    group: EffectSettingGroup.look,
    defaultValue: 0.55,
    min: 0.2,
    max: 0.9,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    min: 0.25,
    max: 2,
    shownWhen: _whenNotOnBeat,
  ),
];

const _fisheyeSettings = <EffectSetting>[
  _centerX,
  _centerY,
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.3,
    max: 1.5,
  ),
];

/// The pinch reaches a quarter of the diagonal by default, about half the
/// shorter side of a portrait or landscape frame, so it pulls the middle in
/// without reaching past the edges. The native `FisheyeVideoEffect` falls back
/// to the same.
const _pinchSettings = <EffectSetting>[
  _centerX,
  _centerY,
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
    min: 0.3,
    max: 1.5,
  ),
];

const _tiltShiftSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.focus,
    label: EffectSettingLabel.focus,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.width,
    label: EffectSettingLabel.width,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.2,
    max: 3,
  ),
  EffectChoiceSetting(
    key: EffectSettingKeys.orientation,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.look,
    choices: [
      (value: 0, label: EffectSettingLabel.horizontalOption),
      (value: 1, label: EffectSettingLabel.verticalOption),
    ],
    defaultValue: 0,
  ),
];

const _swirlSettings = <EffectSetting>[
  _centerX,
  _centerY,
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.3,
    max: 2,
  ),
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.look,
    choices: [
      (value: 1, label: EffectSettingLabel.clockwise),
      (value: -1, label: EffectSettingLabel.anticlockwise),
    ],
    defaultValue: 1,
  ),
];

const _rippleSettings = <EffectSetting>[
  _centerX,
  _centerY,
  EffectSliderSetting(
    key: EffectSettingKeys.spacing,
    label: EffectSettingLabel.spacing,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.4,
    max: 3,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    max: 2,
  ),
];

const _flutedGlassSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.width,
    label: EffectSettingLabel.width,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.3,
    max: 3,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.angle,
    label: EffectSettingLabel.angle,
    group: EffectSettingGroup.look,
    defaultValue: 0,
    max: 180,
    divisions: 36,
    unit: EffectSliderUnit.degrees,
  ),
];

/// How far the frosted glass scatters the picture, from a light frost to a
/// pane three times as rough as the default.
const _frostedGlassSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.frost,
    label: EffectSettingLabel.reach,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.3,
    max: 3,
  ),
];

/// On the beat each beat zooms one step, so the speed only applies off it.
const _tunnelSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    min: 0.25,
    max: 3,
    shownWhen: _whenNotOnBeat,
  ),
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.motion,
    choices: [
      (value: 1, label: EffectSettingLabel.zoomIn),
      (value: -1, label: EffectSettingLabel.zoomOut),
    ],
    defaultValue: 1,
  ),
];

/// How fast the heat haze shimmers, from still to twice its pace, and how
/// large its waves are, from half to twice their size.
const _heatHazeSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    max: 2,
  ),
];

/// Where the glass breaks, and how large its shards are, from half to twice
/// their size.
const _shatteredGlassSettings = <EffectSetting>[
  _centerX,
  _centerY,
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
];

/// The tiny planet's size and turn, and how many whole turns it spins
/// through over its window, so one over the whole video loops without a
/// jump; which way it spins only matters once it does.
const _tinyPlanetSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.angle,
    label: EffectSettingLabel.angle,
    group: EffectSettingGroup.look,
    defaultValue: 0,
    min: -180,
    max: 180,
    divisions: 72,
    unit: EffectSliderUnit.degrees,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.spin,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 0,
    max: 3,
    divisions: 3,
    unit: EffectSliderUnit.count,
  ),
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.motion,
    choices: [
      (value: 1, label: EffectSettingLabel.clockwise),
      (value: -1, label: EffectSettingLabel.anticlockwise),
    ],
    defaultValue: 1,
    shownWhen: _whenTinyPlanetSpins,
  ),
];

bool _whenTinyPlanetSpins(EffectSettingValues values, {required bool onBeat}) =>
    ((values[EffectSettingKeys.spin] as num?) ?? 0) > 0;

/// How fast a light moves, from still to three times its pace.
const _lightSpeed = EffectSliderSetting(
  key: EffectSettingKeys.speed,
  label: EffectSettingLabel.speed,
  group: EffectSettingGroup.motion,
  defaultValue: 1,
  max: 3,
);

/// How large a light is, from half to twice its size.
const _lightSize = EffectSliderSetting(
  key: EffectSettingKeys.size,
  label: EffectSettingLabel.size,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.5,
  max: 2,
);

/// How far rays or streaks reach, from 30% to twice their length.
const _lightLength = EffectSliderSetting(
  key: EffectSettingKeys.length,
  label: EffectSettingLabel.length,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 2,
);

const _lightLeakSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.hue,
    label: EffectSettingLabel.hue,
    group: EffectSettingGroup.look,
    defaultValue: 0,
    max: 360,
    divisions: 72,
    unit: EffectSliderUnit.degrees,
  ),
  _lightSize,
  _lightSpeed,
];

/// The sun drifts 25% of the width either way from 30%, and starts at the
/// sine of 0.8 along that, which the default position keeps.
const _lightRaysSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFFDB9E,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.centerX,
    label: EffectSettingLabel.horizontal,
    group: EffectSettingGroup.look,
    defaultValue: 0.47933902,
  ),
  _lightLength,
  _lightSpeed,
];

const _anamorphicSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF4D9EFF,
  ),
  _lightLength,
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
];

const _prismSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.position,
    label: EffectSettingLabel.position,
    group: EffectSettingGroup.look,
    defaultValue: 0.72,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.width,
    label: EffectSettingLabel.width,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  _lightSpeed,
];

/// The slats lean about 24 degrees from level by default: one slat every 12%
/// of the shorter side along (0.45, 1).
const _windowLightSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFFB650,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.angle,
    label: EffectSettingLabel.angle,
    group: EffectSettingGroup.look,
    defaultValue: 24.227745,
    min: -60,
    max: 60,
    unit: EffectSliderUnit.degrees,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.width,
    label: EffectSettingLabel.width,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  _lightSpeed,
];

const _spotlightSettings = <EffectSetting>[_lightSize, _lightSpeed];

const _discoSettings = <EffectSetting>[_lightSize, _lightSpeed];

const _laserSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.count,
    label: EffectSettingLabel.count,
    group: EffectSettingGroup.look,
    defaultValue: 7,
    min: 1,
    max: 9,
    divisions: 8,
    unit: EffectSliderUnit.count,
  ),
  _lightSpeed,
];

/// The flash's colour; the glow around the bolt follows it.
const _lightningSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFC7DBFF,
  ),
];

/// The glow's and the streak's colour (the rings and ghosts keep their
/// rainbow tints), how large the flare is, and how dim the brightest spot may
/// be and still flare.
const _lensFlareSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFFD49E,
  ),
  _lightSize,
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
];

/// The colour of the light from the left edge and of the one from the right,
/// red and blue unless the user picks others, and how far they reach in.
const _policeLightsSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.leftLight,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFF1F1F,
  ),
  EffectColorSetting(
    key: EffectSettingKeys.color2,
    label: EffectSettingLabel.rightLight,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF1F4FFF,
  ),
  _lightSize,
];

/// How far the aurora's colours turn from green and violet, how far down its
/// front curtain hangs (the curtains behind it hang higher), and how fast the
/// curtains ripple and drift.
const _auroraSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.hue,
    label: EffectSettingLabel.hue,
    group: EffectSettingGroup.look,
    defaultValue: 0,
    max: 360,
    divisions: 72,
    unit: EffectSliderUnit.degrees,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.reach,
    label: EffectSettingLabel.reach,
    group: EffectSettingGroup.look,
    defaultValue: 0.45,
    min: 0.2,
    max: 0.8,
  ),
  _lightSpeed,
];

/// The fire's colour, amber by default; where it sits along the bottom edge
/// and how far up its glow rises; and how strongly and how fast it flickers.
/// However strongly and fast it flickers, it does not flash; see the native
/// `FirelightVideoEffect`.
const _firelightSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFF8A2E,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.centerX,
    label: EffectSettingLabel.horizontal,
    group: EffectSettingGroup.look,
    defaultValue: 0.35,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.reach,
    label: EffectSettingLabel.reach,
    group: EffectSettingGroup.look,
    defaultValue: 0.55,
    min: 0.25,
  ),
  EffectSliderSetting(
    key: VideoEffectParams.flicker,
    label: EffectSettingLabel.flicker,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    max: 2,
  ),
  _lightSpeed,
];

/// How strongly and how far the glow around what fluoresces spreads, from
/// none to twice the default; see the native `BlackLightVideoEffect`.
const _blackLightSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.glow,
    label: EffectSettingLabel.glow,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 2,
  ),
];

/// How long the instant photo takes to develop, or the frost's ice to grow, up
/// to five seconds; at none it shows finished from the start.
const _instantPhotoSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.develop,
    label: EffectSettingLabel.duration,
    group: EffectSettingGroup.timing,
    defaultValue: 2,
    max: 5,
    divisions: 50,
    unit: EffectSliderUnit.seconds,
  ),
];

/// How large the webcam's pixels are and how strong its noise is, as shares of
/// the default.
const _webcamSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.pixelSize,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.grain,
    label: EffectSettingLabel.grain,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 2,
  ),
];

/// Where the screen was hit, how far the damage reaches and how many of its
/// columns are stuck, the last two as shares of the default.
const _brokenScreenSettings = <EffectSetting>[
  _centerX,
  _centerY,
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.density,
    label: EffectSettingLabel.density,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 2,
  ),
];

/// The digital rain's colour, how large its characters are and how fast its
/// drops fall, the last two as shares of the default.
const _digitalRainSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF1AFF59,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2.5,
  ),
  _lightSpeed,
];

/// The board's colour and how strong the chalk outlines are, as a share of the
/// default.
const _chalkboardSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF1A3D2B,
  ),
  _outline,
];

/// How much colour the water swallows and how fast the light and the water
/// move, as shares of the default.
const _underwaterSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.depth,
    label: EffectSettingLabel.depth,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 2,
  ),
  _lightSpeed,
];

/// Where the black hole sits, its size, the colour of its gas and how fast the
/// gas turns, its size and speed as shares of the default.
const _blackHoleSettings = <EffectSetting>[
  _centerX,
  _centerY,
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFF8C26,
  ),
  _lightSpeed,
];

/// How large the insect eye's lenses are, as a share of the default.
const _insectEyeSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
];

/// How long the stars' rays are, as a share of the default, how dim a light
/// may be and still make one, and how far the rays are turned.
const _starGlintSettings = <EffectSetting>[
  _lightLength,
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.angle,
    label: EffectSettingLabel.angle,
    group: EffectSettingGroup.look,
    defaultValue: 20,
    min: -45,
    max: 45,
    divisions: 18,
    unit: EffectSliderUnit.degrees,
  ),
];

/// How far the card tilts, in degrees, and how fast, as a share of the
/// default; at no speed it leans to one side and holds still.
const _tilt3dSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.angle,
    label: EffectSettingLabel.angle,
    group: EffectSettingGroup.look,
    defaultValue: 16,
    min: 5,
    max: 30,
    divisions: 25,
    unit: EffectSliderUnit.degrees,
  ),
  _lightSpeed,
];

const _frozenWindowSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.length,
    label: EffectSettingLabel.length,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.3,
    max: 2,
  ),
  _lightSpeed,
];

const _pixelDustSettings = <EffectSetting>[
  _lightSize,
  _lightSpeed,
];

const _robotVisionSettings = <EffectSetting>[
  _centerX,
  _centerY,
  _lightSize,
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFF1F14,
  ),
];

const _knittedSettings = <EffectSetting>[
  _lightSize,
];

const _lineReliefSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.spacing,
    label: EffectSettingLabel.spacing,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFFFFFF,
  ),
];

const _funhouseMirrorSettings = <EffectSetting>[
  _lightSize,
  _lightSpeed,
];

const _mirrorLakeSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.position,
    label: EffectSettingLabel.position,
    group: EffectSettingGroup.look,
    defaultValue: 0.42,
    min: 0.15,
    max: 0.8,
  ),
  _lightSpeed,
];

const _neonFrameSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF1AD9FF,
  ),
  _lightSize,
];

const _passingCarSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFFE0A8,
  ),
  _lightSpeed,
];

const _photoRainSettings = <EffectSetting>[
  _lightSize,
  _lightSpeed,
];

const _scratchArtSettings = <EffectSetting>[
  _lightSize,
];

const _vinylSettings = <EffectSetting>[
  _lightSize,
  _lightSpeed,
];

const _sandstormSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFD19E5C,
  ),
  _lightSpeed,
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.motion,
    choices: [
      (value: 1, label: EffectSettingLabel.right),
      (value: -1, label: EffectSettingLabel.left),
    ],
    defaultValue: 1,
  ),
];

/// How fast what falls in the four seasons and the snow cover comes down.
const _fallingSettings = <EffectSetting>[
  _lightSpeed,
];

const _videoCubeSettings = <EffectSetting>[
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.motion,
    choices: [
      (value: 1, label: EffectSettingLabel.right),
      (value: -1, label: EffectSettingLabel.left),
    ],
    defaultValue: 1,
  ),
];

/// How little movement lights the burning motion's flames, how high they
/// reach and how fast they rise: at most twice as fast as by default, as any
/// faster they flash where the whole picture moves.
const _burningMotionSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 1.5,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    max: 2,
  ),
];

const _emojiMosaicSettings = <EffectSetting>[
  _lightSize,
];

/// How wide the finger that draws in the sand is, and how fast the waves come
/// and go.
const _sandDrawingSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.brushSize,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  _lightSpeed,
];

const _ghostsSettings = <EffectSetting>[
  _lightSize,
  _lightSpeed,
];

/// What the sparkler draws, where, how large and how fast.
const _sparklerSettings = <EffectSetting>[
  EffectChoiceSetting(
    key: EffectSettingKeys.figure,
    label: EffectSettingLabel.shape,
    group: EffectSettingGroup.look,
    choices: [
      (value: 0, label: EffectSettingLabel.heart),
      (value: 1, label: EffectSettingLabel.loop),
      (value: 2, label: EffectSettingLabel.star),
    ],
    defaultValue: 0,
  ),
  _centerX,
  _centerY,
  _lightSize,
  _lightSpeed,
];

/// How fast the endless zoom flies, into its print or out of it, how far each
/// print is turned in the one around it, and where it lies.
const _endlessZoomSettings = <EffectSetting>[
  _lightSpeed,
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.motion,
    choices: [
      (value: 1, label: EffectSettingLabel.zoomIn),
      (value: -1, label: EffectSettingLabel.zoomOut),
    ],
    defaultValue: 1,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.angle,
    label: EffectSettingLabel.angle,
    group: EffectSettingGroup.look,
    defaultValue: 0,
    min: -45,
    max: 45,
    divisions: 18,
    unit: EffectSliderUnit.degrees,
  ),
  _centerX,
  _centerY,
];

/// The colour of the drum's lacquer, how fast it turns, at most half as fast
/// again as by default, as its pictures could flash any faster, and which way
/// the pictures run.
const _zoetropeSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF700B13,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    max: 1.5,
  ),
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.motion,
    choices: [
      (value: 1, label: EffectSettingLabel.right),
      (value: -1, label: EffectSettingLabel.left),
    ],
    defaultValue: 1,
  ),
];

/// The ink of the doodle notebook and how large the squares of its paper are.
const _doodleNotebookSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF172B9E,
  ),
  _lightSize,
];

/// How large the hearts are, how dim a light may be and still open into them,
/// and how fast they sway.
const _heartBokehSettings = <EffectSetting>[
  _lightSize,
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  _lightSpeed,
];

/// How large the confetti cannon's pieces are and how far it shoots them.
const _confettiCannonSettings = <EffectSetting>[
  _lightSize,
  EffectSliderSetting(
    key: EffectSettingKeys.reach,
    label: EffectSettingLabel.reach,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 1.3,
  ),
];

/// The lenticular card's ribs and how fast it tilts, and how far back its
/// second picture lies, as the time split's.
const _lenticularSettings = <EffectSetting>[
  ..._timeSplitSettings,
  _lightSize,
  _lightSpeed,
];

/// Every kind of particle: how large, how fast they fall or rise, and how
/// hard the wind blows them sideways.
const _particleSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2.5,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    min: 0.1,
    max: 3,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.wind,
    label: EffectSettingLabel.wind,
    group: EffectSettingGroup.motion,
    defaultValue: 0,
    min: -1,
  ),
];

/// The emoji rain's emoji, whether it falls or floats up, and the particles'
/// size, speed and wind.
const _emojiRainSettings = <EffectSetting>[
  EffectEmojiSetting(
    key: EffectSettingKeys.emoji,
    label: EffectSettingLabel.emoji,
    group: EffectSettingGroup.look,
  ),
  ..._particleSettings,
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.motion,
    choices: [
      (value: 1, label: EffectSettingLabel.down),
      (value: -1, label: EffectSettingLabel.up),
    ],
    defaultValue: 1,
  ),
];

bool _whenSingleColor(EffectSettingValues values, {required bool onBeat}) =>
    values[EffectSettingKeys.single] == 1;

/// Whether an effect keeps the picture's own colours or draws in one.
const _singleColor = EffectChoiceSetting(
  key: EffectSettingKeys.single,
  label: EffectSettingLabel.colors,
  group: EffectSettingGroup.look,
  choices: [
    (value: 0, label: EffectSettingLabel.originalColors),
    (value: 1, label: EffectSettingLabel.singleColor),
  ],
  defaultValue: 0,
);

/// A slider from 0 to twice an outline's default.
const _outline = EffectSliderSetting(
  key: EffectSettingKeys.outline,
  label: EffectSettingLabel.outline,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  max: 2,
);

const _comicSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.dotSize,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2.5,
  ),
  _outline,
  EffectSliderSetting(
    key: EffectSettingKeys.levels,
    label: EffectSettingLabel.levels,
    group: EffectSettingGroup.look,
    defaultValue: 4,
    min: 2,
    max: 6,
    divisions: 4,
    unit: EffectSliderUnit.count,
  ),
];

const _eightBitSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.pixelSize,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 4,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.levels,
    label: EffectSettingLabel.levels,
    group: EffectSettingGroup.look,
    defaultValue: 7,
    min: 2,
    max: 15,
    divisions: 13,
    unit: EffectSliderUnit.count,
  ),
];

bool _whenRecOrStamp(EffectSettingValues values, {required bool onBeat}) =>
    values[EffectSettingKeys.rec] == true ||
    values[EffectSettingKeys.stamp] == true;

bool _whenStamp(EffectSettingValues values, {required bool onBeat}) =>
    values[EffectSettingKeys.stamp] == true;

/// The camcorder's REC and date stamp, and how much grain its tape adds. A
/// new one's stamp shows the day the video was recorded, in the creator's
/// locale (see [effectSettingStartsOf]).
const _camcorderSettings = <EffectSetting>[
  EffectToggleSetting(
    key: EffectSettingKeys.rec,
    label: EffectSettingLabel.recLight,
    group: EffectSettingGroup.look,
    defaultValue: true,
  ),
  EffectToggleSetting(
    key: EffectSettingKeys.stamp,
    label: EffectSettingLabel.dateStamp,
    group: EffectSettingGroup.look,
    defaultValue: true,
  ),
  EffectDateSetting(
    key: EffectSettingKeys.date,
    label: EffectSettingLabel.date,
    group: EffectSettingGroup.look,
    shownWhen: _whenStamp,
  ),
  EffectDateFormatSetting(
    key: EffectSettingKeys.dateFormat,
    label: EffectSettingLabel.dateFormat,
    group: EffectSettingGroup.look,
    shownWhen: _whenStamp,
  ),
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFF2F2F2,
    shownWhen: _whenRecOrStamp,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.grain,
    label: EffectSettingLabel.grain,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 3,
  ),
];

/// The handheld screen's pixels, the gaps between them and its lightest and
/// darkest shades, pea green unless the user picks others.
const _handheldSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.pixelSize,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 3,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.pixelGrid,
    label: EffectSettingLabel.grid,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 2,
  ),
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.lightShade,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF9BBC0F,
  ),
  EffectColorSetting(
    key: EffectSettingKeys.color2,
    label: EffectSettingLabel.darkShade,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF0F380F,
  ),
];

/// Where the film burn's holes open: a new arrangement of its spots for each
/// shuffle.
const _filmBurnSettings = <EffectSetting>[
  EffectShuffleSetting(
    key: DropsEffectSettings.seedParam,
    label: EffectSettingLabel.shuffle,
    group: EffectSettingGroup.look,
  ),
];

/// How large the LED wall's lights are, as a share of the default.
const _ledWallSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.dotSize,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2.5,
  ),
];

/// The security cam's timestamp, how green its picture turns and how much
/// noise its sensor adds. A new one's timestamp shows the day and time the
/// video was recorded, in the creator's locale (see [effectSettingStartsOf]).
const _cctvSettings = <EffectSetting>[
  EffectToggleSetting(
    key: EffectSettingKeys.stamp,
    label: EffectSettingLabel.dateStamp,
    group: EffectSettingGroup.look,
    defaultValue: true,
  ),
  EffectDateSetting(
    key: EffectSettingKeys.date,
    label: EffectSettingLabel.date,
    group: EffectSettingGroup.look,
    shownWhen: _whenStamp,
  ),
  EffectTimeSetting(
    key: EffectSettingKeys.time,
    label: EffectSettingLabel.time,
    group: EffectSettingGroup.look,
    shownWhen: _whenStamp,
  ),
  EffectDateFormatSetting(
    key: EffectSettingKeys.dateFormat,
    label: EffectSettingLabel.dateFormat,
    group: EffectSettingGroup.look,
    shownWhen: _whenStamp,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.tint,
    label: EffectSettingLabel.tint,
    group: EffectSettingGroup.look,
    defaultValue: 0.35,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.grain,
    label: EffectSettingLabel.grain,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 3,
  ),
];

/// How far an effect's copies part, from not at all to three times as far.
const _offset = EffectSliderSetting(
  key: EffectSettingKeys.offset,
  label: EffectSettingLabel.offset,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  max: 3,
);

const _anaglyphSettings = <EffectSetting>[_offset];

/// The riso print's two inks, pink and blue unless the user picks others.
const _risoSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.firstInk,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFF47B0,
  ),
  EffectColorSetting(
    key: EffectSettingKeys.color2,
    label: EffectSettingLabel.secondInk,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF0078BF,
  ),
  _offset,
];

/// The colour the colour splash keeps, red unless the user picks another,
/// and how wide and how soft the range of colours around it is. By default it
/// keeps the reds from crimson to scarlet, but not the oranges next to them.
const _colorSplashSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFE0242C,
    picksFromPicture: true,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.range,
    label: EffectSettingLabel.range,
    group: EffectSettingGroup.look,
    defaultValue: 15,
    max: 90,
    divisions: 18,
    unit: EffectSliderUnit.degrees,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.softness,
    label: EffectSettingLabel.softness,
    group: EffectSettingGroup.look,
    defaultValue: 10,
    max: 45,
    divisions: 9,
    unit: EffectSliderUnit.degrees,
  ),
];

/// How fast the rainbow cycle turns the hues: from a quarter of its pace up
/// to three times it. At its pace one turn takes five seconds, and even at
/// three times it a red rises and falls once every 1.7 seconds, far below
/// the more than three flashes a second that count as hazardous; see the
/// native `RainbowCycleVideoEffect` and
/// `test/shaders/rainbow_cycle_test.dart`. The hues only turn in whole turns
/// over the effect's window, at least one, so a slow pace over a short window
/// turns faster than it asks; only a window too short for one turn at the top
/// pace, shorter than a second and two thirds, holds the hues still.
const _rainbowCycleSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    min: 0.25,
    max: 3,
  ),
];

/// The shape the circle intro or outro opens or closes in: a circle, as every
/// one saved before it had a shape, unless the user picks a heart, a star, a
/// triangle, a diamond or a hexagon.
const _irisSettings = <EffectSetting>[
  EffectChoiceSetting(
    key: EffectSettingKeys.iris,
    label: EffectSettingLabel.shape,
    group: EffectSettingGroup.look,
    choices: [
      (value: 0, label: EffectSettingLabel.circle),
      (value: 1, label: EffectSettingLabel.heart),
      (value: 2, label: EffectSettingLabel.star),
      (value: 3, label: EffectSettingLabel.triangle),
      (value: 4, label: EffectSettingLabel.diamond),
      (value: 5, label: EffectSettingLabel.hexagon),
    ],
    defaultValue: 0,
  ),
];

const _paintSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.brushSize,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 3,
  ),
];

const _pencilSketchSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.density,
    label: EffectSettingLabel.density,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
  _outline,
];

const _neonEdgesSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.width,
    label: EffectSettingLabel.width,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 3,
  ),
  _singleColor,
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF00E5FF,
    shownWhen: _whenSingleColor,
  ),
];

const _asciiSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 3,
  ),
  _singleColor,
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF33FF66,
    shownWhen: _whenSingleColor,
  ),
];

const _stainedGlassSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2.5,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.outline,
    label: EffectSettingLabel.outline,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.3,
    max: 3,
  ),
];

const _thermalSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
];

const _nightVisionSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF1AFF26,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.grain,
    label: EffectSettingLabel.grain,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 3,
  ),
];

const _xRaySettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFC7E6FF,
  ),
];

/// The hologram's beam colour, cyan-blue by default; how dark the gaps
/// between its scanlines are and how far its colours part; and how strongly
/// its band rolls through and it flickers. Each goes from none to twice the
/// default, and even at twice the default it does not flash; see the native
/// `HologramVideoEffect`.
const _hologramSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFF40D0FF,
  ),
  EffectSliderSetting(
    key: VideoEffectParams.scanlines,
    label: EffectSettingLabel.scanlines,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 2,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.fringe,
    label: EffectSettingLabel.fringes,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 2,
  ),
  EffectSliderSetting(
    key: VideoEffectParams.flicker,
    label: EffectSettingLabel.flicker,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    max: 2,
  ),
];

/// How deep the emboss presses the picture into its plate, from flat to
/// twice the default; see the native `EmbossVideoEffect`.
const _embossSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.depth,
    label: EffectSettingLabel.depth,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 2,
  ),
];

/// How faint an outline the blueprint still draws, and how close together
/// its grid lines lie, from half to twice the default; see the native
/// `BlueprintVideoEffect`.
const _blueprintSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.density,
    label: EffectSettingLabel.density,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 2,
  ),
];

const _popArtSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.grid,
    label: EffectSettingLabel.grid,
    group: EffectSettingGroup.look,
    defaultValue: 2,
    min: 1,
    max: 4,
    divisions: 3,
    unit: EffectSliderUnit.count,
  ),
];

const _paperCutSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.layers,
    label: EffectSettingLabel.layers,
    group: EffectSettingGroup.look,
    defaultValue: 4,
    min: 2,
    max: 8,
    divisions: 6,
    unit: EffectSliderUnit.count,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.shadow,
    label: EffectSettingLabel.shadow,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.3,
    max: 2.5,
  ),
];

/// How large an effect's tiles are: stitches or bricks.
const _tileSize = EffectSliderSetting(
  key: EffectSettingKeys.size,
  label: EffectSettingLabel.size,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.5,
  max: 3,
);

const _crossStitchSettings = <EffectSetting>[
  _tileSize,
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFF0EBDB,
  ),
];

const _bricksSettings = <EffectSetting>[_tileSize];

/// How far apart in time the echo's copies are, from 40% to three times the
/// default tenth of a second.
const _echoSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.spacing,
    label: EffectSettingLabel.spacing,
    group: EffectSettingGroup.timing,
    defaultValue: 1,
    min: 0.4,
    max: 3,
  ),
];

/// How far back the time split's green and blue lag, from a frame and two to
/// three times the default three and six frames, or the time mirror's mirrored
/// half, from four frames to three times the default twelve.
const _timeSplitSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.delay,
    label: EffectSettingLabel.delay,
    group: EffectSettingGroup.timing,
    defaultValue: 1,
    min: 0.34,
    max: 3,
  ),
];

/// How far back the trails reach, and how bright a part must be to leave
/// one.
const _longExposureSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.length,
    label: EffectSettingLabel.length,
    group: EffectSettingGroup.timing,
    defaultValue: 1,
    min: 0.5,
    max: 3,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
];

/// How small a change counts as movement.
const _motionOnlySettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
];

/// Which way across the picture leads further back in time.
const _timeWarpSettings = <EffectSetting>[
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.look,
    choices: [
      (value: 0, label: EffectSettingLabel.down),
      (value: 1, label: EffectSettingLabel.up),
      (value: 2, label: EffectSettingLabel.right),
      (value: 3, label: EffectSettingLabel.left),
    ],
    defaultValue: 0,
  ),
];

/// How far apart in time the clones follow, from 40% to 1.8 times the default
/// sixth of a second, and how small a difference from the background counts
/// as part of a clone. Six clones at the widest spacing reach 54 frames back,
/// within what the Android preview keeps at any clip speed.
const _cloneTrailSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.spacing,
    label: EffectSettingLabel.spacing,
    group: EffectSettingGroup.timing,
    defaultValue: 1,
    min: 0.4,
    max: 1.8,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
];

/// How bright a pixel must be to be sorted, how long the streaks are, as a
/// share of the default quarter of the frame, and which way they run from
/// dark to bright.
const _pixelSortSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.sensitivity,
    label: EffectSettingLabel.sensitivity,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.length,
    label: EffectSettingLabel.length,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.3,
    max: 2,
  ),
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.look,
    choices: [
      (value: 0, label: EffectSettingLabel.down),
      (value: 1, label: EffectSettingLabel.up),
      (value: 2, label: EffectSettingLabel.right),
      (value: 3, label: EffectSettingLabel.left),
    ],
    defaultValue: 0,
  ),
];

/// The colour the deep fried look pushes the picture towards, red-orange by
/// default; how large its compression blocks are, from half to three times
/// the default of 45 across the shorter side; and how much grain it adds, up
/// to three times the default. A block never gets smaller than 8 of the
/// video's own pixels, as no re-save of the video could have finer blocks, so
/// on a 480p classic Vine the sizes below 0.75 draw the same blocks. See the
/// native `DeepFriedVideoEffect`.
const _deepFriedSettings = <EffectSetting>[
  EffectColorSetting(
    key: EffectSettingKeys.color,
    label: EffectSettingLabel.color,
    group: EffectSettingGroup.look,
    defaultColor: 0xFFFF5914,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.size,
    label: EffectSettingLabel.size,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    min: 0.5,
    max: 3,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.grain,
    label: EffectSettingLabel.grain,
    group: EffectSettingGroup.look,
    defaultValue: 1,
    max: 3,
  ),
];

/// How much of the frame the pixel stretch's streaks cover before its cut line
/// drifts, from a fifth to four fifths; which way they run from the cut line,
/// down, up, right or left; and how fast the cut line drifts, from holding
/// still to twice the default pace. The cut line drifts up to 5% of the frame
/// either way. See the native `PixelStretchVideoEffect`.
const _pixelStretchSettings = <EffectSetting>[
  EffectSliderSetting(
    key: EffectSettingKeys.reach,
    label: EffectSettingLabel.reach,
    group: EffectSettingGroup.look,
    defaultValue: 0.5,
    min: 0.2,
    max: 0.8,
  ),
  EffectChoiceSetting(
    key: EffectSettingKeys.direction,
    label: EffectSettingLabel.direction,
    group: EffectSettingGroup.look,
    choices: [
      (value: 0, label: EffectSettingLabel.down),
      (value: 1, label: EffectSettingLabel.up),
      (value: 2, label: EffectSettingLabel.right),
      (value: 3, label: EffectSettingLabel.left),
    ],
    defaultValue: 0,
  ),
  EffectSliderSetting(
    key: EffectSettingKeys.speed,
    label: EffectSettingLabel.speed,
    group: EffectSettingGroup.motion,
    defaultValue: 1,
    max: 2,
  ),
];

/// The settings of a built-in effect: what its `VideoEffect.params` shape.
/// Controls for the timing of a recurring hit only show off the beat.
List<EffectSetting> _builtInSettingsOf(VideoEffectType type) => switch (type) {
  VideoEffectType.glitch => const [_frequency, _distance],
  VideoEffectType.rgbSplit => const [_distance, _builtInSpeed],
  VideoEffectType.vhs => const [_scanlines, _noise],
  VideoEffectType.tvStatic => const [_noise, _grainSize],
  VideoEffectType.oldFilm => const [_sepia, _flicker, _vignette],
  VideoEffectType.pixelate => const [_pixelSize],
  VideoEffectType.pixelPulse => const [_pulseTempo],
  VideoEffectType.strobe => const [_strobeTempo],
  VideoEffectType.negativeFlash => const [_flashLength],
  VideoEffectType.vignette => const [_builtInSize],
  VideoEffectType.blockGlitch => const [_frequency, _blockSize],
  VideoEffectType.filmGrain => const [_grainSize],
  VideoEffectType.signalInterference => const [_frequency],
  VideoEffectType.crt => const [_scanlineDensity],
  VideoEffectType.shake => const [_distance, _shakeSpeed],
  VideoEffectType.zoomPulse => const [_pulseTempo],
  VideoEffectType.mirror => const [_mirrorDirection],
  VideoEffectType.wave => const [_wavelength, _builtInSpeed],
  VideoEffectType.glow => const [_glowThreshold, _glowRadius],
  VideoEffectType.kaleidoscope || VideoEffectType.splitScreen => const [],
};

/// How often a glitch bursts, from only its opening burst to two and a half
/// times as often.
const _frequency = EffectSliderSetting(
  key: VideoEffectParams.frequency,
  label: EffectSettingLabel.frequency,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  max: 2.5,
  shownWhen: _whenNotOnBeat,
);

/// How far a glitch, an RGB split or a shake jumps.
const _distance = EffectSliderSetting(
  key: VideoEffectParams.distance,
  label: EffectSettingLabel.distance,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 3,
);

/// How fast an RGB split swaps sides or a wave rolls.
const _builtInSpeed = EffectSliderSetting(
  key: VideoEffectParams.speed,
  label: EffectSettingLabel.speed,
  group: EffectSettingGroup.motion,
  defaultValue: 1,
  min: 0.25,
  max: 3,
  shownWhen: _whenNotOnBeat,
);

/// How fast a shake moves on: below 1 it holds each spot for longer.
const _shakeSpeed = EffectSliderSetting(
  key: VideoEffectParams.speed,
  label: EffectSettingLabel.speed,
  group: EffectSettingGroup.motion,
  defaultValue: 1,
  min: 0.25,
  shownWhen: _whenNotOnBeat,
);

/// How often a pulse repeats.
const _pulseTempo = EffectSliderSetting(
  key: VideoEffectParams.tempo,
  label: EffectSettingLabel.tempo,
  group: EffectSettingGroup.motion,
  defaultValue: 1,
  min: 0.5,
  max: 2,
  shownWhen: _whenNotOnBeat,
);

/// How often the strobe flashes: twice a second at 1, up to eight at 4.
const _strobeTempo = EffectSliderSetting(
  key: VideoEffectParams.tempo,
  label: EffectSettingLabel.tempo,
  group: EffectSettingGroup.motion,
  defaultValue: 1,
  min: 0.5,
  max: 4,
  shownWhen: _whenNotOnBeat,
);

const _scanlines = EffectSliderSetting(
  key: VideoEffectParams.scanlines,
  label: EffectSettingLabel.scanlines,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 3,
);

const _noise = EffectSliderSetting(
  key: VideoEffectParams.noise,
  label: EffectSettingLabel.grain,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 3,
);

const _grainSize = EffectSliderSetting(
  key: VideoEffectParams.grainSize,
  label: EffectSettingLabel.grainSize,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 4,
);

const _sepia = EffectSliderSetting(
  key: VideoEffectParams.sepia,
  label: EffectSettingLabel.sepia,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  max: 1.5,
);

const _flicker = EffectSliderSetting(
  key: VideoEffectParams.flicker,
  label: EffectSettingLabel.flicker,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  max: 1.25,
);

const _vignette = EffectSliderSetting(
  key: VideoEffectParams.vignette,
  label: EffectSettingLabel.vignette,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  max: 3,
);

const _pixelSize = EffectSliderSetting(
  key: VideoEffectParams.size,
  label: EffectSettingLabel.pixelSize,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 3,
);

/// How large the clear middle of the vignette is.
const _builtInSize = EffectSliderSetting(
  key: VideoEffectParams.size,
  label: EffectSettingLabel.size,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 3,
);

// Beat-synced negative hits keep the default hold for their intensity.
// Custom lengths shift recovery timing on fractional frame rates. Keep this
// setting for continuous playback, including values saved before On the beat
// was enabled.
const _flashLength = EffectSliderSetting(
  key: VideoEffectParams.length,
  label: EffectSettingLabel.length,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 3,
  shownWhen: _whenNotOnBeat,
);

const _blockSize = EffectSliderSetting(
  key: VideoEffectParams.blockSize,
  label: EffectSettingLabel.size,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 3,
);

const _scanlineDensity = EffectSliderSetting(
  key: VideoEffectParams.density,
  label: EffectSettingLabel.density,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 3,
);

/// Whether the mirror reflects its left half across or its top half down.
const _mirrorDirection = EffectChoiceSetting(
  key: VideoEffectParams.vertical,
  label: EffectSettingLabel.direction,
  group: EffectSettingGroup.look,
  choices: [
    (value: 0, label: EffectSettingLabel.horizontalOption),
    (value: 1, label: EffectSettingLabel.verticalOption),
  ],
  defaultValue: 0,
);

const _wavelength = EffectSliderSetting(
  key: VideoEffectParams.wavelength,
  label: EffectSettingLabel.wavelength,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.25,
  max: 3,
);

/// How readily the glow glows: higher glows from darker parts on.
const _glowThreshold = EffectSliderSetting(
  key: VideoEffectParams.threshold,
  label: EffectSettingLabel.sensitivity,
  group: EffectSettingGroup.look,
  defaultValue: 0.5,
);

const _glowRadius = EffectSliderSetting(
  key: VideoEffectParams.radius,
  label: EffectSettingLabel.size,
  group: EffectSettingGroup.look,
  defaultValue: 1,
  min: 0.3,
  max: 3,
);
