import Foundation
import divine_video_player
import pro_video_editor

/// Rainbow cycle: every hue of the picture turns slowly round the colour
/// wheel, red through yellow, green, cyan, blue and magenta back to red, while
/// its luminance stays exactly where it was.
///
/// It works in linear light. A colour is its luminance, as grey, plus a
/// colour part that adds no luminance; the colour part is turned round the
/// axis of the luminance weights, which keeps it adding none. A turned colour
/// that leaves the range a screen can show is pulled towards the grey of its
/// luminance until it fits, so it loses some colour but never brightens or
/// darkens. The intensity mixes the turned colours over the picture, in linear
/// light too, so it does not move the luminance either.
///
/// It must not flash (WCAG 2.3.1). Only the hue moves, so the general flash
/// rule, which follows luminance, cannot trip. The red flash rule can: on a
/// saturated red picture the reds come and go once a turn, one rise and one
/// fall of the red the flash detector follows. It flags seven such
/// changes within a second, so ``RainbowCycle/maxTurnsPerSecond`` keeps the
/// cycle far below that, however its speed and window are set. It only turns
/// in whole turns, which end where they began, and a window too short for one
/// at that pace, shorter than ``RainbowCycle/minCycleSeconds``, holds the hues
/// still, at full strength. The angle is worked out on the CPU from the
/// effect's own time, so the preview and the export turn alike.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the turned colours is mixed over the picture) and `speed`
/// (0.25–3: how fast the hues turn, as a share of
/// ``RainbowCycle/turnsPerSecond``). `fadeInUs`, `fadeOutUs` and `durationUs`
/// fade its strength in and out, except in a window too short to turn (see
/// ``RainbowCycle``), and `durationUs` is the window a whole number of turns
/// is fitted into. It does not follow the sound; see ``RainbowCycle/fade(_:)``.
final class RainbowCycleVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.rainbowCycle"

  private let intensity: Double
  private let fade: EffectFade
  private let turnsPerSecond: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = RainbowCycle.fade(params)
    let loopSeconds =
      max(0, (params[EffectFade.durationParam] as? NSNumber)?.doubleValue ?? 0) / 1_000_000
    turnsPerSecond = RainbowCycle.turnsPerSecond(
      speed: Self.readNumber(params, "speed", fallback: 1, in: 0.25...3),
      loopSeconds: loopSeconds)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in RainbowCycleVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in RainbowCycleVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = RainbowCycle.strength(
      fade: fade, effectTimeUs: effectTimeUs, turnsPerSecond: turnsPerSecond)
    let intensity = self.intensity * strength
    return intensity > 0
      ? [intensity, RainbowCycle.angle(effectTimeUs: effectTimeUs, turnsPerSecond: turnsPerSecond)]
      : nil
  }

  static let function = "divineRainbowCycle"

  /// The Android shader and the picker tile's `shaders/rainbow_cycle.frag`,
  /// line for line. `rainbowRoom` is how much of a colour part may be added
  /// to a grey before a channel leaves 0 to 1.
  static let source = """
    static float rainbowLinearChannel(float c) {
      return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
    }

    static float3 rainbowLinearRgb(float3 c) {
      return float3(rainbowLinearChannel(c.r), rainbowLinearChannel(c.g), rainbowLinearChannel(c.b));
    }

    static float rainbowSrgbChannel(float c) {
      return c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1.0 / 2.4) - 0.055;
    }

    static float rainbowRoom(float y, float d) {
      return d > 0.0 ? (1.0 - y) / d : (d < 0.0 ? y / -d : 1.0);
    }

    kernel void divineRainbowCycle(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float uIntensity = u[3].x;
      float uAngle = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 kLuma = float3(0.2126, 0.7152, 0.0722);
      float3 c = rainbowLinearRgb(tap(frame, f, p));
      float y = dot(c, kLuma);
      float3 d = c - y;
      float3 axis = normalize(kLuma);
      float3 turned = d * cos(uAngle) + cross(axis, d) * sin(uAngle);
      float fit = min(1.0, min(rainbowRoom(y, turned.r),
                               min(rainbowRoom(y, turned.g), rainbowRoom(y, turned.b))));
      float3 cycled = clamp(y + turned * fit, 0.0, 1.0);
      float3 lit = mix(c, cycled, uIntensity);
      target.write(float4(rainbowSrgbChannel(lit.r), rainbowSrgbChannel(lit.g),
                          rainbowSrgbChannel(lit.b), 1.0), gid);
    }
    """
}

