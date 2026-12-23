import Foundation
import divine_video_player
import pro_video_editor

/// Insect eye: the picture as a fly sees it, through many small hexagonal
/// lenses, each showing its own small view of what lies around it.
///
/// Each lens samples the picture from its own middle outwards, further than it
/// covers and further still towards its rim, so it bulges and overlaps what its
/// neighbours show. Dark seams run between the lenses, a small light sits on
/// each, and the picture darkens towards its corners.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// each lens looks and how strongly the seams show) and `size` (0.5–2: how
/// large the lenses are, as a share of the default). `fadeInUs`, `fadeOutUs`
/// and `durationUs` fade its strength in and out.
final class InsectEyeVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.insectEye"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in InsectEyeVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in InsectEyeVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, scale] : nil
  }

  static let function = "divineInsectEye"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `InsectEyeVideoEffect`'s shader line for line.
  static let source = """
    kernel void divineInsectEye(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uScale = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float size = 0.17 * s * uScale;
      float2 c = 0.5 * uSize;
      // The nearer of two grids of middles makes the facets hexagons.
      float2 step2 = float2(1.0, 1.7320508) * size;
      float2 q = p - c;
      float2 a = q - step2 * floor(q / step2 + 0.5);
      float2 b = q - step2 * (floor(q / step2) + 0.5);
      float2 g = dot(a, a) < dot(b, b) ? a : b;
      float2 m = abs(g) / (0.5 * size);
      float e = max(m.x, 0.5 * m.x + 0.8660254 * m.y);
      float bulge = dot(g, g) / (size * size);
      // Each facet looks from its own place and sees far more than it covers.
      float2 seen = p - g + g * (2.6 + 2.4 * bulge);
      float3 color = tap(frame, f0, mix(p, seen, k));
      float pixel = 2.0 / size;
      float seam = smoothstep(0.955 - pixel, 0.975, e);
      color *= 1.0 - k * 0.4 * smoothstep(0.6, 1.0, e);
      float2 shine = g / size - float2(-0.17, 0.2);
      color += k * 0.28 * exp(-dot(shine, shine) / 0.008);
      color = mix(color, float3(0.03, 0.02, 0.035), k * 0.92 * seam);
      float far = dot(q, q) / dot(c, c);
      color *= 1.0 - k * 0.35 * far;
      target.write(float4(clamp(color, 0.0, 1.0), 1.0), gid);
    }
    """
}
