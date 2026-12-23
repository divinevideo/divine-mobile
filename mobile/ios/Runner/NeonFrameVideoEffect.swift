import Foundation
import divine_video_player
import pro_video_editor

/// Neon frame: a glowing neon tube runs round the picture, just inside its
/// edge, and lights it.
///
/// The tube is a rounded rectangle with a core that is nearly white and a glow
/// in two widths, which gets wider and brighter with the intensity, so it
/// swells when it follows the sound. Two brighter stretches wander round it by
/// an eighth at most, too little to flash. The picture is darkened a little and
/// lit in the tube's colour near it.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// brightly the tube glows), `size` (0.5–2: how thick it is, as a share of the
/// default) and `color` (the glow's). `fadeInUs`, `fadeOutUs` and `durationUs`
/// fade its strength in and out.
final class NeonFrameVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.neonFrame"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double
  private let color: [Double]

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    color = Self.readColor(params, "color", fallback: 0xFF1A_D9FF)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in NeonFrameVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in NeonFrameVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000, scale] + color
  }

  static let function = "divineNeonFrame"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `NeonFrameVideoEffect`'s shader line for line.
  static let source = """
    // Signed distance to a box of half-size b around the origin.
    static float box(float2 p, float2 b) {
      float2 q = abs(p) - b;
      return length(max(q, float2(0.0))) + min(max(q.x, q.y), 0.0);
    }

    kernel void divineNeonFrame(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uTime = u[3].y;
      float uScale = u[3].z;
      float3 uColor = float3(u[3].w, u[4].x, u[4].y);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float2 c = 0.5 * uSize;
      float inset = 0.065 * s;
      float corner = 0.09 * s;
      float d = abs(box(p - c, c - inset - corner) - corner);
      float tube = 0.0065 * s * uScale * (0.7 + 0.6 * k);
      // Two brighter stretches wander round the tube, slowly enough not to flash.
      float a = atan2(p.y - c.y, p.x - c.x + 0.0001);
      float run = 0.88 + 0.12 * cos(2.0 * a - 1.4 * uTime);
      float core = clamp(tube + 0.5 - d, 0.0, 1.0);
      float halo = 0.75 * exp(-max(d - tube, 0.0) / (0.016 * s * uScale)) + 0.4 * exp(-max(d - tube, 0.0) / (0.075 * s * uScale * (0.5 + 0.8 * k)));
      float3 base = tap(frame, f0, p);
      float3 color = base * (1.0 - 0.3 * k) + uColor * base * 0.5 * k * exp(-d / (0.2 * s));
      float3 light = clamp(uColor * halo * run * k, 0.0, 1.0);
      color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - light);
      color = mix(color, mix(uColor, float3(1.0), 0.95 * exp(-0.9 * d * d / (tube * tube))), core * min(3.0 * k, 1.0));
      target.write(float4(color, 1.0), gid);
    }
    """
}