/// How fast and how far the rainbow cycle turns the hues; Android's
/// `RainbowCycle`, line for line.
enum RainbowCycle {
  /// The turns a second at the default speed: one turn every five seconds.
  static let turnsPerSecond = 0.2

  /// The most turns a second the hues ever make, whatever the speed and the
  /// window: the catalog's fastest speed, three times the default. A saturated
  /// red then changes 1.2 times a second, one rise and one fall a turn, where
  /// the flash detector flags seven changes within one.
  static let maxTurnsPerSecond = 3 * turnsPerSecond

  /// The shortest window the hues turn in: one whole turn at
  /// ``maxTurnsPerSecond``, a second and two thirds. A shorter window holds
  /// them still instead, at full strength (see
  /// ``strength(fade:effectTimeUs:turnsPerSecond:)``), like any other look.
  ///
  /// A window that fits no whole turn would jump back at its loop. The flash
  /// detector counts the red changes of the whole frame together, so on a
  /// picture half red and half magenta one half turning away from red, the
  /// other turning into it and out again, and the first jumping back make four
  /// a loop, and a loop of 0.7 s or less flags. On a saturated red a turn of a
  /// single degree is already a red change, so no turn is small enough to hide
  /// that jump.
  static let minCycleSeconds = 1 / maxTurnsPerSecond

  /// How far round the colour wheel the hues stand in a window too short to
  /// turn them: a third of a turn, as the picker tile stands with reduced
  /// motion.
  static let stillTurn = 1.0 / 3

  /// The turns a second at `speed` times the default, over a window
  /// `loopSeconds` long, 0 when it is not known.
  ///
  /// A whole number of turns is fitted into the window, so an effect ends
  /// where it began and a video loops without a jump: the nearest one to the
  /// pace asked for, or the one below where rounding up would turn faster than
  /// ``maxTurnsPerSecond``, and at least one, which may turn faster than a
  /// slow pace asks for. A window shorter than ``minCycleSeconds``, too short
  /// for a whole turn within the cap, gets 0: it does not turn at all.
  static func turnsPerSecond(speed: Double, loopSeconds: Double) -> Double {
    let wanted = min(maxTurnsPerSecond, max(0, turnsPerSecond * speed))
    guard loopSeconds > 0 else { return wanted }
    if loopSeconds < minCycleSeconds { return 0 }
    let nearest = (loopSeconds * wanted).rounded()
    let turns =
      nearest / loopSeconds <= maxTurnsPerSecond ? nearest : (loopSeconds * wanted).rounded(.down)
    return max(1, turns) / loopSeconds
  }

  /// The fades in `params`, without the sound levels: the rainbow cycle does
  /// not follow the sound, and the Dart editor offers it no sound to follow.
  /// The sound's pulses, up to two a second, would swing the turned colours in
  /// and out on top of the turn, a red change at each rise and fall.
  static func fade(_ params: [String: Any]) -> EffectFade {
    EffectFade.read(params.filter { $0.key != EffectFade.soundLevelsParam })
  }

  /// How much of the effect's intensity shows `effectTimeUs` into its window:
  /// what `fade` leaves of it while the hues turn, and all of it at a
  /// `turnsPerSecond` of 0, in a window too short to turn them.
  ///
  /// A hue held still and faded in would swing the reds just as turning does,
  /// at every loop of a video that short: the first frames of each loop show
  /// the picture as it is and the next ones the turned hues. A 0.3 s video of
  /// a saturated red faded in over 0.1 s flashes. Where the hues turn, a fade
  /// is unseen: whole turns start and end on the picture as it is, where the
  /// fades show it.
  static func strength(fade: EffectFade, effectTimeUs: Int64, turnsPerSecond: Double) -> Double {
    turnsPerSecond > 0 ? fade.at(effectTimeUs) : 1
  }

  /// How far round the colour wheel the hues have turned `effectTimeUs` after
  /// the effect started, in radians from 0 up to a whole turn; at a
  /// `turnsPerSecond` of 0, which only a window too short to turn gets, they
  /// stand ``stillTurn`` round.
  static func angle(effectTimeUs: Int64, turnsPerSecond: Double) -> Double {
    let turns =
      turnsPerSecond > 0 ? Double(effectTimeUs) / 1_000_000 * turnsPerSecond : stillTurn
    return 2 * Double.pi * (turns - turns.rounded(.down))
  }
}
