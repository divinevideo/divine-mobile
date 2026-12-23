import Foundation
import divine_video_player
import pro_video_editor

/// Line relief: the picture as lines across black, which its bright parts lift
/// into a mountain range.
///
/// The lines lie 2.4% of the shorter side apart, and the brightness under each
/// lifts it by up to nine times that. Each hides what lies behind it, so a
/// pixel looks at the twelve lines that can reach it, from the nearest back,
/// until one covers it. A steep line is drawn wider, so it keeps its thickness.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// high the bright parts lift the lines), `spacing` (0.5–2: how far apart the
/// lines lie, as a share of the default) and `color` (the lines'). `fadeInUs`,
/// `fadeOutUs` and `durationUs` fade its strength in and out.
final class LineReliefVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.lineRelief"

  private let intensity: Double
  private let fade: EffectFade
  private let spacing: Double
  private let color: [Double]

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    spacing = Self.readNumber(params, "spacing", fallback: 1, in: 0.5...2)
    color = Self.readColor(params, "color", fallback: 0xFFFF_FFFF)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in LineReliefVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in LineReliefVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, spacing] + color
  }

  static let function = "divineLineRelief"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `LineReliefVideoEffect`'s shader line for line.
  static let source = """
    kernel void divineLineRelief(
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
      float3 uColor = float3(u[3].z, u[3].w, u[4].x);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float gap = max(0.024 * s * uScale, 5.0);
      float pen = max(0.07 * gap, 0.6);
      float lift = 9.0 * gap * uIntensity;
      float first = floor(p.y / gap) - 10.0;
      float ink = 0.0;
      float open = 1.0;
      // From the nearest line back: each hides what is behind and below it.
      for (int i = 0; i < 12; i++) {
        float y = (first + float(i)) * gap;
        float a = dot(tap(frame, f0, float2(p.x - gap, y)), float3(0.299, 0.587, 0.114));
        float m = dot(tap(frame, f0, float2(p.x, y)), float3(0.299, 0.587, 0.114));
        float b = dot(tap(frame, f0, float2(p.x + gap, y)), float3(0.299, 0.587, 0.114));
        float level = 0.25 * (a + b) + 0.5 * m;
        float d = p.y - y - lift * level * sqrt(level);
        float slope = 0.75 * lift * sqrt(level) * (b - a) / gap;
        float wide = pen * min(sqrt(1.0 + slope * slope), 5.0) + 0.5;
        ink += open * clamp(wide - abs(d), 0.0, 1.0) * (0.45 + 0.55 * level);
        open *= 1.0 - clamp(wide - d, 0.0, 1.0);
      }
      float3 color = mix(tap(frame, f0, p), uColor * min(ink, 1.0), min(2.0 * uIntensity, 1.0));
      target.write(float4(color, 1.0), gid);
    }
    """
}
