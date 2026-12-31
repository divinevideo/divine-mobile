// ABOUTME: The effect styles the app brings along: mixes of its own effects
// ABOUTME: that go on a video in one tap, next to the ones the user saved.

import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoEffectType;

/// An effect of a ready-made style: how strong it is, from 0 to 1, and for a
/// look of the effect catalog the version the style shows.
typedef ReadyMadeEffect = ({
  EditorEffectType type,
  double intensity,
  RemoteLook? remoteLook,
});

/// How long the video is that the windows of [readyMadeEffectStyle] are laid
/// out on. Only an intro and an outro have one, and keep their length on any
/// other video; see [EffectStyle.placedOn].
const Duration _videoEnd = Duration(seconds: 6);

/// The style that puts [effects] on a video: an intro at its start, an outro at
/// its end, and any other over all of it. [id] starts the ids of its effects,
/// which are new again on every video.
EffectStyle readyMadeEffectStyle(String id, List<ReadyMadeEffect> effects) =>
    EffectStyle(
      videoEnd: _videoEnd,
      effects: [
        for (final (:type, :intensity, :remoteLook) in effects)
          _readyMadeEffect('$id-${type.name}', type, intensity, remoteLook),
      ],
    );

EditorVideoEffect _readyMadeEffect(
  String id,
  EditorEffectType type,
  double intensity,
  RemoteLook? remoteLook,
) {
  final window = defaultVideoEffectWindow(type, timelineEnd: _videoEnd);
  return EditorVideoEffect.of(
    id: id,
    type: type,
    intensity: intensity,
    remoteLook: remoteLook,
    startTime: window.startTime,
    endTime: window.endTime,
  );
}

/// A mix of effects the app brings along, for a creator who knows the mood
/// they want but not which of the many effects make it.
///
/// Each is an [EffectStyle] like the ones the user saves, so it goes on a
/// video the same way, and its effects can be changed or taken off one by one
/// afterwards. None flashes, as a creator who taps a mood does not expect the
/// content warning a flashing effect brings.
///
/// The effect catalog brings more of them; see `effectStyleOfMix`.
enum ReadyMadeEffectStyle {
  /// A tape from an old camcorder: worn VHS with light leaking in, REC and the
  /// date in the corners.
  homeVideo,

  /// A grainy, flickering old film in warm grey that opens and closes in a
  /// circle.
  silentMovie,

  /// Faded colours, a glow and discs of light: a dream or a memory.
  daydream,

  /// Late warm sun with a lens flare, and fireflies that are already out.
  summerEvening,

  /// Spots from a mirror ball and laser beams.
  clubNight,

  /// A neon city at night, in the rain.
  neonRain,

  /// Sickly green and dark, with fog on the ground and bats overhead.
  hauntedNight,

  /// A comic panel with speed lines rushing in.
  comicAction;

  /// The effects of the mix, to put on a video.
  EffectStyle get style => readyMadeEffectStyle(name, [
    for (final (type, intensity) in _mix)
      (type: type, intensity: intensity, remoteLook: null),
  ]);

  /// The effects of the mix with how strong each is, from 0 to 1.
  List<(EditorEffectType, double)> get _mix => switch (this) {
    homeVideo => const [
      (EditorEffectType.builtIn(VideoEffectType.vhs), 0.45),
      (EditorEffectType.lightLeak, 0.6),
      (EditorEffectType.camcorder, 0.6),
    ],
    silentMovie => [
      (const EditorEffectType.builtIn(VideoEffectType.oldFilm), 0.7),
      (EditorEffectType.silver, 0.8),
      (
        EditorEffectType.introCircle,
        IntroOutroLook.circle.startingIntensity,
      ),
      (
        EditorEffectType.outroCircle,
        IntroOutroLook.circle.startingIntensity,
      ),
    ],
    daydream => const [
      (EditorEffectType.builtIn(VideoEffectType.glow), 0.6),
      (EditorEffectType.bokeh, 0.6),
      (EditorEffectType.matte, 0.7),
    ],
    summerEvening => const [
      (EditorEffectType.lensFlare, 0.5),
      (EditorEffectType.fireflies, 0.7),
      (EditorEffectType.goldenHour, 0.8),
    ],
    clubNight => const [
      (EditorEffectType.disco, 0.6),
      (EditorEffectType.laser, 0.7),
      (EditorEffectType.builtIn(VideoEffectType.glow), 0.4),
    ],
    neonRain => const [
      (EditorEffectType.anamorphic, 0.6),
      (EditorEffectType.rain, 0.6),
      (EditorEffectType.cyberpunk, 0.8),
    ],
    hauntedNight => const [
      (EditorEffectType.fog, 0.6),
      (EditorEffectType.bats, 0.7),
      (EditorEffectType.horror, 0.8),
      (EditorEffectType.builtIn(VideoEffectType.vignette), 0.6),
    ],
    comicAction => const [
      (EditorEffectType.comic, 0.8),
      (EditorEffectType.speedLines, 0.6),
    ],
  };
}
