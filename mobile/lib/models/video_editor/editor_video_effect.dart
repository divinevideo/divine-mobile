// ABOUTME: A video effect placed on the editor timeline, with a stable id so
// ABOUTME: the timeline can move, trim, edit and delete it.

import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/extensions/effect_shape_mask.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/effect_center_path.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_sound_band.dart';
import 'package:openvine/models/video_editor/heartbeat_pulse.dart';
import 'package:openvine/models/video_editor/hit_timing_settings.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show
        CustomVideoEffect,
        LayerShapeMask,
        VideoEffect,
        VideoEffectParams,
        VideoEffectStrengthCurve,
        VideoEffectStrengthPoint,
        VideoEffectType;

/// The id Divine's echo trail is registered under with pro_video_editor, by
/// the native `EchoVideoEffect` on Android, iOS and macOS (#9708).
const echoVideoEffectId = 'divine.echo';

/// The ids Divine's other effects built on earlier frames are registered
/// under with pro_video_editor, by the native `TimeVideoEffects` on Android,
/// iOS and macOS. Like the echo trail, each reads earlier source frames of the
/// same clip; see [EditorEffectCategory.time].
const timeSplitVideoEffectId = 'divine.timeSplit';
const timeMirrorVideoEffectId = 'divine.timeMirror';
const lenticularVideoEffectId = 'divine.lenticular';
const longExposureVideoEffectId = 'divine.longExposure';
const motionOnlyVideoEffectId = 'divine.motionOnly';
const stutterVideoEffectId = 'divine.stutter';
const timeWarpVideoEffectId = 'divine.timeWarp';
const cloneTrailVideoEffectId = 'divine.cloneTrail';
const tapeRewindVideoEffectId = 'divine.tapeRewind';

/// The id Divine's datamosh is registered under with pro_video_editor, by the
/// native `DatamoshVideoEffect` on Android, iOS and macOS. The picker lists it
/// with the glitches, but like the Time effects it reads earlier source frames
/// of the same clip; see [EditorEffectType.readsEarlierFrames].
const datamoshVideoEffectId = 'divine.datamosh';

/// The id Divine's pixel sort is registered under with pro_video_editor, by
/// the native `PixelSortVideoEffect` on Android, iOS and macOS.
const pixelSortVideoEffectId = 'divine.pixelSort';

/// The id Divine's deep fried look is registered under with pro_video_editor,
/// by the native `DeepFriedVideoEffect` on Android, iOS and macOS.
const deepFriedVideoEffectId = 'divine.deepFried';

/// The id Divine's pixel stretch is registered under with pro_video_editor,
/// by the native `PixelStretchVideoEffect` on Android, iOS and macOS. Its cut
/// line drifts over its window and back; see [loopingEffectWindowUs].
const pixelStretchVideoEffectId = 'divine.pixelStretch';

/// The id Divine's fisheye is registered under with pro_video_editor, by the
/// native `FisheyeVideoEffect` on Android, iOS and macOS.
const fisheyeVideoEffectId = 'divine.fisheye';

/// The id Divine's pinch is registered under with pro_video_editor, by the
/// native `FisheyeVideoEffect` on Android, iOS and macOS, which draws the
/// fisheye's bulge turned the other way round.
const pinchVideoEffectId = 'divine.pinch';

/// The id Divine's glass drops are registered under with pro_video_editor, by
/// the native `DropsVideoEffect` on Android, iOS and macOS.
const dropsVideoEffectId = 'divine.drops';

/// The id Divine's light leak is registered under with pro_video_editor, by
/// the native `LightLeakVideoEffect` on Android, iOS and macOS.
const lightLeakVideoEffectId = 'divine.lightLeak';

/// The id Divine's light rays are registered under with pro_video_editor, by
/// the native `LightRaysVideoEffect` on Android, iOS and macOS.
const lightRaysVideoEffectId = 'divine.lightRays';

/// The id Divine's anamorphic streaks are registered under with
/// pro_video_editor, by the native `AnamorphicVideoEffect` on Android, iOS
/// and macOS.
const anamorphicVideoEffectId = 'divine.anamorphic';

/// The id Divine's prism rainbow is registered under with pro_video_editor, by
/// the native `PrismVideoEffect` on Android, iOS and macOS.
const prismVideoEffectId = 'divine.prism';

/// The id Divine's window light is registered under with pro_video_editor, by
/// the native `WindowLightVideoEffect` on Android, iOS and macOS.
const windowLightVideoEffectId = 'divine.windowLight';

/// The id Divine's spotlight is registered under with pro_video_editor, by the
/// native `SpotlightVideoEffect` on Android, iOS and macOS.
const spotlightVideoEffectId = 'divine.spotlight';

/// The id Divine's disco lights are registered under with pro_video_editor,
/// by the native `DiscoVideoEffect` on Android, iOS and macOS.
const discoVideoEffectId = 'divine.disco';

/// The id Divine's laser show is registered under with pro_video_editor, by
/// the native `LaserVideoEffect` on Android, iOS and macOS.
const laserVideoEffectId = 'divine.laser';

/// The id Divine's lightning is registered under with pro_video_editor, by
/// the native `LightningVideoEffect` on Android, iOS and macOS.
const lightningVideoEffectId = 'divine.lightning';

/// The id Divine's lens flare is registered under with pro_video_editor, by
/// the native `LensFlareVideoEffect` on Android, iOS and macOS.
const lensFlareVideoEffectId = 'divine.lensFlare';

/// The id Divine's police lights are registered under with pro_video_editor,
/// by the native `PoliceLightsVideoEffect` on Android, iOS and macOS.
const policeLightsVideoEffectId = 'divine.policeLights';

/// The id Divine's aurora is registered under with pro_video_editor, by the
/// native `AuroraVideoEffect` on Android, iOS and macOS.
const auroraVideoEffectId = 'divine.aurora';

/// The id Divine's firelight is registered under with pro_video_editor, by
/// the native `FirelightVideoEffect` on Android, iOS and macOS.
const firelightVideoEffectId = 'divine.firelight';

/// The id Divine's black light is registered under with pro_video_editor, by
/// the native `BlackLightVideoEffect` on Android, iOS and macOS.
const blackLightVideoEffectId = 'divine.blackLight';

/// The id Divine's instant photo is registered under with pro_video_editor, by
/// the native `InstantPhotoVideoEffect` on Android, iOS and macOS.
const instantPhotoVideoEffectId = 'divine.instantPhoto';

/// The id Divine's webcam is registered under with pro_video_editor, by the
/// native `WebcamVideoEffect` on Android, iOS and macOS.
const webcamVideoEffectId = 'divine.webcam';

/// The id Divine's broken screen is registered under with pro_video_editor, by
/// the native `BrokenScreenVideoEffect` on Android, iOS and macOS.
const brokenScreenVideoEffectId = 'divine.brokenScreen';

/// The id Divine's digital rain is registered under with pro_video_editor, by
/// the native `DigitalRainVideoEffect` on Android, iOS and macOS.
const digitalRainVideoEffectId = 'divine.digitalRain';

/// The id Divine's chalkboard is registered under with pro_video_editor, by
/// the native `ChalkboardVideoEffect` on Android, iOS and macOS.
const chalkboardVideoEffectId = 'divine.chalkboard';

/// The id Divine's underwater is registered under with pro_video_editor, by
/// the native `UnderwaterVideoEffect` on Android, iOS and macOS.
const underwaterVideoEffectId = 'divine.underwater';

/// The id Divine's black hole is registered under with pro_video_editor, by
/// the native `BlackHoleVideoEffect` on Android, iOS and macOS.
const blackHoleVideoEffectId = 'divine.blackHole';

/// The id Divine's insect eye is registered under with pro_video_editor, by
/// the native `InsectEyeVideoEffect` on Android, iOS and macOS.
const insectEyeVideoEffectId = 'divine.insectEye';

/// The id Divine's star glint is registered under with pro_video_editor, by
/// the native `StarGlintVideoEffect` on Android, iOS and macOS.
const starGlintVideoEffectId = 'divine.starGlint';

/// The id Divine's 3D tilt is registered under with pro_video_editor, by the
/// native `Tilt3dVideoEffect` on Android, iOS and macOS.
const tilt3dVideoEffectId = 'divine.tilt3d';

/// The id Divine's frozen window is registered under with pro_video_editor, by
/// the native `FrozenWindowVideoEffect` on Android, iOS and macOS.
const frozenWindowVideoEffectId = 'divine.frozenWindow';

/// The id Divine's pixel dust is registered under with pro_video_editor, by the
/// native `PixelDustVideoEffect` on Android, iOS and macOS.
const pixelDustVideoEffectId = 'divine.pixelDust';

/// The id Divine's robot vision is registered under with pro_video_editor, by
/// the native `RobotVisionVideoEffect` on Android, iOS and macOS.
const robotVisionVideoEffectId = 'divine.robotVision';

/// The id Divine's knitted look is registered under with pro_video_editor, by
/// the native `KnittedVideoEffect` on Android, iOS and macOS.
const knittedVideoEffectId = 'divine.knitted';

/// The id Divine's line relief is registered under with pro_video_editor, by
/// the native `LineReliefVideoEffect` on Android, iOS and macOS.
const lineReliefVideoEffectId = 'divine.lineRelief';

/// The id Divine's funhouse mirror is registered under with pro_video_editor,
/// by the native `FunhouseMirrorVideoEffect` on Android, iOS and macOS.
const funhouseMirrorVideoEffectId = 'divine.funhouseMirror';

/// The id Divine's mirror lake is registered under with pro_video_editor, by
/// the native `MirrorLakeVideoEffect` on Android, iOS and macOS.
const mirrorLakeVideoEffectId = 'divine.mirrorLake';

/// The id Divine's frost is registered under with pro_video_editor, by the
/// native `FrostVideoEffect` on Android, iOS and macOS.
const frostVideoEffectId = 'divine.frost';

/// The id Divine's neon frame is registered under with pro_video_editor, by the
/// native `NeonFrameVideoEffect` on Android, iOS and macOS.
const neonFrameVideoEffectId = 'divine.neonFrame';

/// The id Divine's passing car is registered under with pro_video_editor, by
/// the native `PassingCarVideoEffect` on Android, iOS and macOS.
const passingCarVideoEffectId = 'divine.passingCar';

/// The id Divine's photo rain is registered under with pro_video_editor, by the
/// native `PhotoRainVideoEffect` on Android, iOS and macOS.
const photoRainVideoEffectId = 'divine.photoRain';

/// The id Divine's scratch art is registered under with pro_video_editor, by
/// the native `ScratchArtVideoEffect` on Android, iOS and macOS.
const scratchArtVideoEffectId = 'divine.scratchArt';

/// The id Divine's vinyl record is registered under with pro_video_editor, by
/// the native `VinylVideoEffect` on Android, iOS and macOS.
const vinylVideoEffectId = 'divine.vinyl';

/// The id Divine's sandstorm is registered under with pro_video_editor, by the
/// native `SandstormVideoEffect` on Android, iOS and macOS.
const sandstormVideoEffectId = 'divine.sandstorm';

/// The id Divine's day and night is registered under with pro_video_editor, by
/// the native `DayNightVideoEffect` on Android, iOS and macOS.
const dayNightVideoEffectId = 'divine.dayNight';

/// The id Divine's four seasons are registered under with pro_video_editor, by
/// the native `FourSeasonsVideoEffect` on Android, iOS and macOS.
const fourSeasonsVideoEffectId = 'divine.fourSeasons';

/// The id Divine's cube is registered under with pro_video_editor, by the
/// native `VideoCubeVideoEffect` on Android, iOS and macOS.
const videoCubeVideoEffectId = 'divine.videoCube';

/// The id Divine's burning motion is registered under with pro_video_editor, by
/// the native `BurningMotionVideoEffect` on Android, iOS and macOS.
const burningMotionVideoEffectId = 'divine.burningMotion';

/// The id Divine's emoji mosaic is registered under with pro_video_editor, by
/// the native `EmojiMosaicVideoEffect` on Android, iOS and macOS.
const emojiMosaicVideoEffectId = 'divine.emojiMosaic';

/// The id Divine's sand drawing is registered under with pro_video_editor, by
/// the native `SandDrawingVideoEffect` on Android, iOS and macOS.
const sandDrawingVideoEffectId = 'divine.sandDrawing';

/// The id Divine's snow cover is registered under with pro_video_editor, by the
/// native `SnowCoverVideoEffect` on Android, iOS and macOS.
const snowCoverVideoEffectId = 'divine.snowCover';

/// The id Divine's sparkler is registered under with pro_video_editor, by the
/// native `SparklerVideoEffect` on Android, iOS and macOS.
const sparklerVideoEffectId = 'divine.sparkler';

/// The id Divine's ghosts are registered under with pro_video_editor, by the
/// native `GhostsVideoEffect` on Android, iOS and macOS.
const ghostsVideoEffectId = 'divine.ghosts';

/// The id Divine's endless zoom is registered under with pro_video_editor, by the
/// native `EndlessZoomVideoEffect` on Android, iOS and macOS.
const endlessZoomVideoEffectId = 'divine.endlessZoom';

/// The id Divine's zoetrope is registered under with pro_video_editor, by the
/// native `ZoetropeVideoEffect` on Android, iOS and macOS.
const zoetropeVideoEffectId = 'divine.zoetrope';

/// The id Divine's doodle notebook is registered under with pro_video_editor, by the
/// native `DoodleNotebookVideoEffect` on Android, iOS and macOS.
const doodleNotebookVideoEffectId = 'divine.doodleNotebook';

/// The id Divine's heart bokeh is registered under with pro_video_editor, by the
/// native `HeartBokehVideoEffect` on Android, iOS and macOS.
const heartBokehVideoEffectId = 'divine.heartBokeh';

/// The id Divine's confetti cannon is registered under with pro_video_editor, by the
/// native `ConfettiCannonVideoEffect` on Android, iOS and macOS.
const confettiCannonVideoEffectId = 'divine.confettiCannon';

/// The ids Divine's falling and floating particles are registered under with
/// pro_video_editor, one per style, all drawn by the native
/// `ParticlesVideoEffect` on Android, iOS and macOS.
const snowVideoEffectId = 'divine.snow';
const confettiVideoEffectId = 'divine.confetti';
const heartsVideoEffectId = 'divine.hearts';
const sparklesVideoEffectId = 'divine.sparkles';
const rainVideoEffectId = 'divine.rain';
const leavesVideoEffectId = 'divine.leaves';
const blossomsVideoEffectId = 'divine.blossoms';
const bubblesVideoEffectId = 'divine.bubbles';
const bokehVideoEffectId = 'divine.bokeh';
const notesVideoEffectId = 'divine.notes';
const starsVideoEffectId = 'divine.stars';
const firefliesVideoEffectId = 'divine.fireflies';
const embersVideoEffectId = 'divine.embers';
const moneyVideoEffectId = 'divine.money';
const balloonsVideoEffectId = 'divine.balloons';
const fireworksVideoEffectId = 'divine.fireworks';
const fogVideoEffectId = 'divine.fog';
const butterfliesVideoEffectId = 'divine.butterflies';
const flamesVideoEffectId = 'divine.flames';
const shootingStarsVideoEffectId = 'divine.shootingStars';
const paperPlanesVideoEffectId = 'divine.paperPlanes';
const streamersVideoEffectId = 'divine.streamers';
const dandelionsVideoEffectId = 'divine.dandelions';
const batsVideoEffectId = 'divine.bats';
const starFlightVideoEffectId = 'divine.starFlight';
const colorPowderVideoEffectId = 'divine.colorPowder';

/// The id Divine's emoji rain is registered under with pro_video_editor, by
/// the native `EmojiRainVideoEffect` on Android, iOS and macOS. Unlike the
/// other particles it reads a picture, the emoji the creator picked; see
/// `EffectEmojiSetting`.
const emojiRainVideoEffectId = 'divine.emojiRain';

/// The id Divine's tilt-shift is registered under with pro_video_editor, by
/// the native `TiltShiftVideoEffect` on Android, iOS and macOS.
const tiltShiftVideoEffectId = 'divine.tiltShift';

/// The id Divine's swirl is registered under with pro_video_editor, by the
/// native `SwirlVideoEffect` on Android, iOS and macOS.
const swirlVideoEffectId = 'divine.swirl';

/// The id Divine's ripple is registered under with pro_video_editor, by the
/// native `RippleVideoEffect` on Android, iOS and macOS.
const rippleVideoEffectId = 'divine.ripple';

/// The id Divine's fluted glass is registered under with pro_video_editor, by
/// the native `FlutedGlassVideoEffect` on Android, iOS and macOS.
const flutedGlassVideoEffectId = 'divine.flutedGlass';

/// The id Divine's frosted glass is registered under with pro_video_editor,
/// by the native `FrostedGlassVideoEffect` on Android, iOS and macOS.
const frostedGlassVideoEffectId = 'divine.frostedGlass';

/// The ids Divine's tunnels are registered under with pro_video_editor, the
/// plain one and the spiral one, both drawn by the native `TunnelVideoEffect`
/// on Android, iOS and macOS.
const tunnelVideoEffectId = 'divine.tunnel';
const spiralTunnelVideoEffectId = 'divine.spiralTunnel';

/// The id Divine's heat haze is registered under with pro_video_editor, by
/// the native `HeatHazeVideoEffect` on Android, iOS and macOS.
const heatHazeVideoEffectId = 'divine.heatHaze';

/// The id Divine's shattered glass is registered under with
/// pro_video_editor, by the native `ShatteredGlassVideoEffect` on Android, iOS
/// and macOS.
const shatteredGlassVideoEffectId = 'divine.shatteredGlass';

/// The id Divine's tiny planet is registered under with pro_video_editor, by
/// the native `TinyPlanetVideoEffect` on Android, iOS and macOS. Its spin is
/// timed to its window (see [loopingEffectWindowUs]); it does not flash.
const tinyPlanetVideoEffectId = 'divine.tinyPlanet';

/// The id Divine's zoom blur is registered under with pro_video_editor, by
/// the native `ZoomBlurVideoEffect` on Android, iOS and macOS.
const zoomBlurVideoEffectId = 'divine.zoomBlur';

/// The id Divine's spin blur is registered under with pro_video_editor, by
/// the native `SpinBlurVideoEffect` on Android, iOS and macOS.
const spinBlurVideoEffectId = 'divine.spinBlur';

/// The id Divine's handheld sway is registered under with pro_video_editor,
/// by the native `HandheldSwayVideoEffect` on Android, iOS and macOS, which
/// move the picture the way the Dart `HandheldSway` does.
const handheldSwayVideoEffectId = 'divine.handheldSway';

/// The id Divine's speed lines are registered under with pro_video_editor, by
/// the native `SpeedLinesVideoEffect` on Android, iOS and macOS.
const speedLinesVideoEffectId = 'divine.speedLines';

/// The ids Divine's bass hits are registered under with pro_video_editor, the
/// shockwave and the subwoofer, both drawn by the native `BassHitVideoEffect`
/// on Android, iOS and macOS.
const shockwaveVideoEffectId = 'divine.shockwave';
const subwooferVideoEffectId = 'divine.subwoofer';

/// The ids of the bass hits.
const Set<String> bassHitVideoEffectIds = {
  shockwaveVideoEffectId,
  subwooferVideoEffectId,
};

/// The id Divine's heartbeat is registered under with pro_video_editor, by
/// the native `HeartbeatVideoEffect` on Android, iOS and macOS, which pump the
/// picture the way the Dart `HeartbeatPulse` does. It hits as the bass hits
/// do; see [EditorEffectType.hitTiming].
const heartbeatVideoEffectId = 'divine.heartbeat';

/// The id Divine's slow zoom is registered under with pro_video_editor, by
/// the native `SlowZoomVideoEffect` on Android, iOS and macOS, which zoom the
/// picture the way the Dart `SlowZoom` does. It zooms once over its window;
/// see [loopingEffectWindowUs].
const slowZoomVideoEffectId = 'divine.slowZoom';

/// The ids Divine's blasts are registered under with pro_video_editor, one
/// per style, all drawn by the native `BlastVideoEffect` on Android, iOS and
/// macOS. Each flashes; see [isFlashingCustomVideoEffect].
const plasmaVideoEffectId = 'divine.plasma';
const energyWaveVideoEffectId = 'divine.energyWave';
const smokeBurstVideoEffectId = 'divine.smokeBurst';

/// The ids of the blasts.
const Set<String> blastVideoEffectIds = {
  plasmaVideoEffectId,
  energyWaveVideoEffectId,
  smokeBurstVideoEffectId,
};

/// The id Divine's comic look is registered under with pro_video_editor, by
/// the native `ComicVideoEffect` on Android, iOS and macOS.
const comicVideoEffectId = 'divine.comic';

/// The id Divine's 8-bit look is registered under with pro_video_editor, by
/// the native `EightBitVideoEffect` on Android, iOS and macOS.
const eightBitVideoEffectId = 'divine.eightBit';

/// The id Divine's camcorder home video is registered under with
/// pro_video_editor, by the native `CamcorderVideoEffect` on Android, iOS and
/// macOS, which draws its REC and date stamp from [dateStampGlyphsAsset].
const camcorderVideoEffectId = 'divine.camcorder';

/// The id Divine's early handheld console screen is registered under with
/// pro_video_editor, by the native `HandheldVideoEffect` on Android, iOS and
/// macOS.
const handheldVideoEffectId = 'divine.handheld';

/// The id Divine's film burn is registered under with pro_video_editor, by
/// the native `FilmBurnVideoEffect` on Android, iOS and macOS. It burns
/// through over its window (see [loopingEffectWindowUs]) and does not flash;
/// see [isFlashingCustomVideoEffect].
const filmBurnVideoEffectId = 'divine.filmBurn';

/// The id Divine's LED wall is registered under with pro_video_editor, by
/// the native `LedWallVideoEffect` on Android, iOS and macOS.
const ledWallVideoEffectId = 'divine.ledWall';

