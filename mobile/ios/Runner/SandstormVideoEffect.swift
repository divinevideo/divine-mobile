import Foundation
import divine_video_player
import pro_video_editor

/// Sandstorm: sand blows across the picture in gusts and swallows what lies
/// furthest away.
///
/// Four layers of noise, each finer and faster than the one before, make the
/// veils, which gusts thicken and thin over a few seconds. They hang heavier
/// the higher in the frame, where a landscape is further off. Grains streak by
/// in three sheets on top. The sand is as bright as the light of the scene,
/// which five spots of the picture tell, so it does not glow in the dark.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// thick the storm is), `speed` (0–3: how fast it blows, as a share of the
/// default; 0 holds it still), `direction` (-1 to blow to the left) and `color`
/// (the sand's). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in
/// and out.
final class SandstormVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.sandstorm"

  private let intensity: Double
  private let fade: EffectFade
  private let color: [Double]
  private let speed: Double
  private let direction: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    color = Self.readColor(params, "color", fallback: 0xFFD1_9E5C)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    direction = Self.readDirection(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in SandstormVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in SandstormVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000 * speed * direction] + color
  }

  static let function = "divineSandstorm"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `SandstormVideoEffect`'s shader line for line.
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

    static float bright(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    kernel void divineSandstorm(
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
      float3 uColor = float3(u[3].z, u[3].w, u[4].x);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 x = p / s;
      float k = uIntensity;
      float t = uTime;
      // Gusts come and go over a few seconds.
      float gust = 0.55 + 0.7 * noise(float2(0.6 * t, 3.0));
      // Veils of sand, each finer and faster than the one before.
      float lean = x.y + 0.12 * x.x;
      float low = noise(float2(1.2 * x.x - 0.9 * t, 2.3 * lean));
      float mid = noise(float2(2.9 * x.x - 2.4 * t + 1.5 * lean, 6.1 * lean + 0.7 * low + 11.0));
      float dust = noise(float2(7.0 * x.x - 4.6 * t - 3.0 * lean, 15.0 * lean + 0.8 * mid + 23.0));
      float fine = noise(float2(4.0 * x.x - 7.0 * t, 60.0 * lean + 1.5 * mid));
      float veil = 0.42 * low + 0.29 * mid + 0.17 * dust + 0.12 * fine;
      // Hot air bends what lies behind it.
      float3 color = tap(frame, f0, p + 0.006 * s * k * float2(mid - 0.5, fine - 0.5));
      // Sand is as bright as the light the scene has.
      float day = 0.2 * (bright(tap(frame, f0, 0.5 * uSize)) + bright(tap(frame, f0, float2(0.2, 0.75) * uSize)) + bright(tap(frame, f0, float2(0.8, 0.75) * uSize)) + bright(tap(frame, f0, float2(0.25, 0.3) * uSize)) + bright(tap(frame, f0, float2(0.75, 0.3) * uSize)));
      float3 sand = uColor * (0.38 + 0.68 * day);
      // What is further off, higher in the frame, sinks deeper into it.
      float height = p.y / uSize.y;
      float thick = smoothstep(0.22, 0.78, veil);
      float haze = k * (0.14 + 0.36 * height + gust * (0.95 * thick - 0.08));
      color *= mix(float3(1.0), uColor * 1.12, 0.6 * k);
      color = mix(color, sand * (0.74 + 0.36 * thick + 0.12 * fine), clamp(haze, 0.0, 0.92));
      // Grains in three sheets, streaked by their speed.
      for (int n = 0; n < 3; n++) {
        float layer = float(n);
        float cell = 0.014 + 0.013 * layer;
        float2 q = float2(x.x - (1.5 + 0.7 * layer) * t, x.y + 0.05 * layer * x.x + 0.02 * low);
        float2 g = float2(q.x / (3.4 * cell), q.y / cell + 19.0 * layer);
        g.x += 0.61 * floor(g.y);
        float2 id = floor(g);
        float3 h = hash3(id + 51.0 * layer);
        float2 d = g - id - float2(0.5, 0.25 + 0.5 * h.y);
        float grain = (1.0 - smoothstep(0.05, 0.2 + 0.25 * h.z, abs(d.x))) * (1.0 - smoothstep(0.03, 0.13, abs(d.y) * (1.1 - 0.2 * layer)));
        grain *= step(h.x, k * gust * (0.62 - 0.1 * layer)) * (0.35 + 0.5 * h.z);
        color = mix(color, sand * (0.75 + 0.75 * h.z), grain * min(4.0 * k, 1.0));
      }
      target.write(float4(color, 1.0), gid);
    }
    """
}
