import Foundation
import divine_video_player
import pro_video_editor

/// Police lights: red and blue light washes in from the left and the right
/// edge of the slightly dimmed picture in turn.
///
/// Each light sits just beyond its edge, a little above the middle, and
/// lights the picture with a broad glow and a brighter core, more where the
/// picture is bright. The strikes take turns, the first the left light: each
/// lights its side up and lets it go dark again, one flash; see
/// ``PoliceLightsPulses``.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// dim the picture gets and how bright the lights are), `color` and `color2`
/// (the left light's and the right light's colour, as ARGB integers), `size`
/// (0.5–2: how far the lights reach, as a share of the default) and
/// `strikesUs`, when it strikes, in microseconds after the effect's start.
/// The Dart side times the strikes, on the beat or every half second, within
/// three flashes a second together with the video's other flashes, so this
/// draws them as they come. `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out.
final class PoliceLightsVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.policeLights"

  /// The lights' colours unless the user picks others, as ARGB integers.
  static let defaultLeft: Int64 = 0xFFFF_1F1F
  static let defaultRight: Int64 = 0xFF1F_4FFF

  private let intensity: Double
  private let fade: EffectFade
  private let strikesUs: [Int64]
  private let left: [Double]
  private let right: [Double]
  private let spread: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    strikesUs = LightningStrikes.strikes(params)
    left = Self.readColor(params, "color", fallback: Self.defaultLeft)
    right = Self.readColor(params, "color2", fallback: Self.defaultRight)
    spread = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in PoliceLightsVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in PoliceLightsVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    let pulse = PoliceLightsPulses.at(strikesUs: strikesUs, effectTimeUs: effectTimeUs)
    // Appended step by step: one chain of six arrays takes the release
    // compiler too long to type-check.
    var values: [Double] = [intensity, pulse[0], pulse[1], spread]
    values += left
    values.append(0)
    values += right
    return values
  }

  static let function = "divinePoliceLights"

  /// `q` is a pixel's distance from a light's centre in shares of the
  /// light's reach, which grows with the frame's width and height.
  static let source = """
    kernel void divinePoliceLights(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float2 uPulse = u[3].yz;
      float uSpread = u[3].w;
      float3 uLeft = u[4].xyz;
      float3 uRight = u[5].xyz;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 base = tap(frame, f, p);
      float2 reach = float2(0.5, 0.55) * uSize * uSpread;
      float y = (p.y - 0.62 * uSize.y) / reach.y;
      float2 qLeft = float2((p.x + 0.1 * uSize.x) / reach.x, y);
      float2 qRight = float2((1.1 * uSize.x - p.x) / reach.x, y);
      float left = dot(qLeft, qLeft);
      float right = dot(qRight, qRight);
      float3 light = uPulse.x * (0.8 * exp(-left) + 0.7 * exp(-5.0 * left)) * uLeft;
      light += uPulse.y * (0.8 * exp(-right) + 0.7 * exp(-5.0 * right)) * uRight;
      float3 lit = base * (1.0 - 0.3 * uIntensity) + uIntensity * light * (0.4 + 0.8 * base);
      target.write(float4(clamp(lit, 0.0, 1.0), 1.0), gid);
    }
    """
}

/// How far the police lights are lit at a moment. Mirrors the Android
/// `PoliceLightsPulses`.
///
/// The strikes take turns: the first, the third and so on light the left
/// light, the others the right one. Each lights its side up over ``riseUs``,
/// holds it until ``fallAtUs`` after the strike, and lets it go dark over
/// ``fallUs``, eased in and out, so it flashes once and is dark again long
/// before its side's next strike, at least two thirds of a second later. The
/// other side may light up while it is still going dark. Before the first
/// strike both are dark.
enum PoliceLightsPulses {
  /// How long a light takes to come on.
  static let riseUs: Int64 = 50_000

  /// When after its strike a light starts to go dark.
  static let fallAtUs: Int64 = 150_000

  /// How long a light takes to go dark.
  static let fallUs: Int64 = 250_000

  /// How far a light that struck `sinceUs` ago is lit, from 0 to 1.
  static func lit(sinceUs: Int64) -> Double {
    guard sinceUs >= 0 else { return 0 }
    let rise = ease(Double(sinceUs) / Double(riseUs))
    let fall = 1 - ease(Double(sinceUs - fallAtUs) / Double(fallUs))
    return rise * fall
  }

  /// How far the left light and the right one are lit `effectTimeUs` after
  /// the effect started, struck at `strikesUs`: the latest strike and the one
  /// before it, which may still be going dark on the other side.
  static func at(strikesUs: [Int64], effectTimeUs: Int64) -> [Double] {
    var pulse: [Double] = [0, 0]
    guard let index = LightningStrikes.index(strikesUs: strikesUs, effectTimeUs: effectTimeUs)
    else { return pulse }
    for k in max(0, index - 1)...index {
      pulse[k % 2] = max(pulse[k % 2], lit(sinceUs: effectTimeUs - strikesUs[k]))
    }
    return pulse
  }

  private static func ease(_ x: Double) -> Double {
    let c = min(1, max(0, x))
    return c * c * (3 - 2 * c)
  }
}