/// The id Divine's security cam is registered under with pro_video_editor,
/// by the native `CctvVideoEffect` on Android, iOS and macOS, which draws its
/// CAM 01 and its running timestamp from [dateStampGlyphsAsset].
const cctvVideoEffectId = 'divine.cctv';

/// The id Divine's red-cyan 3D look is registered under with
/// pro_video_editor, by the native `AnaglyphVideoEffect` on Android, iOS and
/// macOS.
const anaglyphVideoEffectId = 'divine.anaglyph';

/// The id Divine's two-ink print look is registered under with
/// pro_video_editor, by the native `RisoVideoEffect` on Android, iOS and
/// macOS.
const risoVideoEffectId = 'divine.riso';

/// The id Divine's watercolour is registered under with pro_video_editor, by
/// the native `PaintVideoEffect` on Android, iOS and macOS.
const watercolorVideoEffectId = 'divine.watercolor';

/// The id Divine's oil paint is registered under with pro_video_editor, by
/// the native `PaintVideoEffect` on Android, iOS and macOS.
const oilPaintVideoEffectId = 'divine.oilPaint';

/// The id Divine's pencil sketch is registered under with pro_video_editor,
/// by the native `PencilSketchVideoEffect` on Android, iOS and macOS.
const pencilSketchVideoEffectId = 'divine.pencilSketch';

/// The id Divine's glowing outlines are registered under with
/// pro_video_editor, by the native `NeonEdgesVideoEffect` on Android, iOS and
/// macOS.
const neonEdgesVideoEffectId = 'divine.neonEdges';

/// The id Divine's character art is registered under with pro_video_editor,
/// by the native `AsciiVideoEffect` on Android, iOS and macOS, which draws its
/// characters from [asciiGlyphsAsset].
const asciiVideoEffectId = 'divine.ascii';

/// The glyphs the ASCII effect draws: ten of 24x24 side by side, from the
/// emptiest to the fullest. `tools/generate_ascii_glyphs.dart` writes them.
/// The native `AsciiVideoEffect` reads the same asset, and the picker tile
/// binds it to `shaders/ascii.frag`.
const asciiGlyphsAsset = 'assets/effects/ascii_glyphs.png';

/// The id Divine's stained glass is registered under with pro_video_editor,
/// by the native `StainedGlassVideoEffect` on Android, iOS and macOS.
const stainedGlassVideoEffectId = 'divine.stainedGlass';

/// The id Divine's thermal camera view is registered under with
/// pro_video_editor, by the native `ThermalVideoEffect` on Android, iOS and
/// macOS.
const thermalVideoEffectId = 'divine.thermal';

/// The id Divine's night vision is registered under with pro_video_editor,
/// by the native `NightVisionVideoEffect` on Android, iOS and macOS.
const nightVisionVideoEffectId = 'divine.nightVision';

/// The id Divine's X-ray is registered under with pro_video_editor, by the
/// native `XRayVideoEffect` on Android, iOS and macOS.
const xRayVideoEffectId = 'divine.xray';

/// The id Divine's hologram is registered under with pro_video_editor, by the
/// native `HologramVideoEffect` on Android, iOS and macOS.
const hologramVideoEffectId = 'divine.hologram';

/// The id Divine's emboss is registered under with pro_video_editor, by the
/// native `EmbossVideoEffect` on Android, iOS and macOS.
const embossVideoEffectId = 'divine.emboss';

/// The id Divine's blueprint is registered under with pro_video_editor, by
/// the native `BlueprintVideoEffect` on Android, iOS and macOS.
const blueprintVideoEffectId = 'divine.blueprint';

/// The id Divine's pop art grid is registered under with pro_video_editor, by
/// the native `PopArtVideoEffect` on Android, iOS and macOS.
const popArtVideoEffectId = 'divine.popArt';

/// The id Divine's layered paper is registered under with pro_video_editor,
/// by the native `PaperCutVideoEffect` on Android, iOS and macOS.
const paperCutVideoEffectId = 'divine.paperCut';

/// The id Divine's embroidery is registered under with pro_video_editor, by
/// the native `CrossStitchVideoEffect` on Android, iOS and macOS.
const crossStitchVideoEffectId = 'divine.crossStitch';

/// The id Divine's toy brick mosaic is registered under with
/// pro_video_editor, by the native `BricksVideoEffect` on Android, iOS and
/// macOS.
const bricksVideoEffectId = 'divine.bricks';

/// The ids Divine's intros and outros are registered under with
/// pro_video_editor, an intro and an outro for each look but the countdown,
/// which only has an intro (see [IntroOutroLook.hasOutro]), all drawn by the
/// native `IntroOutroVideoEffect` on Android, iOS and macOS.
///
/// An intro reveals the picture over its window and an outro covers it, so a
/// new one is placed at the start or the end of the video; see
/// [EditorEffectType.placement]. Each always opens or closes all the way: its
/// intensity changes the structure of its look instead; see [IntroOutroLook].
const introFadeVideoEffectId = 'divine.introFade';
const outroFadeVideoEffectId = 'divine.outroFade';
const introCircleVideoEffectId = 'divine.introCircle';
const outroCircleVideoEffectId = 'divine.outroCircle';
const introCinemaVideoEffectId = 'divine.introCinema';
const outroCinemaVideoEffectId = 'divine.outroCinema';
const introCurtainVideoEffectId = 'divine.introCurtain';
const outroCurtainVideoEffectId = 'divine.outroCurtain';
const introFocusVideoEffectId = 'divine.introFocus';
const outroFocusVideoEffectId = 'divine.outroFocus';
const introTvVideoEffectId = 'divine.introTv';
const outroTvVideoEffectId = 'divine.outroTv';
const introCountdownVideoEffectId = 'divine.introCountdown';
const introGlitchVideoEffectId = 'divine.introGlitch';
const outroGlitchVideoEffectId = 'divine.outroGlitch';
const introPixelateVideoEffectId = 'divine.introPixelate';
const outroPixelateVideoEffectId = 'divine.outroPixelate';
const introShutterVideoEffectId = 'divine.introShutter';
const outroShutterVideoEffectId = 'divine.outroShutter';
const introBlindsVideoEffectId = 'divine.introBlinds';
const outroBlindsVideoEffectId = 'divine.outroBlinds';
const introEyesVideoEffectId = 'divine.introEyes';
const outroEyesVideoEffectId = 'divine.outroEyes';
const introInkVideoEffectId = 'divine.introInk';
const outroInkVideoEffectId = 'divine.outroInk';
const introZipperVideoEffectId = 'divine.introZipper';
const outroZipperVideoEffectId = 'divine.outroZipper';
const introBurnVideoEffectId = 'divine.introBurn';
const outroBurnVideoEffectId = 'divine.outroBurn';
const introFogVideoEffectId = 'divine.introFog';
const outroFogVideoEffectId = 'divine.outroFog';
const introWiperVideoEffectId = 'divine.introWiper';
const outroWiperVideoEffectId = 'divine.outroWiper';
const introScratchCardVideoEffectId = 'divine.introScratchCard';
const outroScratchCardVideoEffectId = 'divine.outroScratchCard';
const introBalloonsVideoEffectId = 'divine.introBalloons';
const outroBalloonsVideoEffectId = 'divine.outroBalloons';
const introCloudsVideoEffectId = 'divine.introClouds';
const outroCloudsVideoEffectId = 'divine.outroClouds';
const introPetalsVideoEffectId = 'divine.introPetals';
const outroPetalsVideoEffectId = 'divine.outroPetals';

/// How long a new intro or outro lasts, except a countdown (see
/// [countdownEffectDuration]); the timeline can trim it.
const introOutroEffectDuration = Duration(seconds: 1);

/// How long a new countdown lasts: half a second for each of its three
/// numbers. The timeline can trim it.
const countdownEffectDuration = Duration(milliseconds: 1500);

/// The ids Divine's colour-graded looks are registered under with
/// pro_video_editor, one per look, all drawn by the native `LookVideoEffect`
/// on Android, iOS and macOS from the look's table in [lookTableAssets].
const tealOrangeLookId = 'divine.look.tealOrange';
const warmFilmLookId = 'divine.look.warmFilm';
const slideFilmLookId = 'divine.look.slideFilm';
const coolFilmLookId = 'divine.look.coolFilm';
const matteLookId = 'divine.look.matte';
const bleachBypassLookId = 'divine.look.bleachBypass';
const crossProcessLookId = 'divine.look.crossProcess';
const goldenHourLookId = 'divine.look.goldenHour';
const moonlightLookId = 'divine.look.moonlight';
const silverLookId = 'divine.look.silver';
const infraredLookId = 'divine.look.infrared';
const horrorLookId = 'divine.look.horror';

/// The 33x33x33 lookup table each look maps colours through, by look id.
///
/// `tools/generate_looks.dart` writes them. The native `LookVideoEffect`
/// loads the same files under the same names, and the picker tile hands them
/// to `shaders/look.frag`.
const Map<String, String> lookTableAssets = {
  tealOrangeLookId: 'assets/looks/teal_orange.png',
  warmFilmLookId: 'assets/looks/warm_film.png',
  slideFilmLookId: 'assets/looks/slide_film.png',
  coolFilmLookId: 'assets/looks/cool_film.png',
  matteLookId: 'assets/looks/matte.png',
  bleachBypassLookId: 'assets/looks/bleach_bypass.png',
  crossProcessLookId: 'assets/looks/cross_process.png',
  goldenHourLookId: 'assets/looks/golden_hour.png',
  moonlightLookId: 'assets/looks/moonlight.png',
  silverLookId: 'assets/looks/silver.png',
  infraredLookId: 'assets/looks/infrared.png',
  horrorLookId: 'assets/looks/horror.png',
};

/// The id Divine's colour splash is registered under with pro_video_editor,
/// by the native `ColorSplashVideoEffect` on Android, iOS and macOS: the
/// picture in black and white except for one colour, which the user picks.
///
/// It is listed with the looks and, like them, grades the finished picture;
/// see [customVideoEffectsInRenderOrder].
const colorSplashVideoEffectId = 'divine.colorSplash';

/// The id Divine's cyberpunk look is registered under with pro_video_editor,
/// drawn, as the vaporwave look is, by the native `StylizedLookVideoEffect`
/// on Android, iOS and macOS: a grade with a glow, which a lookup table
/// cannot hold. Listed with the looks, both grade the finished picture; see
/// [customVideoEffectsInRenderOrder].
const cyberpunkVideoEffectId = 'divine.cyberpunk';

/// The id of Divine's vaporwave look, drawn by the same native class as
/// [cyberpunkVideoEffectId].
const vaporwaveVideoEffectId = 'divine.vaporwave';

/// The id Divine's rainbow cycle is registered under with pro_video_editor,
/// by the native `RainbowCycleVideoEffect` on Android, iOS and macOS. Its
/// hues turn a whole number of times over its window (see
/// [loopingEffectWindowUs]), and stand still in a window too short for a
/// whole turn, shorter than a second and two thirds, since a turn cut short
/// would jump back at every loop; its luminance never moves and it turns too
/// slowly for its reds to flash, so it is not a flashing effect.
const rainbowCycleVideoEffectId = 'divine.rainbowCycle';

/// A group of effects the effects picker lists together, by what they do to
/// the picture; see [EditorEffectType.category]. In picker order.
enum EditorEffectCategory {
  /// Old media: tape, film, old screens and games, 3D films.
  retro,

  /// The picture is redrawn in another medium (paint, pencil, print, paper,
  /// thread, bricks, glass, neon or characters), seen through another
  /// camera (thermal, night vision, X-ray), projected as a hologram,
  /// pressed into a metal plate or drawn up as a blueprint.
  art,

  /// The picture breaks up digitally.
  glitch,

  /// The picture is bent, mirrored, split or seen through a lens.
  distort,

  /// Light is added, taken away or flashed.
  light,

  /// The picture shakes, pulses or streaks.
  motion,

  /// The picture is built from earlier frames as well as the current one, so
  /// all but the time mirror and the zoetrope only show where something moves:
  /// trails, rainbow ghosts, held frames, bands from different moments.
  time,

  /// Things fall or float over the picture.
  particles,

  /// The colours are graded, as by a film stock or a colourist, styled with
  /// a glow, all but one turned black and white, or cycled round the colour
  /// wheel.
  looks,

  /// The picture is revealed at the start of the video: an intro.
  intro,

  /// The picture is covered at the end of the video: an outro.
  outro;

  /// The types listed under this category, in picker order.
  List<EditorEffectType> get types => [
    for (final type in EditorEffectType.values)
      if (type.category == this) type,
  ];
}

/// A group of effects only one of which may play at any moment; see
/// [EditorEffectType.exclusiveGroup] and [withoutExclusiveOverlaps].
enum EditorEffectExclusiveGroup {
  /// The effects that read earlier frames, the [EditorEffectCategory.time]
  /// ones and the datamosh (see [EditorEffectType.readsEarlierFrames]). A
  /// second one running with the first would read the first one's
  /// output in the Android export, but the unprocessed frames in the preview
  /// and the iOS export, so it would look different once exported; see
  /// [customVideoEffectsInRenderOrder] for how ones that follow each other
  /// keep apart.
  earlierFrames,
}

/// Where a new effect goes on the editor timeline; see
/// [EditorEffectType.placement] and [defaultVideoEffectWindow].
enum EditorEffectPlacement {
  /// Over the whole video.
  wholeVideo,

  /// At the start of the video, for [IntroOutroLook.startingDuration]: an
  /// intro.
  opening,

  /// At the end of the video, for [IntroOutroLook.startingDuration]: an
  /// outro.
  ending,
}

/// The look of an intro or outro, which an intro shares with the outro of the
/// same look; see [EditorEffectType.introOutroLook]. In picker order; the
/// index is what the shader branches on, in the native `IntroOutroVideoEffect`
/// and in the picker tile.
///
/// An intro or outro always opens or closes all the way. Its intensity, 0 to
/// 1, changes the structure of its look instead of how strong it is.
enum IntroOutroLook {
  /// To and from a colour: black at 0, through grey, to white at 1.
  fade,

  /// A shape around the middle, with a hard edge at 0 and a soft one at 1: a
  /// circle unless its setting picks another (see [IrisShape]).
  circle,

  /// Black bars closing from the edges of bands: one band at 0, the classic
  /// bars at the top and bottom, up to eight like a blind at 1.
  cinema,

  /// Red stage curtains drawn in from the sides, with three broad folds per
  /// curtain at 0 up to twelve fine ones at 1.
  curtain,

  /// A blur, slight at 0 and heavy at 1.
  focus,

  /// An old TV switching on or off: the picture opens out of a bright line,
  /// which grows out of a dot, or squashes into one, which shrinks into a dot
  /// and fades. The line glows thinly at 0 and widely at 1.
  tv,

  /// A film leader counting down 3, 2, 1 before the picture starts: an intro
  /// only (see [hasOutro]). Clean grey film at 0, sepia with dust, scratches
  /// and flicker at 1.
  countdown,

  /// The picture breaking into black blocks, which jump and split their
  /// colours as they go: squares at 0, thin slices at 1.
  glitch,

  /// The picture sharpening out of coarse pixels or dissolving into them, in
  /// steps: still 40 blocks across its shorter side at 0, only 4 at 1.
  pixelate,

  /// A camera shutter: dark blades with a thin highlight along their edges,
  /// each overlapping the next, spin open from the middle or shut over the
  /// picture. Five blades at 0, up to twelve at 1. Unlike the [circle], the
  /// opening between them is a turning polygon.
  shutter,

  /// Venetian blinds: dark slats, lit from above, turn open about their
  /// middles until they are lines and vanish, or turn shut over the picture,
  /// the top ones a little ahead of the lower ones. Six slats at 0, up to
  /// twenty at 1. Unlike the [cinema] bars, which slide shut from the edges
  /// of their bands, each slat turns in the middle of its own.
  blinds,

  /// The eyelids of whoever sees the picture: they open almost halfway, fall
  /// nearly shut again and open wide, or the other way round. The picture
  /// stays sharp at 0 and is heavily blurred at 1 until they are wide open.
  eyes,

  /// Ink running over white paper, which shows the picture where it has run:
  /// from one drop in the middle at 0, from seven at 1.
  ink,

  /// A zipper in denim: its slider runs down and the cloth parts behind it, or
  /// runs up and closes the cloth over the picture. Fine teeth at 0, chunky
  /// ones at 1.
  zipper,

  /// Paper burning up from the bottom, with a rim of embers and a charred
  /// edge: a blank sheet over the picture at the start of a video, the picture
  /// itself at its end. A thin glow at 0, a wide one at 1.
  burn,

  /// A window that fogs up, or that a hand wipes clear. Thin fog at 0, dense
  /// fog at 1.
  fog,

  /// A windshield that snows shut in small flakes at 0 and large ones at 1, or
  /// that a wiper clears in one pass at 0 and three at 1.
  wiper,

  /// The silver of a scratch card, which covers the picture or which a coin
  /// scratches off it: in nine fine strokes at 0, four broad ones at 1.
  scratchCard,

  /// A wall of balloons that rises in front of the picture, or off it: small
  /// ones at 0, large ones at 1.
  balloons,

  /// Clouds that close in front of the picture, or drift apart from its
  /// middle: small ones at 0, large ones at 1.
  clouds,

  /// Rose petals the wind lays down on the picture, or carries off it: small
  /// ones at 0, large ones at 1.
  petals;

  /// The intensity a newly picked intro or outro of this look starts at:
  /// black, a slightly soft circle, the classic two bars, medium folds, a
  /// medium blur, a slight glow, half-worn film, half-sliced blocks, medium
  /// pixels, seven blades, twelve slats, a medium blur behind the lids, three
  /// ink drops, medium teeth, a slightly wide glow, medium fog, two passes of
  /// the wiper, seven strokes of the coin, fairly large balloons, medium
  /// clouds and medium petals.
  double get startingIntensity => switch (this) {
    fade => 0,
    circle => 0.15,
    cinema => 0,
    curtain => 0.4,
    focus => 0.5,
    tv => 0.3,
    countdown => 0.5,
    glitch => 0.5,
    pixelate => 0.5,
    shutter => 0.3,
    blinds => 0.4,
    eyes => 0.5,
    ink => 0.35,
    zipper => 0.4,
    burn => 0.4,
    fog => 0.5,
    wiper => 0.35,
    scratchCard => 0.5,
    balloons => 0.6,
    clouds => 0.5,
    petals => 0.5,
  };

  /// Whether this look has an outro as well as an intro: every one but the
  /// countdown, which counts down to the picture and has nothing to count
  /// down to at the end of the video.
  bool get hasOutro => this != countdown;

  /// How long a new intro or outro of this look lasts: a second, and a
  /// countdown half a second for each number.
  Duration get startingDuration =>
      this == countdown ? countdownEffectDuration : introOutroEffectDuration;
}

/// The shape the circle look opens and closes in, stored with the effect
/// under [EffectSettingKeys.iris]; the index is what the shader branches on.
/// One saved without it, before there were shapes, is a circle.
///
/// The mask editor's shapes (see `editorMaskShapes`) but the rectangle, the
/// speech bubble and the linear edge.
enum IrisShape {
  circle,
  heart,
  star,
  triangle,
  diamond,
  hexagon,
}

/// What an editor effect looks like: one of pro_video_editor's built-in
/// effects, or one Divine implements natively and registers with it.
@immutable
class EditorEffectType {
  /// A built-in pro_video_editor effect.
  const EditorEffectType.builtIn(VideoEffectType this.builtIn)
    : customId = null,
      remoteShader = null;

  /// An effect Divine registered with pro_video_editor under [customId].
  const EditorEffectType.custom(String this.customId)
    : builtIn = null,
      remoteShader = null;

  /// The loaded shader effect the catalog names [customId], in the version
  /// [remoteShader].
  const EditorEffectType.shader(
    String this.customId,
    RemoteShader this.remoteShader,
  ) : builtIn = null;

  /// The type of [effect], a loaded shader effect in the version it stores, or
  /// `null` for one this build does not know.
  static EditorEffectType? ofCustom(CustomVideoEffect effect) {
    if (!isRemoteShaderId(effect.id) && effect.id != shaderFileRendererId) {
      return byName(effect.id);
    }
    final shader = RemoteShader.ofEffect(effect);
    return shader == null ? null : EditorEffectType.shader(effect.id, shader);
  }

  /// Reads a type written by [name], or `null` for one this build does not
  /// know. Every remote look is known, by its id alone (see [isRemoteLook]),
  /// and so is every loaded shader effect, but without its [remoteShader]:
  /// what it is only the catalog or an effect on the timeline says.
  static EditorEffectType? byName(String name) {
    if (isRemoteLookId(name) || isRemoteShaderId(name)) {
      return EditorEffectType.custom(name);
    }
    for (final type in values) {
      if (type.name == name) return type;
    }
    return null;
  }

  /// The echo trail: moving subjects leave fading copies (#9708).
  static const echo = EditorEffectType.custom(echoVideoEffectId);

  /// Time split: red shows the current frame, green the frame 100 ms earlier
  /// and blue the one 200 ms earlier, so still parts keep their colours and
  /// moving parts get rainbow ghosts, all the time or on the beat.
  static const timeSplit = EditorEffectType.custom(timeSplitVideoEffectId);

  /// Time mirror: the right half of the picture is the left half mirrored, as
  /// it was a moment ago, so it does the same thing a little later.
  static const timeMirror = EditorEffectType.custom(timeMirrorVideoEffectId);

  /// Lenticular card: the picture on a ribbed postcard that tilts to and fro
  /// between now and a moment ago.
  static const lenticular = EditorEffectType.custom(lenticularVideoEffectId);

  /// Long exposure: bright parts leave trails, so a torch or a sparkler can
  /// paint light in a dark room.
  static const longExposure = EditorEffectType.custom(
    longExposureVideoEffectId,
  );

  /// Motion only: still parts go dark and moving parts glow, from the
  /// difference to the frame before.
  static const motionOnly = EditorEffectType.custom(motionOnlyVideoEffectId);

