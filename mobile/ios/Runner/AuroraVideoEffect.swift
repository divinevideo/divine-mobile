import Foundation
import divine_video_player
import pro_video_editor

/// Aurora: soft curtains of green light, violet towards their tops, ripple
/// and drift slowly across the upper part of the picture, as if the night sky
/// above the scene were glowing.
///
/// Three curtains hang one behind the other, the front one lowest and
/// brightest. Each has a lower edge that waves across the picture as three
/// sine waves travel along it at their own pace, so the curtains swing and
/// cross. Along that edge runs a bright green rim; above it the green fades
/// up and gives way to violet, which fades more slowly, and just below it the
/// light is cut off softly. Upright rays comb each curtain, drifting
/// sideways, and a faint violet haze lies over the top of the picture. The
/// light is added with a screen blend, so the picture is only ever
/// brightened.
///
/// Across, the curtains are measured in the frame's shorter side, so an
/// upright and a wide video show folds of the same size; down, in shares of
/// the height, so the curtains stay in the upper part of either. Every term
/// is a smooth function of the position and the time since the effect
/// started, so the preview and the export draw the same curtains, and
/// nothing flashes.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strong the light is), `hue` (0–360: how far the light's colours turn
/// around the colour wheel, in degrees), `reach` (0.2–0.8: how far down the
/// front curtain hangs, as a share of the height from the top; the curtains
/// behind it hang higher) and `speed` (0–3: how fast the curtains ripple and
/// drift, as a share of the default; 0 holds them still).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
final class AuroraVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.aurora"

  private let intensity: Double
  private let fade: EffectFade
  private let hue: [Double]
  private let reach: Double
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    hue = Self.turn(degrees: Self.readNumber(params, "hue", fallback: 0, in: 0...360))
    reach = Self.readNumber(params, "reach", fallback: 0.45, in: 0.2...0.8)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in AuroraVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in AuroraVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0
      ? [intensity, Double(effectTimeUs) / 1_000_000] + hue + [reach, speed] : nil
  }

  static let function = "divineAurora"

  /// `x` runs across in shorter sides from the left, `d` down in shares of
  /// the height from the top.
  static let source = """
    // c turned around the grey axis of the colour cube by the angle whose
    // cosine and sine hue holds.
    static float3 turnHue(float3 c, float2 hue) {
      float3 k = float3(0.57735);
      return c * hue.x + cross(k, c) * hue.y + k * dot(k, c) * (1.0 - hue.x);
    }

    static float3 curtain(float x, float d, float t, float edge, float rise, float phase) {
      float wave = 0.5 * sin(1.3 * x + 0.21 * t + phase) +
        0.32 * sin(3.1 * x - 0.33 * t + 2.0 * phase) +
        0.18 * sin(7.7 * x + 0.57 * t + 3.0 * phase);
      float h = edge * (1.0 + 0.3 * wave) - d;
      float below = max(-h, 0.0) / (0.05 * edge);
      float above = max(h, 0.0) / rise;
      float comb = 0.5 + 0.5 * sin(37.0 * x + 2.5 * sin(5.3 * x + 0.5 * t + phase) + 0.9 * t);
      float fine = 0.5 + 0.5 * sin(83.0 * x - 1.3 * t + 2.0 * phase);
      float rays = 0.35 + 0.45 * comb * comb + 0.2 * fine;
      float along = 0.55 + 0.45 * sin(2.3 * x - 0.29 * t + 4.0 * phase);
      float3 green = float3(0.2, 1.0, 0.55) * (exp(-above) * (0.7 + 0.6 * exp(-6.0 * above)));
      float3 violet = float3(0.7, 0.3, 1.0) * (0.6 * smoothstep(0.3, 1.6, above) * exp(-0.4 * above));
      return (green + violet) * (exp(-below * below) * rays * along);
    }

    kernel void divineAurora(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uTime = u[3].y;
      float2 uHue = u[3].zw;
      float uReach = u[4].x;
      float uSpeed = u[4].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float x = p.x / min(uSize.x, uSize.y);
      float d = 1.0 - p.y / uSize.y;
      float t = uTime * uSpeed;
      float3 light = curtain(x, d, t, uReach, 0.3 * uReach, 0.0) +
        0.75 * curtain(0.83 * x + 0.37, d, t, 0.72 * uReach, 0.26 * uReach, 1.7) +
        0.55 * curtain(1.21 * x - 0.61, d, t, 0.5 * uReach, 0.22 * uReach, 3.9);
      light += float3(0.28, 0.16, 0.55) * (0.3 * exp(-2.0 * d / uReach));
      float3 lit = clamp(turnHue(light, uHue) * uIntensity, 0.0, 1.0);
      float3 base = tap(frame, f, p);
      target.write(float4(1.0 - (1.0 - base) * (1.0 - lit), 1.0), gid);
    }
    """
}
