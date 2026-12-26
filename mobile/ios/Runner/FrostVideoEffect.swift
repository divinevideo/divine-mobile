import Foundation
import divine_video_player
import pro_video_editor

/// Frost: ice flowers grow over the picture from its edges towards the middle,
/// as on a cold window.
///
/// The ice is thickest at the edges and ends at a ragged line that moves in as
/// it grows. Its feathers lie in the cells of two grids, each turned at random,
/// with a spine and barbs that slant off it. Under the ice the picture is
/// blurred, bent a little and whitened.
///
/// The ice grows as an instant photo develops; see ``InstantPhotoDevelopment``.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// in the ice reaches) and `developUs` (0–5 s: how long it takes to grow, at
/// most 80% of the window; 0 shows it grown). `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade its strength in and out.
final class FrostVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.frost"

  private let intensity: Double
  private let fade: EffectFade
  private let growth: InstantPhotoDevelopment

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    growth = InstantPhotoDevelopment(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in FrostVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in FrostVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, growth.at(effectTimeUs)]
  }

  static let function = "divineFrost"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `FrostVideoEffect`'s shader line for line.
  static let source = """
    static float hash1(float2 p) {
      float3 q = fract(float3(p.xyx) * 0.1031);
      q += dot(q, q.yzx + 3.33);
      return fract((q.x + q.y) * q.z);
    }

    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    static float noise(float2 x) {
      float2 i = floor(x);
      float2 f = fract(x);
      float2 w = f * f * (3.0 - 2.0 * f);
      float a = hash1(i);
      float b = hash1(i + float2(1.0, 0.0));
      float c = hash1(i + float2(0.0, 1.0));
      float d = hash1(i + float2(1.0, 1.0));
      return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
    }

    // How strongly a feather of ice shows at x, 0 to 1: a spine across each cell
    // of the unit grid, turned at random, with barbs that slant off it.
    static float feathers(float2 x) {
      float2 id = floor(x);
      float ice = 0.0;
      for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
          float2 g = id + float2(float(i), float(j));
          float3 h = hash3(g);
          float2 d = x - g - 0.2 - 0.6 * h.xy;
          float a = 6.2831853 * h.z;
          d = float2(d.x * cos(a) + d.y * sin(a), d.y * cos(a) - d.x * sin(a));
          float along = 1.0 - smoothstep(0.35, 1.0, length(d));
          float spine = exp(-abs(d.y) / 0.022);
          float barb = abs(fract(7.0 * (d.x - 0.9 * abs(d.y))) - 0.5);
          float comb = (1.0 - smoothstep(0.06, 0.24, barb)) * exp(-abs(d.y) / 0.2);
          ice = max(ice, along * max(spine, 0.75 * comb));
        }
      }
      return ice;
    }

    kernel void divineFrost(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uGrown = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float2 x = p / s;
      // How far in from the edges the pixel lies, round where two of them meet.
      float2 low = exp(-x / 0.12);
      float2 high = exp(-(uSize - p) / (0.12 * s));
      float in0 = -0.12 * log(low.x + low.y + high.x + high.y);
      float ragged = 0.17 * (noise(4.0 * x) - 0.5) + 0.07 * (noise(13.0 * x + 5.0) - 0.5);
      // How thick the ice is here: whole at the edge, none past where it has grown.
      float thick = smoothstep(0.0, 0.22, 0.5 * k * uGrown - in0 + ragged) * min(5.0 * k * uGrown, 1.0);
      float2 bent = x + 0.05 * float2(noise(6.0 * x + 3.0), noise(6.0 * x + 19.0));
      float ice = max(feathers(3.6 * bent), 0.8 * feathers(8.5 * bent + 7.0));
      float grit = noise(p / max(0.006 * s, 1.5));
      float2 slip = 0.03 * s * thick * float2(noise(28.0 * x) - 0.5, noise(28.0 * x + 40.0) - 0.5);
      float3 seen = tap(frame, f0, p + slip);
      float3 haze = 0.25 * (tap(frame, f0, p + slip + float2(0.018, 0.0) * s * thick) + tap(frame, f0, p + slip - float2(0.018, 0.0) * s * thick) + tap(frame, f0, p + slip + float2(0.0, 0.018) * s * thick) + tap(frame, f0, p + slip - float2(0.0, 0.018) * s * thick));
      float white = thick * (0.3 + 0.55 * ice + 0.12 * grit);
      float3 color = mix(mix(seen, haze, thick), float3(0.88, 0.95, 1.0), clamp(white, 0.0, 0.92));
      target.write(float4(color, 1.0), gid);
    }
    """
}