  /// Stutter: the picture holds frames, so it plays at 6 to 12 frames a
  /// second, all through its window or for a moment on each beat.
  static const stutter = EditorEffectType.custom(stutterVideoEffectId);

  /// Time warp: each band of the picture, top to bottom, comes from a moment
  /// further back, so moving people bend and stretch, as in a slit-scan.
  static const timeWarp = EditorEffectType.custom(timeWarpVideoEffectId);

  /// Clone trail: solid copies of the moving parts follow them a fixed time
  /// apart, so a person walking leaves a row of clones behind.
  static const cloneTrail = EditorEffectType.custom(cloneTrailVideoEffectId);

  /// Tape rewind: the picture runs backwards fast in sweeps, with the
  /// tracking lines and the wobble of a tape being rewound.
  static const tapeRewind = EditorEffectType.custom(tapeRewindVideoEffectId);

  /// Datamosh: the picture goes without a refresh for a few frames and only
  /// the motion carries it on, so what moves drags its pixels along and what
  /// it leaves behind smears into what comes next, as in a video whose
  /// keyframe was cut out.
  static const datamosh = EditorEffectType.custom(datamoshVideoEffectId);

  /// Pixel sort: the bright parts of the picture are sorted by brightness
  /// along its columns or rows, into long streaks from dark to bright.
  static const pixelSort = EditorEffectType.custom(pixelSortVideoEffectId);

  /// Deep fried: the picture as a meme saved as a low-quality JPEG over and
  /// over, with blown-out colours, a warm red-orange cast, bright halos on its
  /// edges, posterized tones, blocky 8 × 8 compression and grain. It holds
  /// still: nothing in it flickers.
  static const deepFried = EditorEffectType.custom(deepFriedVideoEffectId);

  /// Pixel stretch: past a cut line across the picture, one line of its
  /// pixels smears in long streaks to the edge of the frame. The cut line
  /// drifts slowly back and forth, smoothly, so nothing in it flickers.
  static const pixelStretch = EditorEffectType.custom(
    pixelStretchVideoEffectId,
  );

  /// The fisheye: the middle of the picture bulges out, as through a
  /// wide-angle lens.
  static const fisheye = EditorEffectType.custom(fisheyeVideoEffectId);

  /// Pinch: the middle of the picture is pulled in, the fisheye turned the
  /// other way round.
  static const pinch = EditorEffectType.custom(pinchVideoEffectId);

  /// Drops: clear glass drops drift over the picture and flow into each
  /// other; see `DropsEffectSettings` for how they can be set.
  static const drops = EditorEffectType.custom(dropsVideoEffectId);

  /// Light leak: warm light washes in from the edges and drifts across the
  /// picture, without changing how bright it is.
  static const lightLeak = EditorEffectType.custom(lightLeakVideoEffectId);

  /// Light rays: shafts of warm light fall from a sun just above the top edge,
  /// through the gaps between the bright parts of the picture.
  static const lightRays = EditorEffectType.custom(lightRaysVideoEffectId);

  /// Anamorphic: highlights throw long, thin blue streaks to both sides, as
  /// through an anamorphic cinema lens.
  static const anamorphic = EditorEffectType.custom(anamorphicVideoEffectId);

  /// Prism: a rainbow drifts across the top-right corner, as when a prism is
  /// held in front of the lens.
  static const prism = EditorEffectType.custom(prismVideoEffectId);

  /// Window light: slanted stripes of warm light, as through a venetian blind,
  /// slide slowly across the picture.
  static const windowLight = EditorEffectType.custom(windowLightVideoEffectId);

  /// Spotlight: the picture is dimmed, and two stage lights wander slowly
  /// over it.
  static const spotlight = EditorEffectType.custom(spotlightVideoEffectId);

  /// Disco: coloured spots from a mirror ball sweep over the picture, which
  /// is slightly dimmed around them, all the time or changing colour and
  /// direction on each beat.
  static const disco = EditorEffectType.custom(discoVideoEffectId);

  /// Laser: thin coloured beams fan out from the top of the picture and sweep
  /// across it, changing colour all the time or colour and direction on each
  /// beat.
  static const laser = EditorEffectType.custom(laserVideoEffectId);

  /// Lightning: the picture flashes blue-white with a short bolt, then fades
  /// back, at irregular intervals or on the beat; see
  /// [flashStrikesOnOutput]. It flashes.
  static const lightning = EditorEffectType.custom(lightningVideoEffectId);

  /// Lens flare: a glow with rings, ghosts and a streak sits on the brightest
  /// spot of the picture and follows it, found anew in every frame.
  static const lensFlare = EditorEffectType.custom(lensFlareVideoEffectId);

  /// Police lights: red and blue light washes in from the left and the right
  /// edge in turn, all the time or on the beat; see [flashStrikesOnOutput].
  /// It flashes.
  static const policeLights = EditorEffectType.custom(
    policeLightsVideoEffectId,
  );

  /// Aurora: soft curtains of green light, violet towards their tops, ripple
  /// and drift slowly across the upper part of the picture, as if the night
  /// sky above the scene were glowing.
  static const aurora = EditorEffectType.custom(auroraVideoEffectId);

  /// Firelight: the picture is lit warm by a campfire just below its bottom
  /// edge, brightest near it and darker and cooler towards the corners, and
  /// the glow flickers. The flicker is softly limited against both general
  /// and saturated-red flashes.
  static const firelight = EditorEffectType.custom(firelightVideoEffectId);

  /// Black light: the picture as under a UV lamp at a party. It darkens to a
  /// deep violet, while whites and light, vivid colours fluoresce, violet and
  /// blue, neon green or pink where the colour leans that way, with a soft
  /// glow around the brightest parts. It holds still.
  static const blackLight = EditorEffectType.custom(blackLightVideoEffectId);

  /// Instant photo: the picture in the white frame of an instant photo, coming
  /// up slowly out of a pale haze as it develops.
  static const instantPhoto = EditorEffectType.custom(
    instantPhotoVideoEffectId,
  );

  /// Webcam: a video call from 2005, with coarse soft pixels, blocks, noise
  /// and pale colours. The noise is too weak to flash.
  static const webcam = EditorEffectType.custom(webcamVideoEffectId);

  /// Broken screen: a leaking ink blot, cracks and stuck coloured columns, as
  /// on a dropped display. It holds still.
  static const brokenScreen = EditorEffectType.custom(
    brokenScreenVideoEffectId,
  );

  /// Digital rain: the picture made of green characters that rain down a black
  /// screen.
  static const digitalRain = EditorEffectType.custom(digitalRainVideoEffectId);

  /// Chalkboard: the picture drawn in chalk outlines and hatching on a green
  /// school board.
  static const chalkboard = EditorEffectType.custom(chalkboardVideoEffectId);

  /// Underwater: a blue-green picture that sways gently under a dancing net of
  /// light.
  static const underwater = EditorEffectType.custom(underwaterVideoEffectId);

  /// Black hole: the picture bends around it, and a thin glowing disc of gas
  /// turns around it, its far half bent into view over and under the hole.
  static const blackHole = EditorEffectType.custom(blackHoleVideoEffectId);

  /// Insect eye: many small hexagonal lenses, each showing its own small view
  /// of the picture.
  static const insectEye = EditorEffectType.custom(insectEyeVideoEffectId);

  /// Star glint: small bright points of the picture sparkle as four-pointed
  /// stars. Wide bright areas do not, so a white wall stays as it is.
  static const starGlint = EditorEffectType.custom(starGlintVideoEffectId);

  /// 3D tilt: the picture floats as a card in front of its own blurred copy
  /// and slowly tilts back and forth.
  static const tilt3d = EditorEffectType.custom(tilt3dVideoEffectId);

  /// Frozen window: the picture is the window of an old computer that has hung
  /// and leaves frozen copies behind as it drifts about the desktop.
  static const frozenWindow = EditorEffectType.custom(
    frozenWindowVideoEffectId,
  );

  /// Pixel dust: the picture crumbles from the right into square grains that
  /// the wind blows away.
  static const pixelDust = EditorEffectType.custom(pixelDustVideoEffectId);

  /// Robot vision: the picture in red, with a target's frame that can follow an
  /// object and readouts running down the side.
  static const robotVision = EditorEffectType.custom(robotVisionVideoEffectId);

  /// Knitted: the picture made of stitches of wool, one colour each.
  static const knitted = EditorEffectType.custom(knittedVideoEffectId);

  /// Line relief: white lines across black that the bright parts of the picture
  /// lift into mountains.
  static const lineRelief = EditorEffectType.custom(lineReliefVideoEffectId);

  /// Funhouse mirror: a wavy mirror makes the picture thick in one place and
  /// thin in another.
  static const funhouseMirror = EditorEffectType.custom(
    funhouseMirrorVideoEffectId,
  );

  /// Mirror lake: the lower part of the picture is moving water that mirrors
  /// the rest.
  static const mirrorLake = EditorEffectType.custom(mirrorLakeVideoEffectId);

  /// Frost: ice flowers grow over the picture from its edges towards the
  /// middle.
  static const frost = EditorEffectType.custom(frostVideoEffectId);

  /// Neon frame: a glowing tube runs round the edge of the picture, and swells
  /// with the music when it follows the sound.
  static const neonFrame = EditorEffectType.custom(neonFrameVideoEffectId);

  /// Passing car: a dark room that the headlights of a car driving by sweep
  /// across, slowly enough not to flash.
  static const passingCar = EditorEffectType.custom(passingCarVideoEffectId);

  /// Photo rain: small instant photos of the picture flutter down over it, with
  /// the video playing on in every one.
  static const photoRain = EditorEffectType.custom(photoRainVideoEffectId);

  /// Scratch art: the picture scratched into black wax, with a rainbow showing
  /// in the lines.
  static const scratchArt = EditorEffectType.custom(scratchArtVideoEffectId);

  /// Vinyl record: the picture turns on a record under a tone arm, whole turns
  /// over its window. Following the sound, only the shine on its grooves
  /// swells.
  static const vinyl = EditorEffectType.custom(vinylVideoEffectId);

  /// Sandstorm: sand blows across the picture in gusts, thickest where a
  /// landscape is furthest away. See [canFollowSound].
  static const sandstorm = EditorEffectType.custom(sandstormVideoEffectId);

  /// Day and night: the light over the picture goes once round the day over its
  /// window, from noon through evening into a starry night and back.
  static const dayNight = EditorEffectType.custom(dayNightVideoEffectId);

  /// Four seasons: a branch over the picture goes once through the year over
  /// its window, and petals, leaves and snow fall from it.
  static const fourSeasons = EditorEffectType.custom(fourSeasonsVideoEffectId);

  /// Cube: the picture becomes one side of a block with the video on every
  /// side, which turns once all the way round over its window.
  static const videoCube = EditorEffectType.custom(videoCubeVideoEffectId);

  /// Burning motion: flames rise from whatever moves in the picture. It looks
  /// for movement between earlier frames; see [readsEarlierFrames].
  static const burningMotion = EditorEffectType.custom(
    burningMotionVideoEffectId,
  );

  /// Emoji mosaic: the picture put together from small emoji, in the emoji font
  /// of the phone that draws it.
  static const emojiMosaic = EditorEffectType.custom(emojiMosaicVideoEffectId);

  /// Sand drawing: the picture drawn into wet sand with a finger, with small
  /// waves washing over it.
  static const sandDrawing = EditorEffectType.custom(sandDrawingVideoEffectId);

  /// Snow cover: it snows, and the snow stays on the ground and grows up from
  /// the bottom of the picture over its window.
  static const snowCover = EditorEffectType.custom(snowCoverVideoEffectId);

  /// Sparkler: a sparkler draws a heart, a loop or a star in light in front of
  /// the picture.
  static const sparkler = EditorEffectType.custom(sparklerVideoEffectId);

  /// Ghosts: see-through ghosts float over the picture, which wobbles behind
  /// them.
  static const ghosts = EditorEffectType.custom(ghostsVideoEffectId);

  /// Endless zoom: the picture holds a print of itself, and that one another,
  /// and the eye flies into them, or out, a whole number of times over its
  /// window. It takes the place of the whole picture; see [canFollowSound].
  static const endlessZoom = EditorEffectType.custom(endlessZoomVideoEffectId);

  /// Zoetrope: a drum with slits turns in front of the picture, with a strip of
  /// pictures of the video inside, from the current frame back to half a second
  /// earlier. It takes the place of the whole picture; see [canFollowSound].
  static const zoetrope = EditorEffectType.custom(zoetropeVideoEffectId);

  /// Doodle notebook: the picture drawn with a ballpoint pen on squared paper,
  /// by a hand that draws it anew eight times a second.
  static const doodleNotebook = EditorEffectType.custom(
    doodleNotebookVideoEffectId,
  );

  /// Heart bokeh: lights in the picture open into soft hearts in their colour.
  static const heartBokeh = EditorEffectType.custom(heartBokehVideoEffectId);

  /// Confetti cannon: cannons in both bottom corners fire confetti over the
  /// picture, every few seconds or on the beat.
  static const confettiCannon = EditorEffectType.custom(
    confettiCannonVideoEffectId,
  );

  /// Snow: soft flakes fall over the picture.
  static const snow = EditorEffectType.custom(snowVideoEffectId);

  /// Confetti: coloured paper pieces tumble down over the picture.
  static const confetti = EditorEffectType.custom(confettiVideoEffectId);

  /// Hearts: hearts float up over the picture.
  static const hearts = EditorEffectType.custom(heartsVideoEffectId);

  /// Sparkles: four-pointed glints twinkle over the picture.
  static const sparkles = EditorEffectType.custom(sparklesVideoEffectId);

  /// Rain: drops streak down at a slant.
  static const rain = EditorEffectType.custom(rainVideoEffectId);

  /// Leaves: autumn leaves rock and turn over as they fall.
  static const leaves = EditorEffectType.custom(leavesVideoEffectId);

  /// Blossoms: cherry blossom petals flutter down on the wind.
  static const blossoms = EditorEffectType.custom(blossomsVideoEffectId);

  /// Bubbles: shimmering soap bubbles float up.
  static const bubbles = EditorEffectType.custom(bubblesVideoEffectId);

  /// Bokeh: soft discs of out-of-focus light drift and glow.
  static const bokeh = EditorEffectType.custom(bokehVideoEffectId);

  /// Notes: music notes rock as they rise.
  static const notes = EditorEffectType.custom(notesVideoEffectId);

  /// Stars: gold and silver stars spin as they fall.
  static const stars = EditorEffectType.custom(starsVideoEffectId);

  /// Fireflies: small lights wander about, glowing up and fading.
  static const fireflies = EditorEffectType.custom(firefliesVideoEffectId);

  /// Embers: flickering sparks rise and die away.
  static const embers = EditorEffectType.custom(embersVideoEffectId);

  /// Money: banknotes tumble down.
  static const money = EditorEffectType.custom(moneyVideoEffectId);

  /// Balloons: balloons on strings swing as they rise.
  static const balloons = EditorEffectType.custom(balloonsVideoEffectId);

  /// Fireworks: rockets climb and burst into sparks that spread, fall and
  /// fade, all the time or on the beat. The bursts light only the sky around
  /// them, so they do not flash. All the time a rocket goes up at most about
  /// three times a second; on the beat, on every beat at least a quarter
  /// second after the last launch (see [fireworksMinimumBeatGap]).
  static const fireworks = EditorEffectType.custom(fireworksVideoEffectId);

  /// Fog: soft fog drifts across the picture, thicker low down.
  static const fog = EditorEffectType.custom(fogVideoEffectId);

  /// Butterflies: butterflies flutter across the picture.
  static const butterflies = EditorEffectType.custom(butterfliesVideoEffectId);

  /// Flames: flickering flames lick up from the bottom edge, with a warm glow
  /// above them and the odd spark rising off them. The flames move all over
  /// but the glow only brightens and dims a little, slowly, so they do not
  /// flash.
  static const flames = EditorEffectType.custom(flamesVideoEffectId);

  /// Shooting stars: now and then a meteor streaks down across the picture at
  /// a slant, its bright head trailing a fading tail. Each is a thin streak
  /// that lights little of the picture, so they do not flash.
  static const shootingStars = EditorEffectType.custom(
    shootingStarsVideoEffectId,
  );

  /// Paper planes: a few white folded paper planes glide across the picture
  /// on gently winding ways, banking into their turns, each with a soft
  /// shadow beneath it. Each covers little of the picture and none changes
  /// it suddenly, so they do not flash.
  static const paperPlanes = EditorEffectType.custom(paperPlanesVideoEffectId);

  /// Streamers: curled paper streamers spin as they fall.
  static const streamers = EditorEffectType.custom(streamersVideoEffectId);

  /// Dandelions: dandelion seeds drift by under their parachutes.
  static const dandelions = EditorEffectType.custom(dandelionsVideoEffectId);

  /// Bats: a swarm of small dark bats flutters across the picture. Each covers
  /// little of it, so they do not flash.
  static const bats = EditorEffectType.custom(batsVideoEffectId);

  /// Star flight: stars rush at the viewer out of the middle of the picture.
  static const starFlight = EditorEffectType.custom(starFlightVideoEffectId);

  /// Color powder: clouds of colourful powder burst open one after another. At
  /// a steady strength no two flare up in the same place soon enough to flash;
  /// see [canFollowSound].
  static const colorPowder = EditorEffectType.custom(colorPowderVideoEffectId);

  /// Emoji rain: an emoji the creator picks falls, or floats up, over the
  /// picture.
  static const emojiRain = EditorEffectType.custom(emojiRainVideoEffectId);

  /// Tilt-shift: the top and bottom of the picture blur, so the scene looks
  /// like a miniature.
  static const tiltShift = EditorEffectType.custom(tiltShiftVideoEffectId);

  /// Swirl: the picture twists around its centre, most in the middle and not
  /// at all from half its shorter side out.
  static const swirl = EditorEffectType.custom(swirlVideoEffectId);

  /// Ripple: rings spread out from the centre, as on water after a stone
  /// drops in.
  static const ripple = EditorEffectType.custom(rippleVideoEffectId);

  /// Fluted glass: the picture is seen through ribbed glass, each rib showing
  /// a squeezed slice of it.
  static const flutedGlass = EditorEffectType.custom(flutedGlassVideoEffectId);

  /// Frosted glass: the picture is seen through sandblasted glass, its
  /// detail scattered into a soft, grainy, milky haze. The pane holds still
  /// while the picture moves behind it.
  static const frostedGlass = EditorEffectType.custom(
    frostedGlassVideoEffectId,
  );

  /// Tunnel: the picture holds a smaller copy of itself in its middle, which
  /// holds another, and so on, and the picture zooms into them without end.
  static const tunnel = EditorEffectType.custom(tunnelVideoEffectId);

  /// Spiral tunnel: the tunnel in rings twisted into a spiral, so one turn
  /// around the middle leads one copy deeper.
  static const spiralTunnel = EditorEffectType.custom(
    spiralTunnelVideoEffectId,
  );

  /// Heat haze: the picture shimmers as over hot asphalt, most at the
  /// bottom.
  static const heatHaze = EditorEffectType.custom(heatHazeVideoEffectId);

  /// Shattered glass: the picture breaks into sharp shards around a point,
  /// each slightly shifted and tilted, with cracks between them that catch the
  /// light, all the time or anew on each beat.
  static const shatteredGlass = EditorEffectType.custom(
    shatteredGlassVideoEffectId,
  );

  /// Tiny planet: the picture rolls up into a little planet, its bottom edge
  /// the ground in the middle and its top edge the sky all around it. It can
  /// stand still or spin whole turns over its window, and rolls up from flat
  /// as it fades in.
  static const tinyPlanet = EditorEffectType.custom(tinyPlanetVideoEffectId);

  /// Zoom blur: the picture streaks outward from its centre, all the time or
  /// on the beat.
  static const zoomBlur = EditorEffectType.custom(zoomBlurVideoEffectId);

  /// Spin blur: the picture streaks around its centre, all the time or on
  /// the beat.
  static const spinBlur = EditorEffectType.custom(spinBlurVideoEffectId);

  /// Handheld sway: the picture drifts and rolls slightly, as if filmed by
  /// hand, more calmly than the shake. Over its window it ends where it
  /// began; see [loopingEffectWindowUs].
  static const handheldSway = EditorEffectType.custom(
    handheldSwayVideoEffectId,
  );

  /// Speed lines: comic-style lines rush in from the edges towards a centre,
  /// all the time or in a burst on each beat. They cover well under a quarter
  /// of the picture, so they do not flash.
  static const speedLines = EditorEffectType.custom(speedLinesVideoEffectId);

  /// Shockwave: a ring of pressure races from the centre past the corners,
  /// bending the picture like a lens and splitting its colours, while the
  /// picture punches in and rattles, all the time or on the beat.
  static const shockwave = EditorEffectType.custom(shockwaveVideoEffectId);

  /// Subwoofer: the middle of the picture bulges out like a speaker cone and
  /// springs back while the picture rattles, all the time or on the beat.
  static const subwoofer = EditorEffectType.custom(subwooferVideoEffectId);

  /// Heartbeat: the picture pumps in a double pulse, a strong beat and a
  /// weaker one, while a red vignette in the corners swells with each, all
  /// the time or on the beat.
  static const heartbeat = EditorEffectType.custom(heartbeatVideoEffectId);

  /// Slow zoom: the picture zooms slowly and smoothly in or out over the
  /// effect's window, a Ken Burns move, drifting towards a point if one is
  /// set. Unlike the zoom blur it stays sharp, and it never shows an edge of
  /// the frame.
  static const slowZoom = EditorEffectType.custom(slowZoomVideoEffectId);

  /// Plasma: a white-hot blast bursts in the middle of the picture and
  /// spreads as a glowing ring of liquid that bends the picture like water,
  /// on the beat or at a steady pace; see [flashStrikesOnOutput]. It flashes.
  static const plasma = EditorEffectType.custom(plasmaVideoEffectId);

  /// Energy wave: a red-hot blast bursts in the middle and spreads as a red
  /// ring crackling with arcs, on the beat or at a steady pace. It flashes.
  static const energyWave = EditorEffectType.custom(energyWaveVideoEffectId);

