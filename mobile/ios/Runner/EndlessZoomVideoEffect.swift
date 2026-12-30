import Foundation
import divine_video_player
import pro_video_editor

/// Endless zoom: a print of the picture lies in the picture, with a print of its
/// own in it, and so on, and the eye flies into it for ever, or out of it.
///
/// One step of the flight takes the frame onto the print in it, so a whole step
/// looks as none does. A whole number of steps fills the effect's window, so an
/// effect over the whole video ends where it began and loops without a jump.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how large
/// the print is; none leaves the picture alone), `speed` (0–3: how fast the
/// flight is, as a share of the default; 0 holds it still), `direction` (1 into
/// the print, -1 out of it), `angle` (-45–45: how far each print is turned in its
/// picture, in degrees anticlockwise) and `centerX` and `centerY`, where the print
/// lies. `durationUs` is what the steps are fitted into; see ``ZoomFlight``.
/// `fadeInUs` and `fadeOutUs` blend the flight with the picture, and `centerPath`
/// moves the print along a followed object; see ``EffectCenter``.
final class EndlessZoomVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.endlessZoom"

  private let intensity: Double
  private let fade: EffectFade
  private let share: Double
  private let flight: ZoomFlight
  private let twist: Double
  private let center: EffectCenter

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    share = Self.share(intensity)
    flight = ZoomFlight(params: params)
    twist = Self.readNumber(params, "angle", fallback: 0, in: -45...45) * .pi / 180
    center = EffectCenter.read(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in EndlessZoomVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in EndlessZoomVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// How large the print is at `intensity`, as a share of the frame. Mirrors
  /// the Android `EndlessZoomVideoEffect.shareOf`.
  static func share(_ intensity: Double) -> Double { 0.2 + 0.4 * intensity }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let shown = fade.at(effectTimeUs)
    guard intensity > 0, shown > 0 else { return nil }
    // The print stays inside the picture.
    let at = center.at(effectTimeUs).map { min(1 - 0.5 * share, max(0.5 * share, $0)) }
    return [shown, share, flight.at(effectTimeUs), twist] + at
  }

  static let function = "divineEndlessZoom"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/endless_zoom.frag` line for line.
  static let source = """
    // q turned by the angle whose cosine and sine are a.
    static float2 turned(float2 q, float2 a) {
      return float2(a.x * q.x - a.y * q.y, a.y * q.x + a.x * q.y);
    }

    kernel void divineEndlessZoom(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uShare = u[3].y;
      float uPhase = u[3].z;
      float uTwist = u[3].w;
      float2 uCenter = float2(u[4].x, u[4].y);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 c = 0.5 * uSize;
      float3 plain = tap(frame, f0, p);
      float2 a = float2(cos(uTwist), sin(uTwist));
      float2 o = float2(uCenter.x - 0.5, 0.5 - uCenter.y) * uSize;
      // The point a step leaves where it is: x = o + share * turned(x).
      float2 m = float2(1.0 - uShare * a.x, uShare * a.y);
      float2 still = float2(m.x * o.x - m.y * o.y, m.y * o.x + m.x * o.y) / dot(m, m);
      float near0 = pow(uShare, uPhase);
      float2 b = float2(cos(uTwist * uPhase), sin(uTwist * uPhase));
      float rim = 0.011 * s;
      float3 sum = float3(0.0);
      for (int i = 0; i < 4; i++) {
        float2 at = i == 0 ? float2(-0.125, -0.375) : (i == 1 ? float2(0.375, -0.125) : (i == 2 ? float2(0.125, 0.375) : float2(-0.375, 0.125)));
        float2 x = still + near0 * turned(p + at - c - still, b);
        // Off the picture: on the one it is a print in.
        for (int n = 0; n < 3; n++) {
          float2 off = abs(x) - c;
          if (max(off.x, off.y) <= 0.0) break;
          x = o + uShare * turned(x, a);
        }
        float shade = 1.0;
        for (int n = 0; n < 7; n++) {
          float2 y = turned(x - o, float2(a.x, -a.y)) / uShare;
          float2 off = abs(y) - c;
          if (max(off.x, off.y) > 0.0) {
            // The shadow the print casts on the picture it lies on.
            float2 q = abs(y - float2(0.0, -0.02 * s)) - c;
            float away = length(max(q, float2(0.0)));
            shade = 1.0 - 0.5 * exp(-away / (0.05 * s));
            break;
          }
          x = y;
        }
        float2 inside = c - abs(x);
        float edge = min(inside.x, inside.y);
        // Prints have a white border.
        float3 seen = tap(frame, f0, x + c) * shade;
        sum += mix(float3(0.97, 0.96, 0.94), seen, step(rim, edge));
      }
      target.write(float4(mix(plain, 0.25 * sum, uIntensity), 1.0), gid);
    }
    """
}

/// How far into a step the endless zoom is: one step every three seconds at the
/// default `speed`, and always a whole number of steps over the effect's window,
/// at least one, so it ends where it began. Mirrors the Android `ZoomFlight`.
struct ZoomFlight {
  /// How long a step takes at the default speed.
  static let stepUs = 3_000_000.0

  private let round: EffectRound
  private let steps: Double
  private let outwards: Bool

  init(params: [String: Any]) {
    round = EffectRound(params: params)
    let speed = ShaderVideoEffect.readNumber(params, "speed", fallback: 1, in: 0...3)
    steps = speed > 0 ? max(1, (speed * round.windowUs / Self.stepUs + 0.5).rounded(.down)) : 0
    outwards = ShaderVideoEffect.readDirection(params) < 0
  }

  /// How much of a step is behind it, 0 to 1, `effectTimeUs` after its window
  /// started.
  func at(_ effectTimeUs: Int64) -> Double {
    let flown = steps * round.at(effectTimeUs)
    let step = flown - flown.rounded(.down)
    return outwards && step > 0 ? 1 - step : step
  }
}
