import Foundation
import divine_video_player
import pro_video_editor

/// Underwater: the picture as if filmed under water. Red goes first, then
/// green, more of both towards the bottom, a net of light dances over the
/// picture, soft rays fall in from above, and everything sways gently.
///
/// The net is the border between points that wander about in the cells of two
/// grids, laid over each other. The rays are noise along slanting lines,
/// strongest at the top. The sway shifts each pixel by under 1.5% of the
/// shorter side, and the picture is scaled up by up to 5% so its edges stay out
/// of sight.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the water shows), `depth` (0–2: how much colour the water swallows,
/// as a share of the default) and `speed` (0–3: how fast the light and the
/// water move, as a share of the default; 0 holds them still). `fadeInUs`,
/// `fadeOutUs` and `durationUs` fade its strength in and out.
final class UnderwaterVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.underwater"

  private let intensity: Double
  private let fade: EffectFade
  private let depth: Double
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    depth = Self.readNumber(params, "depth", fallback: 1, in: 0...2)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in UnderwaterVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in UnderwaterVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000 * speed, depth]
  }

  static let function = "divineUnderwater"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `UnderwaterVideoEffect`'s shader line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    static float noise(float2 x) {
      float2 i = floor(x);
      float2 f = fract(x);
      float2 w = f * f * (3.0 - 2.0 * f);
      float a = hash3(i).x;
      float b = hash3(i + float2(1.0, 0.0)).x;
      float c = hash3(i + float2(0.0, 1.0)).x;
      float d = hash3(i + float2(1.0, 1.0)).x;
      return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
    }

    // How far x lies from the nearest of the points that wander about in each
    // cell of the unit grid at the moment t: 0 at a point, up to about 1 on the
    // net between them.
    static float cells(float2 x, float t) {
      float2 id = floor(x);
      float2 f = x - id;
      float d = 8.0;
      for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
          float2 g = float2(float(i), float(j));
          float3 h = hash3(id + g);
          float2 o = g + 0.5 + 0.4 * sin(t * (0.7 + 0.5 * h.z) + 6.2831853 * h.xy) - f;
          d = min(d, dot(o, o));
        }
      }
      return sqrt(d);
    }

    kernel void divineUnderwater(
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
      float uDepth = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float t = uTime;
      float2 x = p / s;
      float2 sway = float2(sin(7.0 * x.y + 1.1 * t) + 0.5 * sin(15.0 * x.y - 1.7 * t + 1.0), sin(6.0 * x.x + 0.9 * t) + 0.5 * sin(13.0 * x.x + 1.4 * t + 2.0));
      float2 c = 0.5 * uSize;
      float2 q = c + (p - c) * (1.0 - 0.05 * k) + 0.009 * s * k * sway;
      float3 base = tap(frame, f0, q);
      // Water swallows red first, then green, and more of all the deeper.
      float high = p.y / uSize.y;
      float deep = uDepth * (1.25 - 0.5 * high);
      float3 wet = base * exp(-deep * float3(1.15, 0.28, 0.12));
      float3 water = mix(float3(0.0, 0.16, 0.26), float3(0.05, 0.5, 0.58), high);
      wet = mix(wet, water, clamp(0.36 * deep, 0.0, 0.8));
      float2 net = x * 4.2 + 0.25 * sway;
      float web = min(cells(net, t), cells(0.8 * net.yx + 11.0, 1.2 * t));
      web = smoothstep(0.38, 0.8, web);
      web *= web;
      float level = dot(base, float3(0.299, 0.587, 0.114));
      float fall = (p.x + 0.45 * p.y) / s;
      float rays = smoothstep(0.45, 0.95, 0.65 * noise(float2(5.0 * fall + 0.12 * t, 0.2 * t)) + 0.35 * noise(float2(13.0 * fall - 0.1 * t, 0.25 * t + 5.0)));
      float3 light = float3(0.55, 0.95, 0.9) * (web * (0.16 + 0.44 * level) * (0.5 + 0.5 * high) + 0.45 * rays * high * high);
      wet = 1.0 - (1.0 - clamp(wet, 0.0, 1.0)) * (1.0 - clamp(light, 0.0, 1.0));
      target.write(float4(mix(base, wet, k), 1.0), gid);
    }
    """
}