  /// Smoke burst: a billow of grey smoke bursts from the middle and is
  /// pushed out past the edges, on the beat or at a steady pace. It flashes.
  static const smokeBurst = EditorEffectType.custom(smokeBurstVideoEffectId);

  /// Comic: flat poster colours, halftone dots and ink outlines.
  static const comic = EditorEffectType.custom(comicVideoEffectId);

  /// Watercolour: soft, light washes of paint with darker edges, on paper.
  static const watercolor = EditorEffectType.custom(watercolorVideoEffectId);

  /// Oil paint: flat, hard-edged patches of thick, rich paint.
  static const oilPaint = EditorEffectType.custom(oilPaintVideoEffectId);

  /// Pencil sketch: graphite outlines and cross-hatching on paper.
  static const pencilSketch = EditorEffectType.custom(
    pencilSketchVideoEffectId,
  );

  /// Neon edges: the picture's outlines glow on black.
  static const neonEdges = EditorEffectType.custom(neonEdgesVideoEffectId);

  /// ASCII: the picture redrawn in characters chosen by brightness.
  static const ascii = EditorEffectType.custom(asciiVideoEffectId);

  /// Stained glass: panes of coloured glass held by dark lead.
  static const stainedGlass = EditorEffectType.custom(
    stainedGlassVideoEffectId,
  );

  /// Thermal camera: warm things glow yellow and white, cold ones purple
  /// and black.
  static const thermal = EditorEffectType.custom(thermalVideoEffectId);

  /// Night vision: green phosphor with fine noise and darker corners.
  static const nightVision = EditorEffectType.custom(nightVisionVideoEffectId);

  /// X-ray: the brightness turned around into blue-white on black, with
  /// glowing outlines.
  static const xRay = EditorEffectType.custom(xRayVideoEffectId);

  /// Hologram: a translucent cyan-blue projection with drifting scanlines, a
  /// slight colour fringe and glowing outlines, a band rolling down through
  /// it and an occasional flicker, too faint to flash. Over its window it
  /// ends where it began; see [loopingEffectWindowUs].
  static const hologram = EditorEffectType.custom(hologramVideoEffectId);

  /// Emboss: the picture pressed into a grey metal plate, its shapes raised
  /// where it is bright and sunk where it is dark, lit from the top left.
  /// It holds still.
  static const emboss = EditorEffectType.custom(embossVideoEffectId);

  /// Blueprint: the picture's outlines drawn in thin white and pale cyan
  /// lines on deep Prussian-blue paper, over a faint grid, like an
  /// architectural blueprint. It holds still.
  static const blueprint = EditorEffectType.custom(blueprintVideoEffectId);

  /// Pop art: four copies in a grid, each screen-printed in three flat tones
  /// of its own bold colours.
  static const popArt = EditorEffectType.custom(popArtVideoEffectId);

  /// Paper cut: layers of cut coloured paper, the lighter ones on top,
  /// casting soft shadows.
  static const paperCut = EditorEffectType.custom(paperCutVideoEffectId);

  /// Cross-stitch: the picture embroidered in cross stitches on cloth.
  static const crossStitch = EditorEffectType.custom(crossStitchVideoEffectId);

  /// Bricks: the picture built from square toy bricks with studs.
  static const bricks = EditorEffectType.custom(bricksVideoEffectId);

  /// 8-bit: the picture as early console pixel art, in chunky pixels and 256
  /// colours.
  static const eightBit = EditorEffectType.custom(eightBitVideoEffectId);

  /// Camcorder: the home video look, slightly soft and noisy, with a
  /// blinking REC in the top corner and the date stamped in the bottom one.
  static const camcorder = EditorEffectType.custom(camcorderVideoEffectId);

  /// Handheld screen: the picture in four shades of green and chunky pixels,
  /// as on the screen of an early handheld console.
  static const handheld = EditorEffectType.custom(handheldVideoEffectId);

  /// Film burn: glowing orange-white holes open in the picture and eat
  /// through it, as film melting in a projector's gate.
  static const filmBurn = EditorEffectType.custom(filmBurnVideoEffectId);

  /// LED wall: the picture as round glowing lights on a dark grid, as on a
  /// stadium screen.
  static const ledWall = EditorEffectType.custom(ledWallVideoEffectId);

  /// Security cam: the picture grey or faintly green, slightly bulged and
  /// noisy, with CAM 01 and a running timestamp over it.
  static const cctv = EditorEffectType.custom(cctvVideoEffectId);

  /// 3D glasses: a red and a cyan copy of the picture laid over each other,
  /// slightly apart, as in a 3D film for red-cyan glasses.
  static const anaglyph = EditorEffectType.custom(anaglyphVideoEffectId);

  /// Riso print: the picture printed in pink and blue ink on paper, grainy
  /// and slightly out of register.
  static const riso = EditorEffectType.custom(risoVideoEffectId);

  /// Teal and orange: the blockbuster grade, teal shadows and greens, warm
  /// skin and highlights.
  static const tealOrange = EditorEffectType.custom(tealOrangeLookId);

  /// Warm film: a soft, warm portrait film with muted greens.
  static const warmFilm = EditorEffectType.custom(warmFilmLookId);

  /// Slide film: a vivid, contrasty slide film with deep blues.
  static const slideFilm = EditorEffectType.custom(slideFilmLookId);

  /// Cool film: a clean, cool everyday film with emerald greens.
  static const coolFilm = EditorEffectType.custom(coolFilmLookId);

  /// Matte: faded, with lifted blacks and muted colours.
  static const matte = EditorEffectType.custom(matteLookId);

  /// Bleach bypass: cold, hard and silvery, with most colour drained.
  static const bleachBypass = EditorEffectType.custom(bleachBypassLookId);

  /// Cross process: blue shadows and yellow highlights, as slide film
  /// developed as a negative.
  static const crossProcess = EditorEffectType.custom(crossProcessLookId);

  /// Golden hour: late warm sun, with golden highlights.
  static const goldenHour = EditorEffectType.custom(goldenHourLookId);

  /// Moonlight: day for night, dark and blue.
  static const moonlight = EditorEffectType.custom(moonlightLookId);

  /// Silver: black-and-white film with deep blacks and darker skies.
  static const silver = EditorEffectType.custom(silverLookId);

  /// Infrared: colour infrared film, on which green plants turn pink and blue
  /// skies teal.
  static const infrared = EditorEffectType.custom(infraredLookId);

  /// Horror: a cold, sickly green with deep shadows and hardly any colour.
  static const horror = EditorEffectType.custom(horrorLookId);

  /// Colour splash: the picture in black and white except for one colour,
  /// such as a red dress in a grey street.
  static const colorSplash = EditorEffectType.custom(colorSplashVideoEffectId);

  /// Cyberpunk: a neon night. Deep blacks and raised contrast, teal shadows
  /// and hot pink highlights, and a pink glow round the brightest parts.
  static const cyberpunk = EditorEffectType.custom(cyberpunkVideoEffectId);

  /// Vaporwave: soft 80s and 90s pastels. Lifted lavender blacks and low
  /// contrast, pink mids and turquoise highlights under a faint haze.
  static const vaporwave = EditorEffectType.custom(vaporwaveVideoEffectId);

  /// Rainbow cycle: every hue of the picture turns slowly round the colour
  /// wheel while its luminance stays where it was.
  static const rainbowCycle = EditorEffectType.custom(
    rainbowCycleVideoEffectId,
  );

  /// Fade in: the picture comes up out of black.
  static const introFade = EditorEffectType.custom(introFadeVideoEffectId);

  /// Fade out: the picture goes down to black.
  static const outroFade = EditorEffectType.custom(outroFadeVideoEffectId);

  /// Circle open: a circle, or the shape its settings pick, grows from the
  /// middle of a black frame until it shows the whole picture.
  static const introCircle = EditorEffectType.custom(introCircleVideoEffectId);

  /// Circle close: black closes in on the picture as a shrinking circle, or
  /// the shape its settings pick, until only black is left.
  static const outroCircle = EditorEffectType.custom(outroCircleVideoEffectId);

  /// Cinema open: black bars at the top and bottom draw apart from the
  /// middle, like eyes opening.
  static const introCinema = EditorEffectType.custom(introCinemaVideoEffectId);

  /// Cinema close: black bars slide in from the top and bottom until they
  /// meet in the middle.
  static const outroCinema = EditorEffectType.custom(outroCinemaVideoEffectId);

  /// Curtain open: red stage curtains part to the sides.
  static const introCurtain = EditorEffectType.custom(
    introCurtainVideoEffectId,
  );

  /// Curtain close: red stage curtains draw in from the sides until they
  /// meet.
  static const outroCurtain = EditorEffectType.custom(
    outroCurtainVideoEffectId,
  );

  /// Focus in: the picture comes into focus out of a blur.
  static const introFocus = EditorEffectType.custom(introFocusVideoEffectId);

  /// Focus out: the picture blurs away.
  static const outroFocus = EditorEffectType.custom(outroFocusVideoEffectId);

  /// TV on: a bright dot stretches into a line, which opens into the
  /// picture, like an old TV switching on.
  static const introTv = EditorEffectType.custom(introTvVideoEffectId);

  /// TV off: the picture squashes into a bright line, which shrinks into a
  /// dot and fades, like an old TV switching off.
  static const outroTv = EditorEffectType.custom(outroTvVideoEffectId);

  /// Countdown: a film leader counts down 3, 2, 1, then cuts to the picture.
  /// An intro only.
  static const introCountdown = EditorEffectType.custom(
    introCountdownVideoEffectId,
  );

  /// Glitch in: black blocks break away from the picture.
  static const introGlitch = EditorEffectType.custom(introGlitchVideoEffectId);

  /// Glitch out: the picture breaks into black blocks.
  static const outroGlitch = EditorEffectType.custom(outroGlitchVideoEffectId);

  /// Pixelate in: the picture sharpens out of coarse pixels.
  static const introPixelate = EditorEffectType.custom(
    introPixelateVideoEffectId,
  );

  /// Pixelate out: the picture dissolves into coarse pixels.
  static const outroPixelate = EditorEffectType.custom(
    outroPixelateVideoEffectId,
  );

  /// Shutter open: the blades of a camera shutter spin open from the middle
  /// to reveal the picture.
  static const introShutter = EditorEffectType.custom(
    introShutterVideoEffectId,
  );

  /// Shutter close: the blades of a camera shutter spin shut over the
  /// picture.
  static const outroShutter = EditorEffectType.custom(
    outroShutterVideoEffectId,
  );

  /// Blinds open: venetian blinds turn open, top first, to reveal the
  /// picture.
  static const introBlinds = EditorEffectType.custom(
    introBlindsVideoEffectId,
  );

  /// Blinds close: venetian blinds turn shut over the picture, top first.
  static const outroBlinds = EditorEffectType.custom(
    outroBlindsVideoEffectId,
  );

  /// Eyes open: tired eyes open on the picture, fall almost shut once more and
  /// then open wide.
  static const introEyes = EditorEffectType.custom(introEyesVideoEffectId);

  /// Eyes close: the eyes that see the picture fall almost shut, open halfway
  /// once more and then close.
  static const outroEyes = EditorEffectType.custom(outroEyesVideoEffectId);

  /// Ink in: ink drops spread over white paper and show the picture where they
  /// have run.
  static const introInk = EditorEffectType.custom(introInkVideoEffectId);

  /// Ink out: white paper takes the picture back, down to a last ink blot.
  static const outroInk = EditorEffectType.custom(outroInkVideoEffectId);

  /// Zipper open: a zipper runs down denim, which parts and shows the picture.
  static const introZipper = EditorEffectType.custom(introZipperVideoEffectId);

  /// Zipper close: a zipper runs up and closes denim over the picture.
  static const outroZipper = EditorEffectType.custom(outroZipperVideoEffectId);

  /// Burn in: a sheet of paper burns away from the bottom, with a glowing edge,
  /// and shows the picture beneath it.
  static const introBurn = EditorEffectType.custom(introBurnVideoEffectId);

  /// Burn out: the picture burns away like paper, with a glowing edge, to
  /// black.
  static const outroBurn = EditorEffectType.custom(outroBurnVideoEffectId);

  /// Foggy glass: a hand wipes a fogged up window clear.
  static const introFog = EditorEffectType.custom(introFogVideoEffectId);

  /// Fogged up: the picture mists over like a cold window.
  static const outroFog = EditorEffectType.custom(outroFogVideoEffectId);

  /// Snow wiper: a wiper takes the snow off a windshield.
  static const introWiper = EditorEffectType.custom(introWiperVideoEffectId);

  /// Snowed in: flakes land on the picture until snow covers it.
  static const outroWiper = EditorEffectType.custom(outroWiperVideoEffectId);

  /// Scratch off: a coin scratches the silver off a scratch card and shows the
  /// picture.
  static const introScratchCard = EditorEffectType.custom(
    introScratchCardVideoEffectId,
  );

  /// Scratch card: the picture disappears under the silver of a scratch card.
  static const outroScratchCard = EditorEffectType.custom(
    outroScratchCardVideoEffectId,
  );

  /// Balloons away: a wall of balloons rises off the picture.
  static const introBalloons = EditorEffectType.custom(
    introBalloonsVideoEffectId,
  );

  /// Balloon wall: balloons rise in front of the picture until they cover it.
  static const outroBalloons = EditorEffectType.custom(
    outroBalloonsVideoEffectId,
  );

  /// Clouds part: clouds drift apart from the middle and show the picture.
  static const introClouds = EditorEffectType.custom(
    introCloudsVideoEffectId,
  );

  /// Clouds close: clouds close in front of the picture.
  static const outroClouds = EditorEffectType.custom(
    outroCloudsVideoEffectId,
  );

  /// Petals away: the wind carries rose petals off the picture.
  static const introPetals = EditorEffectType.custom(
    introPetalsVideoEffectId,
  );

  /// Rose petals: the wind lays rose petals down until they cover the picture.
  static const outroPetals = EditorEffectType.custom(
    outroPetalsVideoEffectId,
  );

  /// Every type the effects editor offers, in picker order.
  static final List<EditorEffectType> values = List.unmodifiable([
    for (final type in VideoEffectType.values) EditorEffectType.builtIn(type),
    echo,
    timeSplit,
    timeMirror,
    lenticular,
    longExposure,
    motionOnly,
    stutter,
    timeWarp,
    cloneTrail,
    tapeRewind,
    zoetrope,
    datamosh,
    pixelSort,
    deepFried,
    pixelStretch,
    brokenScreen,
    pixelDust,
    fisheye,
    pinch,
    drops,
    lightLeak,
    lightRays,
    anamorphic,
    prism,
    windowLight,
    spotlight,
    disco,
    laser,
    lightning,
    lensFlare,
    starGlint,
    heartBokeh,
    neonFrame,
    sparkler,
    passingCar,
    dayNight,
    policeLights,
    aurora,
    firelight,
    blackLight,
    snow,
    snowCover,
    rain,
    sandstorm,
    fog,
    leaves,
    blossoms,
    fourSeasons,
    dandelions,
    butterflies,
    bats,
    ghosts,
    starFlight,
    paperPlanes,
    confetti,
    confettiCannon,
    streamers,
    colorPowder,
    emojiRain,
    photoRain,
    money,
    stars,
    balloons,
    hearts,
    bubbles,
    notes,
    sparkles,
    fireworks,
    shootingStars,
    bokeh,
    fireflies,
    flames,
    embers,
    tiltShift,
    swirl,
    ripple,
    flutedGlass,
    frostedGlass,
    tunnel,
    spiralTunnel,
    heatHaze,
    shatteredGlass,
    tinyPlanet,
    underwater,
    blackHole,
    insectEye,
    funhouseMirror,
    mirrorLake,
    frost,
    handheldSway,
    tilt3d,
    videoCube,
    burningMotion,
    zoomBlur,
    spinBlur,
    speedLines,
    shockwave,
    subwoofer,
    heartbeat,
    slowZoom,
    endlessZoom,
    plasma,
    energyWave,
    smokeBurst,
    eightBit,
    anaglyph,
    camcorder,
    webcam,
    frozenWindow,
    robotVision,
    vinyl,
    instantPhoto,
    handheld,
    filmBurn,
    ledWall,
    cctv,
    watercolor,
    oilPaint,
    pencilSketch,
    doodleNotebook,
    chalkboard,
    sandDrawing,
    comic,
    riso,
    popArt,
    paperCut,
    crossStitch,
    knitted,
    bricks,
    emojiMosaic,
    stainedGlass,
    neonEdges,
    ascii,
    digitalRain,
    thermal,
    nightVision,
    xRay,
    hologram,
    emboss,
    blueprint,
    lineRelief,
    scratchArt,
    tealOrange,
    warmFilm,
    slideFilm,
    coolFilm,
    matte,
    bleachBypass,
    crossProcess,
    goldenHour,
    moonlight,
    silver,
    infrared,
    horror,
    colorSplash,
    cyberpunk,
    vaporwave,
    rainbowCycle,
    introFade,
    outroFade,
    introCircle,
    outroCircle,
    introCinema,
    outroCinema,
    introCurtain,
    outroCurtain,
    introFocus,
    outroFocus,
    introTv,
    outroTv,
    introCountdown,
    introGlitch,
    outroGlitch,
    introPixelate,
    outroPixelate,
    introShutter,
    outroShutter,
    introBlinds,
    outroBlinds,
    introEyes,
    outroEyes,
    introInk,
    outroInk,
    introZipper,
    outroZipper,
    introBurn,
    outroBurn,
    introFog,
    outroFog,
    introWiper,
    outroWiper,
    introScratchCard,
    outroScratchCard,
    introBalloons,
    outroBalloons,
    introClouds,
    outroClouds,
    introPetals,
    outroPetals,
  ]);

  /// The built-in effect, or `null` for a custom one.
  final VideoEffectType? builtIn;

  /// The custom effect's registered id, or `null` for a built-in one.
  final String? customId;

  /// What a loaded shader effect is; `null` for any other effect, and for one
  /// only [byName] knows.
  final RemoteShader? remoteShader;

  /// A stable name: the built-in effect's name, or the custom effect's id.
  String get name => builtIn?.name ?? customId!;

  /// Whether this type flashes; see [isFlashingVideoEffect] and
  /// [isFlashingCustomVideoEffect].
  bool get isFlashing => switch (builtIn) {
    final builtIn? => isFlashingVideoEffect(builtIn),
    null =>
      remoteShader?.spec.flashes ?? isFlashingCustomVideoEffect(customId!),
  };

  /// Whether this type can fire on the beat; see [canFireOnBeat]. Of the
  /// custom effects the zoom blur, the spin blur, the shockwave, the
  /// subwoofer, the heartbeat, the blasts, the time split, lightning and the
  /// police lights have a hit, the stutter holds frames for a moment after
  /// each beat, the tunnels take one step deeper on each beat, disco and laser
  /// change colour and direction on each beat, shattered glass breaks anew on
  /// each beat, a firework bursts on each beat, the confetti cannons fire on the
  /// beat (see [confettiCannonMinimumBeatGap]), and the speed lines rush in
  /// together on each beat; the others play all through their window.
  bool get supportsOnBeat => builtIn != null
      ? canFireOnBeat(builtIn!)
      : customId == zoomBlurVideoEffectId ||
            customId == spinBlurVideoEffectId ||
            customId == shockwaveVideoEffectId ||
            customId == subwooferVideoEffectId ||
            customId == heartbeatVideoEffectId ||
            blastVideoEffectIds.contains(customId) ||
            customId == timeSplitVideoEffectId ||
            customId == stutterVideoEffectId ||
            customId == tunnelVideoEffectId ||
            customId == spiralTunnelVideoEffectId ||
            customId == shatteredGlassVideoEffectId ||
            customId == discoVideoEffectId ||
            customId == laserVideoEffectId ||
            customId == lightningVideoEffectId ||
            customId == policeLightsVideoEffectId ||
            customId == fireworksVideoEffectId ||
            customId == confettiCannonVideoEffectId ||
            customId == speedLinesVideoEffectId;

  /// Whether this type reads earlier frames as well as the current one: the
  /// [EditorEffectCategory.time] effects, the datamosh, which the picker
  /// lists with the glitches, and the burning motion, which it lists with the
  /// motion effects. See [customVideoEffectsInRenderOrder] for why it matters
  /// where they run.
  bool get readsEarlierFrames =>
      category == EditorEffectCategory.time ||
      customId == datamoshVideoEffectId ||
      customId == burningMotionVideoEffectId;

  /// The group of effects this type may not overlap, or `null` for one that
  /// may overlap any other; see [withoutExclusiveOverlaps].
  EditorEffectExclusiveGroup? get exclusiveGroup =>
      readsEarlierFrames ? EditorEffectExclusiveGroup.earlierFrames : null;

  /// The category the effects picker lists this type under.
  ///
  /// A built-in effect without one does not compile. Throws a [StateError]
  /// for a custom type without one, which the model test listing every type
  /// in [values] catches.
  EditorEffectCategory get category => switch (builtIn) {
    final builtIn? => _builtInVideoEffectCategory(builtIn),
    null when isRemoteShader =>
      remoteShader?.category ?? EditorEffectCategory.distort,
    null => switch (customId) {
      eightBitVideoEffectId ||
      anaglyphVideoEffectId ||
      camcorderVideoEffectId ||
      handheldVideoEffectId ||
      filmBurnVideoEffectId ||
      ledWallVideoEffectId ||
      cctvVideoEffectId ||
      webcamVideoEffectId ||
      instantPhotoVideoEffectId ||
      frozenWindowVideoEffectId ||
      robotVisionVideoEffectId ||
      vinylVideoEffectId => EditorEffectCategory.retro,
      watercolorVideoEffectId ||
      oilPaintVideoEffectId ||
      pencilSketchVideoEffectId ||
      comicVideoEffectId ||
      risoVideoEffectId ||
      popArtVideoEffectId ||
      paperCutVideoEffectId ||
      crossStitchVideoEffectId ||
      bricksVideoEffectId ||
      stainedGlassVideoEffectId ||
      neonEdgesVideoEffectId ||
      asciiVideoEffectId ||
      thermalVideoEffectId ||
      nightVisionVideoEffectId ||
      xRayVideoEffectId ||
      hologramVideoEffectId ||
      embossVideoEffectId ||
      blueprintVideoEffectId ||
      chalkboardVideoEffectId ||
      digitalRainVideoEffectId ||
      knittedVideoEffectId ||
      lineReliefVideoEffectId ||
      emojiMosaicVideoEffectId ||
      sandDrawingVideoEffectId ||
      doodleNotebookVideoEffectId ||
      scratchArtVideoEffectId => EditorEffectCategory.art,
      fisheyeVideoEffectId ||
      pinchVideoEffectId ||
      dropsVideoEffectId ||
      tiltShiftVideoEffectId ||
      swirlVideoEffectId ||
      rippleVideoEffectId ||
      flutedGlassVideoEffectId ||
      frostedGlassVideoEffectId ||
      tunnelVideoEffectId ||
      spiralTunnelVideoEffectId ||
      heatHazeVideoEffectId ||
      shatteredGlassVideoEffectId ||
      tinyPlanetVideoEffectId ||
      underwaterVideoEffectId ||
      blackHoleVideoEffectId ||
      insectEyeVideoEffectId ||
      funhouseMirrorVideoEffectId ||
      mirrorLakeVideoEffectId ||
      frostVideoEffectId => EditorEffectCategory.distort,
      lightLeakVideoEffectId ||
      lightRaysVideoEffectId ||
      anamorphicVideoEffectId ||
      prismVideoEffectId ||
      windowLightVideoEffectId ||
      spotlightVideoEffectId ||
      discoVideoEffectId ||
      laserVideoEffectId ||
      lightningVideoEffectId ||
      lensFlareVideoEffectId ||
      policeLightsVideoEffectId ||
      auroraVideoEffectId ||
      firelightVideoEffectId ||
      blackLightVideoEffectId ||
      starGlintVideoEffectId ||
      neonFrameVideoEffectId ||
      dayNightVideoEffectId ||
      sparklerVideoEffectId ||
      heartBokehVideoEffectId ||
      passingCarVideoEffectId => EditorEffectCategory.light,
      handheldSwayVideoEffectId ||
      zoomBlurVideoEffectId ||
      spinBlurVideoEffectId ||
      speedLinesVideoEffectId ||
      shockwaveVideoEffectId ||
      subwooferVideoEffectId ||
      heartbeatVideoEffectId ||
      slowZoomVideoEffectId ||
      plasmaVideoEffectId ||
      energyWaveVideoEffectId ||
      smokeBurstVideoEffectId ||
      videoCubeVideoEffectId ||
      burningMotionVideoEffectId ||
      endlessZoomVideoEffectId ||
      tilt3dVideoEffectId => EditorEffectCategory.motion,
      echoVideoEffectId ||
      timeSplitVideoEffectId ||
      longExposureVideoEffectId ||
      motionOnlyVideoEffectId ||
      stutterVideoEffectId ||
      timeWarpVideoEffectId ||
      cloneTrailVideoEffectId ||
      tapeRewindVideoEffectId ||
      timeMirrorVideoEffectId ||
      zoetropeVideoEffectId ||
      lenticularVideoEffectId => EditorEffectCategory.time,
      datamoshVideoEffectId ||
      pixelSortVideoEffectId ||
      deepFriedVideoEffectId ||
      pixelStretchVideoEffectId ||
      brokenScreenVideoEffectId ||
      pixelDustVideoEffectId => EditorEffectCategory.glitch,
      snowVideoEffectId ||
      rainVideoEffectId ||
      leavesVideoEffectId ||
      blossomsVideoEffectId ||
      confettiVideoEffectId ||
      moneyVideoEffectId ||
      starsVideoEffectId ||
      balloonsVideoEffectId ||
      heartsVideoEffectId ||
      bubblesVideoEffectId ||
      notesVideoEffectId ||
      sparklesVideoEffectId ||
      bokehVideoEffectId ||
      firefliesVideoEffectId ||
      embersVideoEffectId ||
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
      colorPowderVideoEffectId ||
      emojiRainVideoEffectId ||
      photoRainVideoEffectId ||
      fourSeasonsVideoEffectId ||
      snowCoverVideoEffectId ||
      ghostsVideoEffectId ||
      confettiCannonVideoEffectId ||
      sandstormVideoEffectId => EditorEffectCategory.particles,
      colorSplashVideoEffectId ||
      cyberpunkVideoEffectId ||
      vaporwaveVideoEffectId ||
      rainbowCycleVideoEffectId => EditorEffectCategory.looks,
      final id? when lookTableAssets.containsKey(id) || isRemoteLook =>
        EditorEffectCategory.looks,
      _ when placement == EditorEffectPlacement.opening =>
        EditorEffectCategory.intro,
      _ when placement == EditorEffectPlacement.ending =>
        EditorEffectCategory.outro,
      _ => throw StateError('$this has no picker category'),
    },
  };

  /// Where a new effect of this type goes on the timeline: an intro at the
  /// start of the video, an outro at its end, any other over all of it.
  EditorEffectPlacement get placement => switch (customId) {
    introFadeVideoEffectId ||
    introCircleVideoEffectId ||
    introCinemaVideoEffectId ||
    introCurtainVideoEffectId ||
    introFocusVideoEffectId ||
    introTvVideoEffectId ||
    introCountdownVideoEffectId ||
    introGlitchVideoEffectId ||
    introPixelateVideoEffectId ||
    introShutterVideoEffectId ||
    introBlindsVideoEffectId ||
    introEyesVideoEffectId ||
    introInkVideoEffectId ||
    introZipperVideoEffectId ||
    introBurnVideoEffectId ||
    introFogVideoEffectId ||
    introWiperVideoEffectId ||
    introScratchCardVideoEffectId ||
    introBalloonsVideoEffectId ||
    introCloudsVideoEffectId ||
    introPetalsVideoEffectId => EditorEffectPlacement.opening,
    outroFadeVideoEffectId ||
    outroCircleVideoEffectId ||
    outroCinemaVideoEffectId ||
    outroCurtainVideoEffectId ||
    outroFocusVideoEffectId ||
    outroTvVideoEffectId ||
    outroGlitchVideoEffectId ||
    outroPixelateVideoEffectId ||
    outroShutterVideoEffectId ||
    outroBlindsVideoEffectId ||
    outroEyesVideoEffectId ||
    outroInkVideoEffectId ||
    outroZipperVideoEffectId ||
    outroBurnVideoEffectId ||
    outroFogVideoEffectId ||
    outroWiperVideoEffectId ||
    outroScratchCardVideoEffectId ||
    outroBalloonsVideoEffectId ||
    outroCloudsVideoEffectId ||
    outroPetalsVideoEffectId => EditorEffectPlacement.ending,
    _ => EditorEffectPlacement.wholeVideo,
  };

  /// Whether this type is an intro or an outro: it plays once over its
  /// window, revealing or covering the picture, rather than all through it.
  bool get isIntroOutro => placement != EditorEffectPlacement.wholeVideo;

  /// Whether an effect of this type can fade in and out (#11690): every one
  /// but an intro or an outro, which reveals or covers the picture over its
  /// whole window already, and the split screen, whose copies cannot show by
  /// degrees. See [EditorVideoEffect.withFades].
  bool get canFade => !isIntroOutro && builtIn != VideoEffectType.splitScreen;

  /// Whether this type is a look of the effect catalog, which is not among
  /// [values]: its color table is loaded (see [RemoteLook]).
  bool get isRemoteLook =>
      isRemoteLookId(customId) || customId == lookTableRendererId;

  /// Whether this type is a shader effect of the effect catalog, which is not
  /// among [values]: its shader text is loaded (see [RemoteShader]).
  bool get isRemoteShader =>
      isRemoteShaderId(customId) || customId == shaderFileRendererId;

  /// Whether an effect of this type can grow and shrink with how loud the
  /// video's sound is (#11693): every one that can fade, as the sound scales
  /// its strength the way a fade does, but two that take the place of the
  /// whole picture, the endless zoom and the zoetrope, which would come and go
  /// with every note, and seven that change the picture on
  /// their own already, where the sound's pulses on top could flash as often as
  /// the flash detector flags. The rainbow cycle turns its hues, which could
  /// swing a saturated red; see the native `RainbowCycle`. The color powder's
  /// clouds burst and the frozen window drifts, which do it over a light
  /// picture at their largest settings, and the sandstorm's gusts do it over a
  /// picture that is half light, as the sand drawing's waves do. The cube turns
  /// the picture's light and dark parts past each other, and the sparkler's
  /// sparks add up with the pulses over a red picture. Neither can a remote
  /// look or a loaded shader effect, which no flash check in the app has seen
  /// pulse. See [EditorVideoEffect.soundBand].
  bool get canFollowSound =>
      canFade &&
      !isRemoteLook &&
      !isRemoteShader &&
      customId != rainbowCycleVideoEffectId &&
      customId != colorPowderVideoEffectId &&
      customId != frozenWindowVideoEffectId &&
      customId != sandstormVideoEffectId &&
      customId != sandDrawingVideoEffectId &&
      customId != videoCubeVideoEffectId &&
      customId != sparklerVideoEffectId &&
      customId != endlessZoomVideoEffectId &&
      customId != zoetropeVideoEffectId;

  /// Whether the centre of an effect of this type can follow an object
  /// tracked in the video (#11691): every one whose centre can be moved
  /// both ways, by the `centerX` and `centerY` settings. See
  /// [EditorVideoEffect.centerPath].
  bool get canFollowObject =>
      customId != null &&
      effectSettingOf(this, EffectSettingKeys.centerX) != null &&
      effectSettingOf(this, EffectSettingKeys.centerY) != null;

  /// How a new effect of this type hits, for the effects whose hits can be
  /// timed: the bass hits last half a second and hit every half second, at
  /// 120 beats a minute, as the built-in zoom pulse punches; the heartbeat
  /// beats every 0.7 s, about 86 beats a minute, one lub-dub leading into the
  /// next (see [HeartbeatPulse.beatSeconds]); the blasts take 0.8 s to play
  /// out and hit again as one ends. `null` for any other type.
  HitTimingSettings? get hitTiming => switch (customId) {
    final id? when bassHitVideoEffectIds.contains(id) =>
      const HitTimingSettings(
        duration: Duration(milliseconds: 500),
        interval: Duration(milliseconds: 500),
      ),
    heartbeatVideoEffectId => const HitTimingSettings(
      duration: Duration(milliseconds: 700),
      interval: Duration(milliseconds: 700),
    ),
    final id? when blastVideoEffectIds.contains(id) => const HitTimingSettings(
      duration: Duration(milliseconds: 800),
      interval: Duration(milliseconds: 800),
    ),
    _ => null,
  };

  /// The look of this intro or outro, or `null` for any other type.
  IntroOutroLook? get introOutroLook => switch (customId) {
    introFadeVideoEffectId || outroFadeVideoEffectId => IntroOutroLook.fade,
    introCircleVideoEffectId ||
    outroCircleVideoEffectId => IntroOutroLook.circle,
    introCinemaVideoEffectId ||
    outroCinemaVideoEffectId => IntroOutroLook.cinema,
    introCurtainVideoEffectId ||
    outroCurtainVideoEffectId => IntroOutroLook.curtain,
    introFocusVideoEffectId || outroFocusVideoEffectId => IntroOutroLook.focus,
    introTvVideoEffectId || outroTvVideoEffectId => IntroOutroLook.tv,
    introCountdownVideoEffectId => IntroOutroLook.countdown,
    introGlitchVideoEffectId ||
    outroGlitchVideoEffectId => IntroOutroLook.glitch,
    introPixelateVideoEffectId ||
    outroPixelateVideoEffectId => IntroOutroLook.pixelate,
    introShutterVideoEffectId ||
    outroShutterVideoEffectId => IntroOutroLook.shutter,
    introBlindsVideoEffectId ||
    outroBlindsVideoEffectId => IntroOutroLook.blinds,
    introEyesVideoEffectId || outroEyesVideoEffectId => IntroOutroLook.eyes,
    introInkVideoEffectId || outroInkVideoEffectId => IntroOutroLook.ink,
    introZipperVideoEffectId ||
    outroZipperVideoEffectId => IntroOutroLook.zipper,
    introBurnVideoEffectId || outroBurnVideoEffectId => IntroOutroLook.burn,
    introFogVideoEffectId || outroFogVideoEffectId => IntroOutroLook.fog,
    introWiperVideoEffectId || outroWiperVideoEffectId => IntroOutroLook.wiper,
    introScratchCardVideoEffectId ||
    outroScratchCardVideoEffectId => IntroOutroLook.scratchCard,
    introBalloonsVideoEffectId ||
    outroBalloonsVideoEffectId => IntroOutroLook.balloons,
    introCloudsVideoEffectId ||
    outroCloudsVideoEffectId => IntroOutroLook.clouds,
    introPetalsVideoEffectId ||
    outroPetalsVideoEffectId => IntroOutroLook.petals,
    _ => null,
  };

  @override
  bool operator ==(Object other) =>
      other is EditorEffectType &&
      other.builtIn == builtIn &&
      other.customId == customId;

  @override
  int get hashCode => Object.hash(builtIn, customId);

  @override
  String toString() => 'EditorEffectType($name)';
}

/// An effect on the editor timeline: a built-in [VideoEffect], or a
/// [CustomVideoEffect] Divine renders natively (see [EditorEffectType]).
///
/// Its window, [startTime] to [endTime], is on the editor axis the timeline
/// draws; a `null` end reaches the end of the video. Effects that overlap in
/// time are combined, in list order.
class EditorVideoEffect extends Equatable {
  /// A built-in effect.
  const EditorVideoEffect({
    required this.id,
    required VideoEffect this.effect,
    bool onBeat = false,
  }) : custom = null,
       _onBeat = onBeat;

  /// An effect Divine renders natively; its `intensity` param drives it, next
  /// to any settings of its own, and its `onBeat` param says whether it fires
  /// on the beat.
  const EditorVideoEffect.custom({
    required this.id,
    required CustomVideoEffect this.custom,
  }) : effect = null,
       _onBeat = false;

  /// A new effect of [type] at [intensity], placed from [startTime] until
  /// [endTime]. [onBeat] only applies to a type that
  /// [EditorEffectType.supportsOnBeat], and [soundBand] to one that
  /// [EditorEffectType.canFollowSound]. A custom effect stores [settings] next
  /// to its intensity, and a built-in one those that differ from their
  /// defaults in its `VideoEffect.params` (see [effectSettingsOf]). A type
  /// that [EditorEffectType.isRemoteLook] also stores [remoteLook], which it
  /// cannot be read back without, and a loaded shader effect its
  /// [EditorEffectType.remoteShader].
  factory EditorVideoEffect.of({
    required String id,
    required EditorEffectType type,
    required double intensity,
    Duration? startTime,
    Duration? endTime,
    bool onBeat = false,
    EffectSoundBand? soundBand,
    Map<String, Object> settings = const {},
    RemoteLook? remoteLook,
  }) {
    final followed = type.canFollowSound ? soundBand : null;
    final builtIn = type.builtIn;
    if (builtIn != null) {
      return EditorVideoEffect(
        id: id,
        effect: VideoEffect(
          type: builtIn,
          intensity: intensity,
          startTime: startTime,
          endTime: endTime,
          // Only what the user changed, so an untouched effect stays the
          // plain one it always was.
          params: {
            for (final MapEntry(:key, :value) in settings.entries)
              if (value is num &&
                  value != effectSettingOf(type, key)?.defaultParam)
                key: value.toDouble(),
            if (followed != null) soundBandParam: followed.param.toDouble(),
          },
        ),
        onBeat: onBeat,
      );
    }
    return EditorVideoEffect.custom(
      id: id,
      custom: CustomVideoEffect(
        id: type.customId!,
        params: {
          for (final MapEntry(:key, :value) in settings.entries)
            if (key != onBeatParam) key: value,
          if (onBeat && type.supportsOnBeat) onBeatParam: true,
          if (followed != null) soundBandParam: followed.param,
          if (type.isRemoteLook) ...?remoteLook?.params,
          ...?type.remoteShader?.params,
          intensityParam: intensity,
        },
        startTime: startTime,
        endTime: endTime,
      ),
    );
  }

  /// Reads an entry written by [toMap].
  ///
  /// An entry without an id, as a saved library clip carries, gets
  /// [fallbackId]. Throws when the effect itself cannot be read, which
  /// includes a custom effect this build does not know, a remote look that
  /// does not say which color table it shows and a loaded shader effect that
  /// does not say what it is, asks for something this build does not have or
  /// comes with the id only the renderers use (see [shaderFileRendererId]).
  factory EditorVideoEffect.fromMap(
    Map<String, dynamic> map, {
    required String fallbackId,
  }) {
    final rawId = map[idKey];
    final id = rawId is String && rawId.isNotEmpty ? rawId : fallbackId;
    final custom = map[customKey];
    if (custom is Map) {
      final effect = CustomVideoEffect.fromMap(
        Map<String, dynamic>.from(custom),
      );
      if (EditorEffectType.ofCustom(effect) == null ||
          effect.id == shaderFileRendererId) {
        throw ArgumentError.value(effect.id, 'id', 'Unknown custom effect');
      }
      if (isRemoteLookId(effect.id) && RemoteLook.ofEffect(effect) == null) {
        throw ArgumentError.value(effect.id, 'id', 'Look without a table');
      }
      return EditorVideoEffect.custom(id: id, custom: effect);
    }
    return EditorVideoEffect(
      id: id,
      effect: VideoEffect.fromMap(map),
      onBeat: map[onBeatKey] == true,
    );
  }

  /// The map key the id is stored under, next to the effect's own fields.
  static const idKey = 'id';

  /// The map key [onBeat] is stored under; left out when it is `false`.
  static const onBeatKey = 'onBeat';

  /// The map key a custom effect is stored under. Older builds find no
  /// `type` next to it and skip the entry.
  static const customKey = 'custom';

  /// The param a custom effect reads its intensity from.
  static const intensityParam = 'intensity';

  /// The param a custom effect that fires on the beat stores `true` under;
  /// left out when it plays all through its window.
  static const onBeatParam = 'onBeat';

  /// The param a custom effect on the beat reads its beats from, when it is
  /// rendered: microseconds after the start of its window, in order. See
  /// [customVideoEffectRenderParams].
  static const beatsParam = 'beatsUs';

  /// The param a tunnel that plays all through its window reads how long one
  /// step takes from, when it is rendered, in microseconds. See
  /// [tunnelPeriodUs].
  static const periodParam = 'periodUs';

  /// The param the camcorder reads its date stamp from, when it is rendered,
  /// and the security cam the day of its timestamp: the glyphs of
  /// [dateStampGlyphsAsset] it writes, in order. See [camcorderStampGlyphs]
  /// and [cctvTimestampParams].
  static const stampParam = 'stamp';

  /// The param an intro or outro, and an effect that fades, reads how long
  /// its window lasts from, when it is rendered, in microseconds, so it is
  /// fully revealed or covered, or faded out, right where the window ends.
  /// The handheld sway, the speed lines and the hologram repeat over it, so
  /// they loop without a jump, the film burn burns through over it, the
  /// firelight blends its flicker back into its start over its last second,
  /// and the rainbow cycle turns a whole number of times over it; see
  /// [loopingEffectWindowUs]. See [customVideoEffectRenderParams].
  static const durationParam = 'durationUs';

  /// The param a flashing custom effect, lightning, a blast or the police
  /// lights, reads when it strikes from, when it is rendered: microseconds
  /// after the start of its window, in order. See [flashStrikesOnOutput] and
  /// [customVideoEffectRenderParams].
  static const strikesParam = 'strikesUs';

  /// The param lightning reads the shape of each bolt from, when it is
  /// rendered: [lightningBoltValueCount] values per strike, in the order of
  /// [strikesParam]. See [lightningBolt].
  static const boltsParam = 'bolts';

  /// The param the effect stores the [EffectSoundBand] it follows under (see
  /// [soundBand]), as its [EffectSoundBand.param], in a custom effect's params
  /// and a built-in one's `VideoEffect.params` alike; left out when it
  /// follows none. Rendered, a custom effect reads how loud that band is from
  /// [soundLevelsParam] instead, and a built-in one gets a
  /// `VideoEffect.strengthCurve`; see [customVideoEffectRenderParams] and
  /// [videoEffectsOnOutput].
  static const soundBandParam = 'followSound';

  /// The param a custom effect that follows the sound reads how loud it is
  /// from, when it is rendered: the share of its strength it shows, from 0 to
  /// 1, every [soundLevelStepParam] microseconds from the start of its window
  /// on the time its renderer counts in. See [customVideoEffectRenderParams].
  static const soundLevelsParam = 'soundLevels';

  /// The param that says how far apart the levels of [soundLevelsParam] lie,
  /// in microseconds.
  static const soundLevelStepParam = 'soundLevelStepUs';

  /// The param the effect stores how long it fades in under, in whole
  /// microseconds of the editor timeline, in a custom effect's params and a
  /// built-in one's `VideoEffect.params` alike; left out when it does not.
  /// Rendered, a custom effect reads it on the renderer's timeline instead
  /// (see [customVideoEffectRenderParams]), and a built-in one gets its own
  /// `VideoEffect.fadeIn` (see [videoEffectsOnOutput]).
  static const fadeInParam = 'fadeInUs';

  /// The param the effect stores how long it fades out under, as
  /// [fadeInParam] stores its fade in.
  static const fadeOutParam = 'fadeOutUs';

  /// The param a custom effect stores the path its centre follows under (see
  /// [centerPath]), as [EffectCenterPath.toParam] writes it; left out when
  /// its centre stays where `centerX` and `centerY` put it. Rendered, it
  /// reads [renderedCenterPathParam] instead; see
  /// [customVideoEffectRenderParams].
  static const centerPathParam = 'centerTrack';

  /// The param a custom effect whose centre follows an object reads where
  /// its centre is from, when it is rendered: its two shares of the frame,
  /// one place after the other, every [centerPathStepParam] microseconds
  /// from the start of its window on the time its renderer counts in. See
  /// [customVideoEffectRenderParams].
  static const renderedCenterPathParam = 'centerPath';

  /// The param that says how far apart the places of
  /// [renderedCenterPathParam] lie, in microseconds.
  static const centerPathStepParam = 'centerPathStepUs';

  /// Identifies the effect on the timeline and across undo steps.
  final String id;

  /// The built-in effect and its window, or `null` for a custom one.
  final VideoEffect? effect;

  /// The custom effect and its window, or `null` for a built-in one.
  final CustomVideoEffect? custom;

  /// Whether a built-in effect fires on the beat; a custom one keeps it in
  /// its params.
  final bool _onBeat;

  /// Whether the effect fires on the beats of the video's music instead of
  /// playing all through its window; see [videoEffectsOnOutput] and
  /// [customVideoEffectRenderParams]. Only for a type that
  /// [EditorEffectType.supportsOnBeat].
  bool get onBeat => effect != null
      ? _onBeat
      : custom!.params[onBeatParam] == true && type.supportsOnBeat;

  /// What the effect looks like.
  EditorEffectType get type => effect != null
      ? EditorEffectType.builtIn(effect!.type)
      : EditorEffectType.ofCustom(custom!) ??
            EditorEffectType.custom(custom!.id);

  /// Which version of its look a remote look shows; `null` for any other
  /// effect.
  RemoteLook? get remoteLook =>
      custom == null ? null : RemoteLook.ofEffect(custom!);

  /// How strong the effect is, from 0 to 1; for an intro or outro, the
  /// structure of its look (see [IntroOutroLook]).
  double get intensity =>
      effect?.intensity ?? customVideoEffectIntensity(custom!);

  /// Where the effect starts on the editor timeline; `null` from the start.
  Duration? get startTime => effect?.startTime ?? custom?.startTime;

  /// Where the effect ends on the editor timeline; `null` at the end.
  Duration? get endTime => effect != null ? effect!.endTime : custom!.endTime;

  /// Returns a copy placed at [startTime] until [endTime].
  ///
  /// The motion of its [shapeMask] and the path its centre follows (see
  /// [centerPath]) move along, as a moved layer's keyframes do, unless
  /// [keepsMaskOnFrames]: then they stay on the frames they were set on, as
  /// they do on a clip whose start is trimmed or on the second part of a
  /// split.
  EditorVideoEffect retimed({
    required Duration startTime,
    required Duration? endTime,
    bool keepsMaskOnFrames = false,
  }) {
    final shift = (this.startTime ?? Duration.zero) - startTime;
    final mask = keepsMaskOnFrames ? shapeMask?.shiftedBy(shift) : shapeMask;
    if (effect case final builtIn?) {
      return EditorVideoEffect(
        id: id,
        effect: VideoEffect(
          type: builtIn.type,
          intensity: builtIn.intensity,
          startTime: startTime,
          endTime: endTime,
          triggers: builtIn.triggers,
          params: builtIn.params,
          shapeMask: mask,
        ),
        onBeat: _onBeat,
      );
    }
    final custom = this.custom!;
    return EditorVideoEffect.custom(
      id: id,
      custom: CustomVideoEffect(
        id: custom.id,
        params: keepsMaskOnFrames
            ? customVideoEffectParamsShiftedBy(custom.params, shift)
            : custom.params,
        startTime: startTime,
        endTime: endTime,
        shapeMask: mask,
      ),
    );
  }

  /// The path the effect's centre follows an object along (#11691), or
  /// `null` when it stays where its `centerX` and `centerY` settings put it;
  /// only for a type that [EditorEffectType.canFollowObject]. See
  /// [withCenterPath].
  ///
  /// It is measured in the same frame as those settings, and its times count
  /// from the effect's start on the editor timeline. Like the motion of a
  /// [shapeMask], it moves along when the effect moves (see [retimed]).
  EffectCenterPath? get centerPath => type.canFollowObject
      ? EffectCenterPath.fromParam(_params[centerPathParam])
      : null;

  /// Returns a copy whose centre follows [path], or, for `null`, stays where
  /// its `centerX` and `centerY` settings put it, in the same place. A type
  /// that cannot follow an object (see [EditorEffectType.canFollowObject])
  /// gets no path.
  EditorVideoEffect withCenterPath(EffectCenterPath? path) {
    final custom = this.custom;
    if (custom == null) return this;
    final kept = type.canFollowObject ? path : null;
    return EditorVideoEffect.custom(
      id: id,
      custom: CustomVideoEffect(
        id: custom.id,
        params: {
          for (final MapEntry(:key, :value) in custom.params.entries)
            if (key != centerPathParam) key: value,
          if (kept != null) centerPathParam: kept.toParam(),
        },
        startTime: custom.startTime,
        endTime: custom.endTime,
        shapeMask: custom.shapeMask,
      ),
    );
  }

  /// Where the effect's centre is [time] after the effect starts: on its
  /// [centerPath] when it follows an object, and otherwise where its
  /// `centerX` and `centerY` settings put it. In shares of the frame's width
  /// from its left edge and of its height from its top edge.
  Offset centerAt(Duration time) {
    if (centerPath case final path?) return path.at(time);
    final values = effectSettingValuesOf(type, _params);
    double share(String key) =>
        (values[key] as num? ?? 0.5).toDouble().clamp(0.0, 1.0);
    return Offset(
      share(EffectSettingKeys.centerX),
      share(EffectSettingKeys.centerY),
    );
  }

  /// Returns a copy whose `centerX` and `centerY` settings put its centre at
  /// [center], in the same place; one whose type cannot follow an object
  /// (see [EditorEffectType.canFollowObject]) stays as it is.
  EditorVideoEffect withCenter(Offset center) {
    final custom = this.custom;
    if (custom == null || !type.canFollowObject) return this;
    return EditorVideoEffect.custom(
      id: id,
      custom: CustomVideoEffect(
        id: custom.id,
        params: {
          ...custom.params,
          EffectSettingKeys.centerX: center.dx.clamp(0.0, 1.0),
          EffectSettingKeys.centerY: center.dy.clamp(0.0, 1.0),
        },
        startTime: custom.startTime,
        endTime: custom.endTime,
        shapeMask: custom.shapeMask,
      ),
    );
  }

  /// The shape the effect is limited to, or `null` when it covers the whole
  /// frame; see [withShapeMask].
  LayerShapeMask? get shapeMask =>
      effect != null ? effect!.shapeMask : custom!.shapeMask;

  /// Returns a copy limited to [mask], or covering the whole frame when it is
  /// `null`, in the same place.
  ///
  /// The mask is measured in fractions of the frame the canvas shows, the
  /// part of the video the export keeps, as a timeline clip's mask is, and
  /// its keyframes count from the effect's start on the editor timeline (see
  /// `EffectShapeMask`).
  EditorVideoEffect withShapeMask(LayerShapeMask? mask) {
    if (effect case final builtIn?) {
      return EditorVideoEffect(
        id: id,
        effect: VideoEffect(
          type: builtIn.type,
          intensity: builtIn.intensity,
          startTime: builtIn.startTime,
          endTime: builtIn.endTime,
          triggers: builtIn.triggers,
          params: builtIn.params,
          fadeIn: builtIn.fadeIn,
          fadeOut: builtIn.fadeOut,
          shapeMask: mask,
        ),
        onBeat: _onBeat,
      );
    }
    final custom = this.custom!;
    return EditorVideoEffect.custom(
      id: id,
      custom: CustomVideoEffect(
        id: custom.id,
        params: custom.params,
        startTime: custom.startTime,
        endTime: custom.endTime,
        shapeMask: mask,
      ),
    );
  }

  /// How long the effect takes to grow from nothing to its intensity at the
  /// start of its window; [Duration.zero] when it starts at full strength.
  Duration get fadeIn =>
      type.canFade ? effectFadeOf(_params[fadeInParam]) : Duration.zero;

  /// How long the effect takes to shrink back to nothing at the end of its
  /// window; [Duration.zero] when it stops at full strength.
  Duration get fadeOut =>
      type.canFade ? effectFadeOf(_params[fadeOutParam]) : Duration.zero;

  /// Whether the effect fades in or out at all.
  bool get hasFade => fadeIn > Duration.zero || fadeOut > Duration.zero;

  /// The part of the video's sound the effect's strength follows, or `null`
  /// when it keeps its intensity; only for a type that
  /// [EditorEffectType.canFollowSound].
  EffectSoundBand? get soundBand =>
      type.canFollowSound ? EffectSoundBand.of(_params[soundBandParam]) : null;

  Map<String, Object?> get _params => custom?.params ?? effect!.params;

  /// Returns a copy that fades in over [fadeIn] and out over [fadeOut], in
  /// the same place; a fade of zero is left out of its params, so an effect
  /// that does not fade stays the plain one it always was. A type that
  /// cannot fade (see [EditorEffectType.canFade]) gets no fades.
  ///
  /// Fades that together outlast the window shrink when the effect is
  /// rendered; see [renderedEffectFades].
  EditorVideoEffect withFades({
    required Duration fadeIn,
    required Duration fadeOut,
  }) {
    final canFade = type.canFade;
    final fades = {
      if (canFade && fadeIn > Duration.zero) fadeInParam: fadeIn.inMicroseconds,
      if (canFade && fadeOut > Duration.zero)
        fadeOutParam: fadeOut.inMicroseconds,
    };
    bool isFade(String key) => key == fadeInParam || key == fadeOutParam;
    if (effect case final builtIn?) {
      return EditorVideoEffect(
        id: id,
        effect: builtIn.copyWith(
          params: {
            for (final MapEntry(:key, :value) in builtIn.params.entries)
              if (!isFade(key)) key: value,
            for (final MapEntry(:key, :value) in fades.entries)
              key: value.toDouble(),
          },
        ),
        onBeat: _onBeat,
      );
    }
    final custom = this.custom!;
    return EditorVideoEffect.custom(
      id: id,
      custom: CustomVideoEffect(
        id: custom.id,
        params: {
          for (final MapEntry(:key, :value) in custom.params.entries)
            if (!isFade(key)) key: value,
          ...fades,
        },
        startTime: custom.startTime,
        endTime: custom.endTime,
        shapeMask: custom.shapeMask,
      ),
    );
  }

  /// Returns a copy under [id], in the same place.
  EditorVideoEffect withId(String id) => effect != null
      ? EditorVideoEffect(id: id, effect: effect!, onBeat: onBeat)
      : EditorVideoEffect.custom(id: id, custom: custom!);

  /// Converts the entry into a map for the editor history.
  Map<String, dynamic> toMap() => effect != null
      ? {...effect!.toMap(), idKey: id, if (onBeat) onBeatKey: true}
      : {customKey: custom!.toMap(), idKey: id};

  @override
  List<Object?> get props => [id, effect, custom, _onBeat];
}

/// Whether an effect of [type] can fire on the beat: the effects with a clear
/// hit, such as a zoom punch, a glitch burst or a flash.
bool canFireOnBeat(VideoEffectType type) => switch (type) {
  VideoEffectType.zoomPulse ||
  VideoEffectType.pixelPulse ||
  VideoEffectType.rgbSplit ||
  VideoEffectType.glitch ||
  VideoEffectType.blockGlitch ||
  VideoEffectType.shake ||
  VideoEffectType.strobe ||
  VideoEffectType.negativeFlash => true,
  _ => false,
};

/// The picker category of the built-in effect [type]; exhaustive, so an
/// effect pro_video_editor adds cannot be left out.
EditorEffectCategory _builtInVideoEffectCategory(VideoEffectType type) =>
    switch (type) {
      VideoEffectType.vhs ||
      VideoEffectType.tvStatic ||
      VideoEffectType.oldFilm ||
      VideoEffectType.filmGrain ||
      VideoEffectType.signalInterference ||
      VideoEffectType.crt => EditorEffectCategory.retro,
      VideoEffectType.glitch ||
      VideoEffectType.rgbSplit ||
      VideoEffectType.pixelate ||
      VideoEffectType.pixelPulse ||
      VideoEffectType.blockGlitch => EditorEffectCategory.glitch,
      VideoEffectType.mirror ||
      VideoEffectType.kaleidoscope ||
      VideoEffectType.splitScreen ||
      VideoEffectType.wave => EditorEffectCategory.distort,
      VideoEffectType.strobe ||
      VideoEffectType.negativeFlash ||
      VideoEffectType.vignette ||
      VideoEffectType.glow => EditorEffectCategory.light,
      VideoEffectType.shake ||
      VideoEffectType.zoomPulse => EditorEffectCategory.motion,
    };

/// [effects] in the order the preview and the export draw them: the effects
/// that read earlier frames first, the one that starts latest ahead of the
/// others, then the other effects, then the looks, each in its own order.
///
/// The earlier frames an effect like Echo reads come unprocessed in the
/// preview and in the iOS export, but in the Android export from the custom
/// effect before it in the chain; the custom effects run first there, ahead
/// of the built-in ones. So the [EditorEffectType.readsEarlierFrames] effects
/// go first, where all three read the same frames, and whatever comes after
/// them, such as a comic look, draws over their trails and ghosts alike.
///
/// No two of them overlap (see [EditorEffectExclusiveGroup.earlierFrames]),
/// but on Android each also keeps the frames from its furthest offset before
/// its start, which can lie in the window of one that ends right there. The
/// one that starts latest therefore runs first: every effect ahead of another
/// starts no sooner than that one ends, so it only passes frames through, as
/// an Android stage does outside its window, everywhere the other one reads
/// from. Effects starting together, as two overlapping ones from before the
/// rule did, keep their own order.
///
/// A look grades the finished picture, like a colour filter, so it goes last,
/// and so do the colour splash, the cyberpunk and vaporwave looks and the
/// rainbow cycle listed with them: the splash keeps its colour in whatever the
/// other effects drew and turns the rest black and white, and the rainbow
/// cycle turns the hues of all of it. See
/// `adjustVideoEffectsOf` for Adjust, which goes after the looks.
List<CustomVideoEffect> customVideoEffectsInRenderOrder(
  Iterable<CustomVideoEffect> effects,
) {
  bool readsEarlierFrames(CustomVideoEffect effect) =>
      EditorEffectType.ofCustom(effect)?.readsEarlierFrames ?? false;
  bool isLook(CustomVideoEffect effect) =>
      EditorEffectType.ofCustom(effect)?.category == EditorEffectCategory.looks;
  final earlierFrames =
      [
        for (final (index, effect) in effects.indexed)
          if (readsEarlierFrames(effect)) (index, effect),
      ]..sort((a, b) {
        final byStart = (b.$2.startTime ?? Duration.zero).compareTo(
          a.$2.startTime ?? Duration.zero,
        );
        return byStart != 0 ? byStart : a.$1.compareTo(b.$1);
      });
  return [
    for (final (_, effect) in earlierFrames) effect,
    for (final effect in effects)
      if (!readsEarlierFrames(effect) && !isLook(effect)) effect,
    for (final effect in effects)
      if (isLook(effect)) effect,
  ];
}

/// [effects] with their windows moved from the editor timeline onto the
/// exported video, like [videoEffectsOnOutput] for built-in effects.
///
/// An effect on the beat fires on the [beats], on the exported video, that
/// fall in its window, and is left out when none does; see
/// [customVideoEffectRenderParams]. Lightning, the blasts and the police
/// lights strike where [flashStrikesOnOutput] says. An effect that follows
/// the sound grows and shrinks with [soundLevels]; see
/// [customVideoEffectRenderParams].
List<CustomVideoEffect> customVideoEffectsOnOutput(
  List<CustomVideoEffect> effects,
  TransitionTimelineMap timelineMap, {
  List<Duration> beats = const [],
  EffectSoundLevels? soundLevels,
}) {
  return [
    for (final effect in effects)
      if (customVideoEffectRenderParams(
            effect,
            timelineMap,
            beats,
            soundLevels: soundLevels,
          )
          case final params?)
        CustomVideoEffect(
          id: effect.id,
          params: params,
          startTime: timelineMap.editorToOutputOrNull(effect.startTime),
          endTime: timelineMap.editorToOutputOrNull(effect.endTime),
          shapeMask: effectShapeMaskOnOutput(
            effect.shapeMask,
            editorStart: effect.startTime,
            outputStart: timelineMap.editorToOutputOrNull(effect.startTime),
            toOutput: timelineMap.editorToOutput,
          ),
        ),
  ];
}

/// The params a renderer draws [effect] with, its window on the editor
/// timeline.
///
/// An effect that plays all through its window keeps its own; a tunnel also
/// gets how long one step takes, under [EditorVideoEffect.periodParam] (see
/// [tunnelPeriodUs]), the camcorder the glyphs of its date stamp, under
/// [EditorVideoEffect.stampParam] (see [camcorderStampGlyphs]), the security
/// cam those of its timestamp and when its clock starts (see
/// [cctvTimestampParams]), and an intro or outro how long its window lasts,
/// under [EditorVideoEffect.durationParam] (see [introOutroDurationUs]), as
/// do the handheld sway, the speed lines and the hologram, which repeat over
/// it, the film burn, which burns through over it, the firelight, whose
/// flicker blends back into its start over its last second, the rainbow
/// cycle, which turns a whole number of times over it, and the slow zoom,
/// which zooms once over it (see [loopingEffectWindowUs]). One on the beat
/// also gets the times it fires at, under [EditorVideoEffect.beatsParam]: the
/// [beats] of the exported video that fall in its window, as microseconds
/// after its start.
/// It moves with the time since it started in the preview as in the export,
/// so the beats are counted the same way. For a player whose
/// timeline is not the exported video's, [toPlayer] maps a time on the editor
/// timeline onto the player's, and the beats are counted on it.
///
/// A flashing one, lightning, a blast or the police lights, on the beat or
/// not, gets the times it strikes at instead, where [flashStrikesOnOutput]
/// says, under [EditorVideoEffect.strikesParam], counted the same way, and
/// lightning the shape of each bolt, under [EditorVideoEffect.boltsParam]. A
/// bass hit and the heartbeat get the times they hit at under
/// [EditorVideoEffect.strikesParam] too (see [_hitCandidates]), and they and
/// a blast how long one hit lasts, under [HitTimingSettings.hitParam].
///
/// An effect that fades in or out also gets its fades and how long its window
/// lasts, all on the time its renderer counts in, under
/// [EditorVideoEffect.fadeInParam], [EditorVideoEffect.fadeOutParam] and
/// [EditorVideoEffect.durationParam]; see [renderedEffectFades]. The window
/// of one that moves over it (see [loopingEffectWindowUs]) ends where the
/// export stops at the latest, as the one it moves over does, so it moves and
/// fades in the preview as in the export.
///
/// An effect that follows the sound (see [EditorVideoEffect.soundBand]) also
/// gets how loud its band is, from [soundLevels], under
/// [EditorVideoEffect.soundLevelsParam], one level every
/// [EditorVideoEffect.soundLevelStepParam] microseconds of the time its
/// renderer counts in from the start of its window; its renderer scales its
/// strength by them as by its fades. A player's time is mapped back onto the
/// editor timeline with [fromPlayer], which a [toPlayer] needs for it;
/// without one the levels are laid out as on the exported video. Without
/// [soundLevels], before the sound has been read, it keeps its strength.
///
/// An effect whose centre follows an object (see
/// [EditorVideoEffect.centerPath]) gets where its centre is instead of the
/// path it stores, under [EditorVideoEffect.renderedCenterPathParam], one
/// place every [EditorVideoEffect.centerPathStepParam] microseconds of the
/// time its renderer counts in from the start of its window, laid out as the
/// sound levels are; its renderer moves its centre between them in straight
/// lines and holds the last one after them.
///
/// Returns `null` for an effect on the beat without a beat in its window, or
/// a flashing one without a strike, which is left out, as a built-in one is.
Map<String, Object?>? customVideoEffectRenderParams(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap,
  List<Duration> beats, {
  Duration Function(Duration editorTime)? toPlayer,
  Duration Function(Duration playerTime)? fromPlayer,
  EffectSoundLevels? soundLevels,
}) {
  final params = _customVideoEffectRenderParams(
    effect,
    timelineMap,
    beats,
    toPlayer: toPlayer,
  );
  if (params == null || EditorEffectType.custom(effect.id).isIntroOutro) {
    return params;
  }
  final (:start, end: windowEnd) = _outputWindow(effect, timelineMap);
  final exportEnd = timelineMap.exportEnd;
  final usesLoopingWindow =
      effect.params[EditorVideoEffect.onBeatParam] != true &&
      _loopingVideoEffectIds.contains(effect.id);
  final end = usesLoopingWindow && start < exportEnd && windowEnd > exportEnd
      ? exportEnd
      : windowEnd;
  final fades = renderedEffectFades(
    fadeIn: effectFadeOf(effect.params[EditorVideoEffect.fadeInParam]),
    fadeOut: effectFadeOf(effect.params[EditorVideoEffect.fadeOutParam]),
    start: effect.startTime ?? Duration.zero,
    end: timelineMap.outputToEditor(end),
    toRendered: toPlayer ?? timelineMap.editorToOutput,
  );
  final band = customVideoEffectSoundBand(effect);
  final levels = band == null || soundLevels == null
      ? null
      : _renderedSoundLevels(
          effect,
          timelineMap,
          band,
          soundLevels,
          toPlayer: fromPlayer == null ? null : toPlayer,
          fromPlayer: fromPlayer,
        );
  final path = _renderedCenterPath(
    effect,
    timelineMap,
    toPlayer: fromPlayer == null ? null : toPlayer,
    fromPlayer: fromPlayer,
  );
  if (fades == null && levels == null && path == null) return params;
  return {
    for (final MapEntry(:key, :value) in params.entries)
      if (path == null || key != EditorVideoEffect.centerPathParam) key: value,
    if (path != null) ...{
      EditorVideoEffect.renderedCenterPathParam: path,
      EditorVideoEffect.centerPathStepParam:
          EffectCenterPath.step.inMicroseconds,
    },
    if (fades != null) ...{
      EditorVideoEffect.fadeInParam: fades.fadeIn.inMicroseconds,
      EditorVideoEffect.fadeOutParam: fades.fadeOut.inMicroseconds,
      EditorVideoEffect.durationParam: fades.window.inMicroseconds,
    },
    if (levels != null) ...{
      EditorVideoEffect.soundLevelsParam: levels,
      EditorVideoEffect.soundLevelStepParam:
          EffectSoundLevels.step.inMicroseconds,
    },
  };
}

/// The part of the video's sound the custom [effect] follows, or `null`; see
/// [EditorVideoEffect.soundBand].
EffectSoundBand? customVideoEffectSoundBand(CustomVideoEffect effect) =>
    EditorEffectType.custom(effect.id).canFollowSound
    ? EffectSoundBand.of(effect.params[EditorVideoEffect.soundBandParam])
    : null;

/// How loud [band] of [soundLevels] is over the window of [effect], one level
/// every [EffectSoundLevels.step] from its start up to and past its end, on
/// the time its renderer counts in: the player's timeline when [toPlayer]
/// maps onto it and [fromPlayer] back, and otherwise the exported video's.
List<double> _renderedSoundLevels(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap,
  EffectSoundBand band,
  EffectSoundLevels soundLevels, {
  Duration Function(Duration editorTime)? toPlayer,
  Duration Function(Duration playerTime)? fromPlayer,
}) {
  final (:start, :end) = _outputWindow(effect, timelineMap);
  const step = EffectSoundLevels.step;
  final editorStart = effect.startTime ?? Duration.zero;
  final renderedStart = toPlayer?.call(editorStart) ?? start;
  final renderedEnd = toPlayer?.call(timelineMap.outputToEditor(end)) ?? end;
  final window = math.max(0, (renderedEnd - renderedStart).inMicroseconds);
  final count = (window + step.inMicroseconds - 1) ~/ step.inMicroseconds + 1;
  Duration outputTimeAt(Duration rendered) => fromPlayer == null
      ? rendered
      : timelineMap.editorToOutput(fromPlayer(rendered));
  return [
    for (var index = 0; index < count; index++)
      soundLevels.at(band, outputTimeAt(renderedStart + step * index)),
  ];
}

/// [params] of a custom effect whose start moves [shift] earlier, with the
/// path its centre follows (see [EditorVideoEffect.centerPath]) [shift]
/// later, so the centre stays on the frames the object was tracked on, as
/// the keyframes of a shape mask do; [params] as they are without a path.
Map<String, Object?> customVideoEffectParamsShiftedBy(
  Map<String, Object?> params,
  Duration shift,
) {
  final path = EffectCenterPath.fromParam(
    params[EditorVideoEffect.centerPathParam],
  );
  if (path == null || shift == Duration.zero) return params;
  return {
    ...params,
    EditorVideoEffect.centerPathParam: path.shiftedBy(shift).toParam(),
  };
}

/// Where the centre of [effect] is over its window, as its two shares of the
/// frame one place after the other, every [EffectCenterPath.step] from its
/// start up to and past its end, on the time its renderer counts in, laid out
/// as [_renderedSoundLevels] lays out the levels; `null` when its centre
/// follows no object.
List<double>? _renderedCenterPath(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap, {
  Duration Function(Duration editorTime)? toPlayer,
  Duration Function(Duration playerTime)? fromPlayer,
}) {
  final type = EditorEffectType.ofCustom(effect);
  if (type == null || !type.canFollowObject) return null;
  final path = EffectCenterPath.fromParam(
    effect.params[EditorVideoEffect.centerPathParam],
  );
  if (path == null) return null;
  final (:start, :end) = _outputWindow(effect, timelineMap);
  const step = EffectCenterPath.step;
  final editorStart = effect.startTime ?? Duration.zero;
  final renderedStart = toPlayer?.call(editorStart) ?? start;
  final renderedEnd = toPlayer?.call(timelineMap.outputToEditor(end)) ?? end;
  final window = math.max(0, (renderedEnd - renderedStart).inMicroseconds);
  final count = (window + step.inMicroseconds - 1) ~/ step.inMicroseconds + 1;
  Duration editorTimeAt(Duration rendered) => fromPlayer == null
      ? timelineMap.outputToEditor(rendered)
      : fromPlayer(rendered);
  final centers = [
    for (var index = 0; index < count; index++)
      path.at(editorTimeAt(renderedStart + step * index) - editorStart),
  ];
  return [
    for (final center in centers) ...[center.dx, center.dy],
  ];
}

/// The glyphs of [dateStampGlyphsAsset] the date stamp of a camcorder with
/// [params] writes, in order: its day written its way, or none while its
/// stamp is off or it has no day, as one saved before it had a date would.
List<int> camcorderStampGlyphs(Map<String, Object?> params) {
  final values = effectSettingValuesOf(EditorEffectType.camcorder, params);
  if (values[EffectSettingKeys.stamp] != true) return const [];
  final layout =
      DateStampLayout.values[values[EffectSettingKeys.dateFormat]! as int];
  return layout.glyphs(values[EffectSettingKeys.date]! as int);
}

/// [params] of a security cam as its renderer draws them: the glyphs of
/// [dateStampGlyphsAsset] its timestamp writes before the clock, under
/// [EditorVideoEffect.stampParam], its day written its way or none when it
/// has no day, and the time of day its clock starts at, under
/// [EffectSettingKeys.time]. While its timestamp is off it gets neither, and
/// draws only its CAM 01.
Map<String, Object?> cctvTimestampParams(Map<String, Object?> params) {
  final values = effectSettingValuesOf(EditorEffectType.cctv, params);
  final shown = values[EffectSettingKeys.stamp] == true;
  final layout =
      DateStampLayout.values[values[EffectSettingKeys.dateFormat]! as int];
  return {
    for (final MapEntry(:key, :value) in params.entries)
      if (key != EffectSettingKeys.time) key: value,
    EditorVideoEffect.stampParam: shown
        ? layout.glyphs(values[EffectSettingKeys.date]! as int)
        : const <int>[],
    if (shown) EffectSettingKeys.time: values[EffectSettingKeys.time],
  };
}

/// How many glyphs of a security cam's timestamp the renderers can draw:
/// five vectors of four. A day, a space and the clock take nineteen.
const int cctvTimestampSlots = 20;

/// The glyphs of [dateStampGlyphsAsset] a security cam's timestamp writes
/// with the clock standing at [second], as its renderers draw it at the
/// effect's start: [day], a space (-1) and the clock as `hh:mm:ss`, or the
/// clock alone without a [day]; none without a [second].
List<int> cctvTimestampGlyphs(List<int> day, int? second) => second == null
    ? const []
    : [
        ...day,
        if (day.isNotEmpty) -1,
        ...dateStampTimeGlyphs(second),
      ];

/// A fade stored in an effect's params: whole microseconds (see
/// [EditorVideoEffect.fadeInParam]), and [Duration.zero] for none or anything
/// unreadable.
Duration effectFadeOf(Object? param) => param is num && param.isFinite
    ? Duration(microseconds: math.max(0, param.round()))
    : Duration.zero;

/// The fades [fadeIn] and [fadeOut] of an effect whose window runs from
/// [start] to [end] on the editor timeline, and the window itself, on the
/// time a renderer counts in, which [toRendered] maps editor times onto; or
/// `null` when the effect does not fade.
///
/// Fades that together outlast the window shrink in proportion until they
/// meet, as the native renderers shrink them, so the fade out is measured
/// back from the window's end. The renderers ramp the effect's strength along
/// an ease-in-out curve over them: the native `EffectFade` for Divine's own
/// effects, and pro_video_editor for the built-in ones.
({Duration fadeIn, Duration fadeOut, Duration window})? renderedEffectFades({
  required Duration fadeIn,
  required Duration fadeOut,
  required Duration start,
  required Duration end,
  required Duration Function(Duration editorTime) toRendered,
}) {
  if (fadeIn <= Duration.zero && fadeOut <= Duration.zero) return null;
  final window = end - start;
  if (window <= Duration.zero) return null;
  final fitted = effectFadesWithin(window, fadeIn: fadeIn, fadeOut: fadeOut);
  final renderedStart = toRendered(start);
  final renderedEnd = toRendered(end);
  return (
    fadeIn: toRendered(start + fitted.fadeIn) - renderedStart,
    fadeOut: renderedEnd - toRendered(end - fitted.fadeOut),
    window: renderedEnd - renderedStart,
  );
}

/// [fadeIn] and [fadeOut] shrunk in proportion until together they last no
/// longer than [window], as every renderer of an effect shrinks them. A fade
/// below zero counts as none.
({Duration fadeIn, Duration fadeOut}) effectFadesWithin(
  Duration window, {
  required Duration fadeIn,
  required Duration fadeOut,
}) {
  var inUs = math.max(0, fadeIn.inMicroseconds);
  var outUs = math.max(0, fadeOut.inMicroseconds);
  final windowUs = math.max(0, window.inMicroseconds);
  final total = inUs + outUs;
  if (total > windowUs) {
    inUs = inUs * windowUs ~/ total;
    outUs = outUs * windowUs ~/ total;
  }
  return (
    fadeIn: Duration(microseconds: inUs),
    fadeOut: Duration(microseconds: outUs),
  );
}

Map<String, Object?>? _customVideoEffectRenderParams(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap,
  List<Duration> beats, {
  Duration Function(Duration editorTime)? toPlayer,
}) {
  final timing = _hitTimingOf(effect);
  if ((bassHitVideoEffectIds.contains(effect.id) ||
          effect.id == heartbeatVideoEffectId) &&
      timing != null) {
    final times = _hitCandidates(effect, timelineMap, beats, timing);
    if (times.isEmpty) return null;
    final offsets = _offsetsInWindow(
      effect,
      timelineMap,
      times,
      toPlayer: toPlayer,
    );
    return {
      ...effect.params,
      EditorVideoEffect.strikesParam: effect.id == heartbeatVideoEffectId
          ? _spacedHeartbeatStrikes(offsets)
          : offsets,
      HitTimingSettings.hitParam: timing.duration.inMicroseconds,
    };
  }
  if (isFlashingCustomVideoEffect(effect.id)) {
    final times = flashStrikesOnOutput(effect, timelineMap, beats: beats);
    if (times.isEmpty) return null;
    return {
      ...effect.params,
      if (timing != null)
        HitTimingSettings.hitParam: timing.duration.inMicroseconds,
      EditorVideoEffect.strikesParam: _offsetsInWindow(
        effect,
        timelineMap,
        times,
        toPlayer: toPlayer,
      ),
      if (effect.id == lightningVideoEffectId)
        EditorVideoEffect.boltsParam: [
          for (var index = 0; index < times.length; index++)
            ...lightningBolt(index),
        ],
    };
  }
  if (effect.params[EditorVideoEffect.onBeatParam] != true) {
    if (EditorEffectType.custom(effect.id).isIntroOutro) {
      return {
        ...effect.params,
        EditorVideoEffect.durationParam: introOutroDurationUs(
          effect,
          timelineMap,
          toPlayer: toPlayer,
        ),
      };
    }
    if (effect.id == camcorderVideoEffectId) {
      return {
        ...effect.params,
        EditorVideoEffect.stampParam: camcorderStampGlyphs(effect.params),
      };
    }
    if (effect.id == cctvVideoEffectId) {
      return cctvTimestampParams(effect.params);
    }
    if (_loopingVideoEffectIds.contains(effect.id)) {
      return {
        ...effect.params,
        EditorVideoEffect.durationParam: loopingEffectWindowUs(
          effect,
          timelineMap,
          toPlayer: toPlayer,
        ),
      };
    }
    if (effect.id != tunnelVideoEffectId &&
        effect.id != spiralTunnelVideoEffectId) {
      return effect.params;
    }
    return {
      ...effect.params,
      EditorVideoEffect.periodParam: tunnelPeriodUs(
        effect,
        timelineMap,
        toPlayer: toPlayer,
      ),
    };
  }
  final start = timelineMap.editorToOutput(effect.startTime ?? Duration.zero);
  final end = timelineMap.editorToOutputOrNull(effect.endTime);
  final inWindow = [
    for (final beat in [...beats]..sort())
      if (beat >= start && (end == null || beat < end)) beat,
  ];
  final offsets = _offsetsInWindow(
    effect,
    timelineMap,
    switch (effect.id) {
      fireworksVideoEffectId => _spaced(inWindow, fireworksMinimumBeatGap),
      confettiCannonVideoEffectId => _spaced(
        inWindow,
        confettiCannonMinimumBeatGap,
      ),
      _ => inWindow,
    },
    toPlayer: toPlayer,
  );
  if (offsets.isEmpty) return null;
  return {
    ...effect.params,
    EditorVideoEffect.beatsParam: offsets,
    // What the cannons fired is gone from the air as their window ends.
    if (effect.id == confettiCannonVideoEffectId)
      EditorVideoEffect.durationParam: loopingEffectWindowUs(
        effect,
        timelineMap,
        toPlayer: toPlayer,
      ),
  };
}

/// A full double pulse in less than the shortest duration setting can make
/// high-contrast footage flicker. Space strikes on the renderer's clock so
/// fitting each pulse to the next strike cannot squeeze it below that floor.
List<int> _spacedHeartbeatStrikes(List<int> offsets) {
  final kept = <int>[];
  final minimumGapUs = HitTimingSettings.minDuration.inMicroseconds;
  for (final offset in offsets) {
    if (kept.isEmpty || offset - kept.last >= minimumGapUs) {
      kept.add(offset);
    }
  }
  return kept;
}

/// The shortest time between two launches of the fireworks on the beat.
///
/// A launch shows for 2.5 s, from its rockets rising to its sparks fading,
/// and the shader draws twelve bursts at once (`FireworksShow.SLOTS`).
/// Launches a quarter of a second apart keep every rocket in the air drawn
/// until it has faded; closer ones, on beats down to the 150 ms the beat
/// detection finds, would push the oldest sparks out before they fade.
const fireworksMinimumBeatGap = Duration(milliseconds: 250);

/// The shortest time between two shots of the confetti cannon on the beat.
///
/// Its pieces show for up to four seconds, and the shader draws the last two
/// shots (`ConfettiShots`), so closer ones would cut the oldest off in the air.
const confettiCannonMinimumBeatGap = Duration(seconds: 2);

/// [beats], sorted, without each beat closer than [gap] to the last one kept.
List<Duration> _spaced(List<Duration> beats, Duration gap) {
  final kept = <Duration>[];
  for (final beat in beats) {
    if (kept.isEmpty || beat - kept.last >= gap) {
      kept.add(beat);
    }
  }
  return kept;
}

/// The custom effects timed to their window when they play all through it:
/// the handheld sway, the speed lines and the hologram, which repeat over it,
/// and the tiny planet, which spins whole turns over it,
/// so one over the whole video ends where it began and loops without a jump,
/// the film burn, which burns through once over it, the firelight, whose
/// flicker blends back into its start over the window's last second, the
/// pixel stretch, whose cut line drifts back to where it began over the
/// window, the rainbow cycle, whose hues turn round a whole number of
/// times over it where that does not turn them too fast, the slow zoom,
/// which zooms once over it, the 3D tilt, whose card goes round a whole
/// number of times over it, the vinyl record and the lenticular card, which
/// turn and tilt a whole number of times over it, the day and night, the four
/// seasons and the cube, which go once round over it, the snow cover, which
/// grows until shortly before it ends, the endless zoom, which flies a whole
/// number of times into its print over it, the zoetrope, which turns by a whole
/// number of pictures over it, the confetti cannon, whose shots spread evenly
/// over it, and the instant photo and the frost, which have developed and grown
/// well before a short one ends; see
/// [loopingEffectWindowUs].
const Set<String> _loopingVideoEffectIds = {
  handheldSwayVideoEffectId,
  speedLinesVideoEffectId,
  tinyPlanetVideoEffectId,
  hologramVideoEffectId,
  filmBurnVideoEffectId,
  firelightVideoEffectId,
  pixelStretchVideoEffectId,
  rainbowCycleVideoEffectId,
  slowZoomVideoEffectId,
  tilt3dVideoEffectId,
  instantPhotoVideoEffectId,
  frostVideoEffectId,
  vinylVideoEffectId,
  lenticularVideoEffectId,
  dayNightVideoEffectId,
  fourSeasonsVideoEffectId,
  videoCubeVideoEffectId,
  snowCoverVideoEffectId,
  endlessZoomVideoEffectId,
  zoetropeVideoEffectId,
  confettiCannonVideoEffectId,
};

/// [times], on the exported video, as microseconds after the start of the
/// window of [effect]: on the exported video, or on the player's timeline when
/// [toPlayer] maps a time on the editor timeline onto one.
List<int> _offsetsInWindow(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap,
  List<Duration> times, {
  Duration Function(Duration editorTime)? toPlayer,
}) {
  final editorStart = effect.startTime ?? Duration.zero;
  final start = timelineMap.editorToOutput(editorStart);
  final playerStart = toPlayer?.call(editorStart);
  return [
    for (final time in times)
      (playerStart == null
              ? time - start
              : toPlayer!(timelineMap.outputToEditor(time)) - playerStart)
          .inMicroseconds,
  ];
}

/// How long after the start of its window lightning that does not follow the
/// beat first strikes.
const lightningFirstStrike = Duration(milliseconds: 300);

/// The gaps between the strikes of lightning that does not follow the beat,
/// in turn, so it strikes at irregular intervals; they fill the longest video
/// and start over for a longer window.
const lightningStrikeGaps = [
  Duration(milliseconds: 1400),
  Duration(milliseconds: 800),
  Duration(milliseconds: 2100),
  Duration(milliseconds: 1100),
  Duration(milliseconds: 1700),
];

/// The gap between two strikes of the police lights that do not follow the
/// beat, the left light and the right one taking turns. Each strike lights
/// one side up and lets it fade, one flash, so they flash twice a second.
const policeLightsStrikeGap = Duration(milliseconds: 500);

/// Where the flashing custom [effect], lightning, a blast or the police
/// lights, strikes on the exported video, in order; nowhere for any other
/// effect.
///
/// On the beat it strikes on the [beats], on the exported video, in its
/// window. Otherwise lightning first strikes [lightningFirstStrike] after its
/// start and then after each of [lightningStrikeGaps] in turn, a blast where
/// its [HitTimingSettings] say (see [_hitCandidates]), and the police lights
/// at the start of their window and then every [policeLightsStrikeGap]. Its
/// window ends where the video loops at the latest.
List<Duration> flashStrikesOnOutput(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap, {
  List<Duration> beats = const [],
}) {
  if (!isFlashingCustomVideoEffect(effect.id)) return const [];
  final (:start, :end) = _outputWindow(effect, timelineMap);
  if (effect.params[EditorVideoEffect.onBeatParam] == true) {
    return [
      for (final beat in [...beats]..sort())
        if (beat >= start && beat < end) beat,
    ];
  }
  if (_hitTimingOf(effect) case final timing?) {
    return _hitCandidates(effect, timelineMap, beats, timing);
  }
  if (effect.id == policeLightsVideoEffectId) {
    return [
      for (var at = start; at < end; at += policeLightsStrikeGap) at,
    ];
  }
  final strikes = <Duration>[];
  var at = start + lightningFirstStrike;
  for (var gap = 0; at < end; gap++) {
    strikes.add(at);
    at += lightningStrikeGaps[gap % lightningStrikeGaps.length];
  }
  return strikes;
}

/// The [HitTimingSettings] of [effect], or `null` for an effect whose hits
/// cannot be timed.
HitTimingSettings? _hitTimingOf(CustomVideoEffect effect) {
  final defaults = EditorEffectType.custom(effect.id).hitTiming;
  return defaults == null
      ? null
      : HitTimingSettings.fromParams(effect.params, defaults: defaults);
}

/// Where the [effect] that hits, with [timing], hits on the exported video:
/// on the [beats] in its window when it follows the beat, otherwise at the
/// start of its window and, while it repeats, every [HitTimingSettings.interval]
/// after. Its window ends where the video loops at the latest.
List<Duration> _hitCandidates(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap,
  List<Duration> beats,
  HitTimingSettings timing,
) {
  final (:start, :end) = _outputWindow(effect, timelineMap);
  if (effect.params[EditorVideoEffect.onBeatParam] == true) {
    return [
      for (final beat in [...beats]..sort())
        if (beat >= start && beat < end) beat,
    ];
  }
  if (!timing.repeats) return [if (start < end) start];
  return [for (var at = start; at < end; at += timing.interval) at];
}

/// How many values describe one bolt of lightning; see [lightningBolt].
const lightningBoltValueCount = 14;

/// The shape of the bolt lightning draws on its strike number [index], from 0,
/// as [lightningBoltValueCount] values the native `LightningVideoEffect` and
/// the picker tile's `shaders/lightning.frag` read; each strike looks
/// different, and the same in the preview and the export.
///
/// The bolt runs from just above the top edge down through eight zigzag
/// steps of equal height. The values are, in shares of the frame with y up
/// from the bottom: where it enters the top, where it ends, 55% to 85% of the
/// way down; the across positions of its eight corners; the across positions
/// of the three corners of a thinner branch that forks off at its third
/// corner and ends level with its sixth; and 1 when the bolt has that branch,
/// 0 when not.
///
/// Drawn from a small linear congruential generator seeded by [index], whose
/// numbers stay exact as doubles, so it gives the same bolt on every
/// platform.
List<double> lightningBolt(int index) {
  var state = (index * 7919 + 4421) % 65537;
  double next() {
    state = (75 * state + 74) % 65537;
    return state / 65537;
  }

  double step(double from, double shift, double random, double low) =>
      (from + shift + (random - 0.5) * 0.14).clamp(low, 1 - low);

  final top = 0.25 + 0.5 * next();
  final bottom = 0.15 + 0.3 * next();
  final corners = <double>[];
  var x = top;
  for (var i = 0; i < 8; i++) {
    x = step(x, 0, next(), 0.04);
    corners.add(x);
  }
  // The branch leans away from the middle of the frame.
  final lean = corners[2] < 0.5 ? -0.05 : 0.05;
  final branch = <double>[];
  var y = corners[2];
  for (var i = 0; i < 3; i++) {
    y = step(y, lean, next(), 0.02);
    branch.add(y);
  }
  final hasBranch = next() < 0.7 ? 1.0 : 0.0;
  return [top, bottom, ...corners, ...branch, hasBranch];
}

/// How long one step of a tunnel takes at [intensity] when nothing else
/// decides it: as long as the picture takes to grow from one copy to the size
/// of the one around it, at a zoom that doubles it every 1.2 seconds, or
/// [speed] times as fast. A smaller copy takes longer, so the zoom looks
/// equally fast at every intensity. The native `TunnelSteps` use the same.
Duration tunnelStepDuration(double intensity, {double speed = 1}) {
  final copyScale = 0.15 + 0.4 * intensity.clamp(0.0, 1.0);
  return Duration(
    microseconds: (-math.log(copyScale) / math.ln2 * 1200000 / speed).round(),
  );
}

/// How long one step of the tunnel [effect] takes, in microseconds, on the
/// time its renderer counts in: the exported video, or the player's timeline
/// when [toPlayer] maps onto one.
///
/// A whole number of steps fits into the effect's window on the exported
/// video, which ends where the export stops at the latest, also in a preview
/// that plays past it, so a tunnel over the whole video ends on the picture
/// it starts with and zooms on across the loop without a jump. The count is
/// how many steps of [tunnelStepDuration] the window holds, rounded to the
/// nearest whole number: rounding the count rather than the step keeps the
/// zoom speed, in steps a second, nearest the natural one. A window shorter
/// than half a step keeps the natural step.
int tunnelPeriodUs(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap, {
  Duration Function(Duration editorTime)? toPlayer,
}) {
  final intensity =
      (effect.params[EditorVideoEffect.intensityParam] as num?)?.toDouble() ??
      1;
  // Both tunnels share the one speed setting.
  final speed = effectSettingValuesOf(
    EditorEffectType.tunnel,
    effect.params,
  )[EffectSettingKeys.speed]!;
  final step = tunnelStepDuration(intensity, speed: speed as double);
  final (:output, :rendered) = _renderedWindow(
    effect,
    timelineMap,
    toPlayer: toPlayer,
  );
  if (output < step ~/ 2) return step.inMicroseconds;
  final steps = math.max(
    1,
    (output.inMicroseconds / step.inMicroseconds).round(),
  );
  return math.max(1, rendered.inMicroseconds ~/ steps);
}

/// How many cracks shattered glass runs out from its point of impact at
/// [size], its size setting: 14 at the default size, fewer as it grows, so the
/// shards between them are larger, at least 7 and at most 28. The native
/// `ShatteredGlassVideoEffect` counts them the same way.
int shatteredGlassCells(double size) =>
    (14 / (size.isFinite && size > 0 ? size : 1)).round().clamp(7, 28);

/// How long the window of the intro or outro [effect] lasts, in
/// microseconds, on the time its renderer counts in: the exported video, or
/// the player's timeline when [toPlayer] maps onto one.
///
/// The window ends where the export stops at the latest, also in a preview
/// that plays past it, so an outro over the end of the video has covered the
/// picture by the exported video's last frame. An intro or outro reveals or
/// covers the picture over exactly this long.
int introOutroDurationUs(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap, {
  Duration Function(Duration editorTime)? toPlayer,
}) => math.max(
  1,
  _renderedWindow(
    effect,
    timelineMap,
    toPlayer: toPlayer,
  ).rendered.inMicroseconds,
);

/// How long the window of the handheld sway, the speed lines, the hologram,
/// the film burn, the firelight, the pixel stretch, the rainbow cycle or the
/// slow zoom [effect] lasts, in microseconds, on the time its renderer counts
/// in: the exported video, or the player's timeline when [toPlayer] maps onto
/// one.
///
/// The first three repeat over exactly this long when they play all through
/// it: the sway drifts along a closed path through its noise (see the native
/// `HandheldSway`), the speed lines fit a whole number of rushes into it, and
/// the hologram a whole number of passes of its band (see the native
/// `Hologram`). The film burn spreads from its first spots at the window's
/// start to its widest at its end. The firelight blends its flicker back into
/// its start over the window's last second, the pixel stretch's cut line
/// blends back over it to where it began (and drifts less far in a window
/// shorter than 3 s; see the native `PixelStretchVideoEffect`), and the
/// rainbow cycle fits a whole number of turns into it, at least one and no
/// faster than its flash cap, and holds its hues still, unfaded, in a window
/// too short for one, shorter than a second and two thirds (see the native
/// `RainbowCycle`). The slow zoom zooms from where it starts at the window's
/// start to where it ends at its end (see the native `SlowZoom`).
/// The window ends where the export stops at the latest, also in a preview
/// that plays past it, so a sway or speed lines over the whole video end
/// where they began and loop without a jump, and each of these effects moves
/// in the preview as in the export.
int loopingEffectWindowUs(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap, {
  Duration Function(Duration editorTime)? toPlayer,
}) => math.max(
  1,
  _renderedWindow(
    effect,
    timelineMap,
    toPlayer: toPlayer,
  ).rendered.inMicroseconds,
);

/// The window of [effect] on the exported video, ending where the video loops
/// at the latest, as `output`, and the same stretch on the time its renderer
/// counts in as `rendered`: the player's timeline when [toPlayer] maps onto
/// one, and otherwise the exported video's.
///
/// It ends where the export stops at the latest, also on a map
/// [TransitionTimelineMap.throughAllClips], so an effect timed to its window
/// (an intro or outro covering the picture, a sway, speed lines, a hologram
/// or a tunnel repeating over it, a film burn burning through it or a slow
/// zoom zooming over it) moves in the preview as in the export; one that
/// starts past it runs to where the clips end.
({Duration output, Duration rendered}) _renderedWindow(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap, {
  Duration Function(Duration editorTime)? toPlayer,
}) {
  final (:start, :end) = _windowToExportEnd(effect, timelineMap);
  final output = end - start;
  return (
    output: output,
    rendered: toPlayer == null
        ? output
        : toPlayer(timelineMap.outputToEditor(end)) -
              toPlayer(effect.startTime ?? Duration.zero),
  );
}

/// The window of [effect] on the exported video, ending where the video loops
/// at the latest and where the export stops at the latest, also on a map
/// [TransitionTimelineMap.throughAllClips]; one that starts past where the
/// export stops runs to where the clips end.
({Duration start, Duration end}) _windowToExportEnd(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap,
) {
  final (:start, end: windowEnd) = _outputWindow(effect, timelineMap);
  final exportEnd = timelineMap.exportEnd;
  return (
    start: start,
    end: start < exportEnd && windowEnd > exportEnd ? exportEnd : windowEnd,
  );
}

/// The window of [effect] on the exported video, ending where the video loops
/// at the latest.
({Duration start, Duration end}) _outputWindow(
  CustomVideoEffect effect,
  TransitionTimelineMap timelineMap,
) {
  final start = timelineMap.editorToOutput(effect.startTime ?? Duration.zero);
  final loopPoint = timelineMap.loopPoint;
  final requestedEnd = timelineMap.editorToOutputOrNull(effect.endTime);
  return (
    start: start,
    end: requestedEnd == null || requestedEnd > loopPoint
        ? loopPoint
        : requestedEnd,
  );
}

/// How far an intro or outro covers the picture [progress] of the way
/// through its window, 0 to 1: from covered to open for an intro, the other
/// way round for an outro.
///
/// It eases in and out with no jolt at either end (smootherstep), so a
/// curtain's swing, [introOutroSwing], also starts and ends at rest. Mirrors
/// the native `IntroOutroProgress.amount`.
double introOutroCoverage(double progress, {required bool ending}) {
  final p = progress.clamp(0.0, 1.0);
  final eased = p * p * p * (p * (6 * p - 15) + 10);
  return ending ? eased : 1 - eased;
}

/// How far the bottom of a moving curtain trails behind its top
/// [progress] of the way through its window, 0 at both ends: for an outro it
/// rises to about 0.8 while the curtain closes, then turns negative about
/// three quarters of the way through and dips to about -0.2 as the cloth
/// swings past; an intro is the mirror image.
///
/// The cloth drags behind while it moves, and swings back as the motion speeds
/// up and slows down, so it trails most while the curtain speeds up and swings
/// a little past as it stops. The blinds' lower slats trail behind the top one
/// by it too, as if turned from the head rail. Mirrors the native
/// `IntroOutroProgress.swing`.
double introOutroSwing(double progress, {required bool ending}) {
  final p = progress.clamp(0.0, 1.0);
  final speed = 30 * p * p * (1 - p) * (1 - p) / 1.875;
  final pull = 60 * p * (1 - p) * (1 - 2 * p) / 5.7735027;
  final trail = 0.6 * speed + 0.4 * pull;
  return ending ? trail : -trail;
}

/// Where a new effect of [type] goes on the editor timeline, for a video that
/// ends at [timelineEnd] on it.
///
/// An effect over the whole video has neither a start nor an end. An intro
/// lasts its look's [IntroOutroLook.startingDuration] from the start of the
/// video, an outro as long up to its end; neither is longer than the video.
/// An outro stays open at its end, so it reaches the end of the video;
/// without a [timelineEnd], it is placed over the whole video.
({Duration? startTime, Duration? endTime}) defaultVideoEffectWindow(
  EditorEffectType type, {
  Duration? timelineEnd,
}) {
  final videoEnd = timelineEnd != null && timelineEnd > Duration.zero
      ? timelineEnd
      : null;
  final duration =
      type.introOutroLook?.startingDuration ?? introOutroEffectDuration;
  switch (type.placement) {
    case EditorEffectPlacement.wholeVideo:
      return (startTime: null, endTime: null);
    case EditorEffectPlacement.opening:
      return (
        startTime: Duration.zero,
        endTime: videoEnd == null || videoEnd > duration ? duration : videoEnd,
      );
    case EditorEffectPlacement.ending:
      if (videoEnd == null) return (startTime: null, endTime: null);
      final start = videoEnd - duration;
      return (
        startTime: start.isNegative ? Duration.zero : start,
        endTime: null,
      );
  }
}

/// [effects] with their windows moved from the editor timeline onto the
/// exported video, which an overlap transition makes shorter.
///
/// A `null` start or end stays open, so a whole-video effect runs from the
/// first output frame.
///
/// An effect [EditorVideoEffect.onBeat] fires on the [beats], on the
/// exported video, that fall in its window, and is left out when none does.
///
/// An effect that follows the sound (see [EditorVideoEffect.soundBand]) gets
/// a `VideoEffect.strengthCurve` through the levels of its band in
/// [soundLevels], one point every [EffectSoundLevels.step] of its window.
/// Without [soundLevels], before the sound has been read, it keeps its
/// strength.
///
/// The export and the live preview both time effects this way; the preview
/// passes [TransitionTimelineMap.throughAllClips], so its effects run on past
/// where the export stops.
List<VideoEffect> videoEffectsOnOutput(
  List<EditorVideoEffect> effects,
  TransitionTimelineMap timelineMap, {
  List<Duration> beats = const [],
  EffectSoundLevels? soundLevels,
}) {
  final loopPoint = timelineMap.loopPoint;
  final result = <VideoEffect>[];
  for (final entry in effects) {
    // Custom effects go through [customVideoEffectsOnOutput].
    final effect = entry.effect;
    if (effect == null) continue;
    final start = timelineMap.editorToOutputOrNull(effect.startTime);
    // Ends where the video loops at the latest, as a custom effect does, so
    // its fade out ends there too.
    final requestedEnd = timelineMap.editorToOutputOrNull(effect.endTime);
    final end = requestedEnd != null && requestedEnd > loopPoint
        ? loopPoint
        : requestedEnd;
    if (start != null && end != null && start >= end) continue;
    final strengthCurve = switch ((entry.soundBand, soundLevels)) {
      (final band?, final levels?) => _soundStrengthCurve(
        band,
        levels,
        start: start ?? Duration.zero,
        end: end ?? loopPoint,
      ),
      _ => null,
    };
    if (entry.onBeat) {
      final from = start ?? Duration.zero;
      final inWindow = [
        for (final beat in beats)
          if (beat >= from && (end == null || beat < end)) beat,
      ];
      if (inWindow.isEmpty) continue;
      final (:fadeIn, :fadeOut) = _outputFadesOf(effect, end, timelineMap);
      result.add(
        VideoEffect(
          type: effect.type,
          intensity: effect.intensity,
          startTime: start,
          endTime: end,
          triggers: inWindow,
          // Beat hits of a negative flash keep their default hold, as the
          // settings promise by hiding Length on the beat. The authored
          // params stay intact so continuous playback restores the length.
          params: {
            for (final MapEntry(:key, :value) in _rendererParamsOf(
              effect.params,
            ).entries)
              if (effect.type != VideoEffectType.negativeFlash ||
                  key != VideoEffectParams.length)
                key: value,
          },
          fadeIn: fadeIn,
          fadeOut: fadeOut,
          strengthCurve: strengthCurve,
          shapeMask: effectShapeMaskOnOutput(
            effect.shapeMask,
            editorStart: effect.startTime,
            outputStart: start,
            toOutput: timelineMap.editorToOutput,
          ),
        ),
      );
      continue;
    }
    final (:fadeIn, :fadeOut) = _outputFadesOf(effect, end, timelineMap);
    result.add(
      VideoEffect(
        type: effect.type,
        intensity: effect.intensity,
        startTime: start,
        endTime: end,
        params: _rendererParamsOf(effect.params),
        fadeIn: fadeIn,
        fadeOut: fadeOut,
        strengthCurve: strengthCurve,
        shapeMask: effectShapeMaskOnOutput(
          effect.shapeMask,
          editorStart: effect.startTime,
          outputStart: start,
          toOutput: timelineMap.editorToOutput,
        ),
      ),
    );
  }
  return result;
}

/// [mask], the shape mask of an effect starting at [editorStart] on the
/// editor timeline, with its keyframes counted from [outputStart], where the
/// effect starts on the exported video; `null` when there is none.
///
/// Its geometry stays in the frame the canvas shows: the live preview draws
/// the effects over exactly that frame, and the export moves the mask into
/// the frame it draws them on itself (see `effectMaskInFrame`).
LayerShapeMask? effectShapeMaskOnOutput(
  LayerShapeMask? mask, {
  required Duration? editorStart,
  required Duration? outputStart,
  required Duration Function(Duration editorTime) toOutput,
}) => mask?.retimedOnto(
  editorStart: editorStart ?? Duration.zero,
  renderedStart: outputStart ?? Duration.zero,
  toRendered: toOutput,
);

/// [params] of a built-in effect without its fades and the part of the sound
/// it follows, which go to the effect's own [VideoEffect.fadeIn],
/// [VideoEffect.fadeOut] and [VideoEffect.strengthCurve] instead.
Map<String, double> _rendererParamsOf(Map<String, double> params) => {
  for (final MapEntry(:key, :value) in params.entries)
    if (key != EditorVideoEffect.fadeInParam &&
        key != EditorVideoEffect.fadeOutParam &&
        key != EditorVideoEffect.soundBandParam)
      key: value,
};

/// The strength of a built-in effect from [start] to [end] on the exported
/// video that follows [band] of [soundLevels]: a point at either end and one
/// every [EffectSoundLevels.step] between them.
VideoEffectStrengthCurve _soundStrengthCurve(
  EffectSoundBand band,
  EffectSoundLevels soundLevels, {
  required Duration start,
  required Duration end,
}) {
  const step = EffectSoundLevels.step;
  final first = start.inMicroseconds ~/ step.inMicroseconds + 1;
  VideoEffectStrengthPoint pointAt(Duration time) => VideoEffectStrengthPoint(
    time: time,
    strength: soundLevels.at(band, time),
  );
  return VideoEffectStrengthCurve([
    pointAt(start),
    for (var row = first; step * row < end; row++) pointAt(step * row),
    if (end > start) pointAt(end),
  ]);
}

/// The fades of the built-in [effect], set on the editor timeline, on the
/// exported video, where its window ends at [outputEnd]; see
/// [renderedEffectFades]. A window without an end ends where the video loops.
({Duration fadeIn, Duration fadeOut}) _outputFadesOf(
  VideoEffect effect,
  Duration? outputEnd,
  TransitionTimelineMap timelineMap,
) {
  final endTime = effect.endTime;
  final fades = renderedEffectFades(
    fadeIn: effectFadeOf(effect.params[EditorVideoEffect.fadeInParam]),
    fadeOut: effectFadeOf(effect.params[EditorVideoEffect.fadeOutParam]),
    start: effect.startTime ?? Duration.zero,
    end: endTime != null && timelineMap.editorToOutput(endTime) == outputEnd
        ? endTime
        : timelineMap.outputToEditor(outputEnd ?? timelineMap.loopPoint),
    toRendered: timelineMap.editorToOutput,
  );
  return (
    fadeIn: fades?.fadeIn ?? Duration.zero,
    fadeOut: fades?.fadeOut ?? Duration.zero,
  );
}

/// Whether [type] flashes, so a video with it needs the flashing lights
/// warning until the flash check on its render has decided; see
/// [requiredContentLabelsForEffects].
bool isFlashingVideoEffect(VideoEffectType type) =>
    type == VideoEffectType.strobe || type == VideoEffectType.negativeFlash;

/// Whether the effect Divine registered under [id] flashes: lightning, the
/// blasts, whose white-hot or red-hot core or burst of smoke changes much of
/// the picture at once, and the police lights, whose saturated red and blue
/// wash over large parts of the picture in turn, a red flash in the sense of
/// WCAG 2.3.1 each time the red comes on. See [isFlashingVideoEffect].
///
/// The film burn does not flash: its glowing holes grow over its window and
/// shrink only as it fades out or follows the sound, which pulses at most
/// twice a second (see `audioLoudnessLevels`), and the glow along their rims
/// ripples slowly and over small areas.
bool isFlashingCustomVideoEffect(String id) =>
    id == lightningVideoEffectId ||
    id == policeLightsVideoEffectId ||
    blastVideoEffectIds.contains(id);

/// Whether the custom [effect] flashes: one of
/// [isFlashingCustomVideoEffect], or a loaded shader effect that says so (see
/// [ShaderSpec.flashes]).
bool flashesCustomVideoEffect(CustomVideoEffect effect) =>
    isFlashingCustomVideoEffect(effect.id) ||
    (RemoteShader.ofEffect(effect)?.spec.flashes ?? false);

/// How strong the custom [effect] is, from 0 to 1: its intensity param, or 1
/// without one.
double customVideoEffectIntensity(CustomVideoEffect effect) =>
    ((effect.params[EditorVideoEffect.intensityParam] as num?)?.toDouble() ?? 1)
        .clamp(0.0, 1.0);

/// The content warnings a video with the built-in [effects] and the
/// [customEffects] Divine renders itself must carry, whatever the creator
/// picks: [ContentLabel.flashingLights] when any of them flashes.
///
/// Derived from the effects every time rather than stored with the creator's
/// own picks, so the warning goes away again with the last flashing effect.
Set<ContentLabel> requiredContentLabelsForEffects(
  Iterable<VideoEffect> effects, {
  Iterable<CustomVideoEffect> customEffects = const [],
}) =>
    effects.any((e) => isFlashingVideoEffect(e.type) && e.intensity > 0) ||
        customEffects.any(
          (e) =>
              flashesCustomVideoEffect(e) && customVideoEffectIntensity(e) > 0,
        )
    ? const {ContentLabel.flashingLights}
    : const {};

/// Pieces shorter than this are dropped when an effect is cut out of another
/// one's window, rather than left as a sliver nobody could see or grab on the
/// timeline.
const minimumVideoEffectPiece = Duration(milliseconds: 100);

/// Cuts every other effect of its [EditorEffectExclusiveGroup] out of the
/// window of the effect with [keepId], so no two effects that read earlier
/// frames overlap.
///
/// A cut effect keeps whatever lies before and after that window; the part
/// after it becomes a new effect, named by [createId], whose animation starts
/// over there. The part before keeps the cut effect's fade in and the part
/// after its fade out. Returns `null` when [keepId] is in no such group or
/// overlaps none of its group.
List<EditorVideoEffect>? withoutExclusiveOverlaps(
  List<EditorVideoEffect> effects, {
  required String keepId,
  required String Function() createId,
}) {
  final kept = effects.where((e) => e.id == keepId).firstOrNull;
  final group = kept?.type.exclusiveGroup;
  if (kept == null || group == null) return null;
  final keptStart = kept.startTime ?? Duration.zero;
  final keptEnd = kept.endTime;

  var changed = false;
  final result = <EditorVideoEffect>[];
  for (final entry in effects) {
    final start = entry.startTime ?? Duration.zero;
    final end = entry.endTime;
    final overlaps =
        entry.id != keepId &&
        entry.type.exclusiveGroup == group &&
        (keptEnd == null || start < keptEnd) &&
        (end == null || keptStart < end);
    if (!overlaps) {
      result.add(entry);
      continue;
    }
    changed = true;
    // A cut edge shows the effect at full strength: the fade in stays with
    // the piece before the kept effect, the fade out with the one after it.
    if (keptStart - start >= minimumVideoEffectPiece) {
      result.add(
        entry
            .retimed(startTime: start, endTime: keptStart)
            .withFades(fadeIn: entry.fadeIn, fadeOut: Duration.zero),
      );
    }
    if (keptEnd != null &&
        (end == null || end - keptEnd >= minimumVideoEffectPiece)) {
      result.add(
        entry
            .retimed(startTime: keptEnd, endTime: end, keepsMaskOnFrames: true)
            .withFades(fadeIn: Duration.zero, fadeOut: entry.fadeOut)
            .withId(createId()),
      );
    }
  }
  return changed ? result : null;
}
