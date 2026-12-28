import Foundation
import divine_video_player
import pro_video_editor

/// Snow cover: it snows, and the snow stays on the ground and grows up from the
/// bottom of the picture, until it lies as deep as it gets shortly before the
/// effect's window ends.
///
/// The flakes fall in four layers, from small and slow to large and soft; the
/// far ones fall behind the drift, the near ones in front of it.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much it snows, and how deep the snow comes to lie), `speed` (0–3: how fast
/// the flakes fall, as a share of the default) and `durationUs`, the window the
/// snow grows over; see ``grownAt``. `fadeInUs`, `fadeOutUs` and `durationUs`
/// fade its strength in and out.
final class SnowCoverVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.snowCover"

  private let intensity: Double
  private let fade: EffectFade
  private let speed: Double
  private let windowUs: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    windowUs = EffectRound(params: params).windowUs
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in SnowCoverVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in SnowCoverVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// How far the snow on the ground has grown, 0 to 1, `effectTimeUs` after
  /// the effect started: evenly over the first nine tenths of its window of
  /// `windowUs`.
  static func grown(_ effectTimeUs: Int64, windowUs: Double) -> Double {
    min(1, max(0, Double(effectTimeUs) / (0.9 * windowUs)))
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [
      strength, Double(effectTimeUs) / 1_000_000 * speed,
      Self.grown(effectTimeUs, windowUs: windowUs),
    ]
  }

  static let function = "divineSnowCover"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/snow_cover.frag` line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    static float noise(float2 p) {
      float2 i = floor(p);
      float2 f = p - i;
      f = f * f * (3.0 - 2.0 * f);
      return mix(mix(hash3(i).x, hash3(i + float2(1.0, 0.0)).x, f.x), mix(hash3(i + float2(0.0, 1.0)).x, hash3(i + float2(1.0, 1.0)).x, f.x), f.y);
    }

    // How high the drift n lies at x, both in shorter sides, `up` of its full
    // height.
    static float drift(float x, float n, float up) {
      float mounds = 0.6 * noise(float2(2.3 * x + 7.3 * n, 3.0 * n)) + 0.4 * noise(float2(5.2 * x + 3.1 * n, 9.0 + n));
      float lean = n < 0.5 ? 0.1 * (x - 0.5) * (x - 0.5) * 4.0 : 0.0;
      return up * ((0.42 - 0.12 * n) * (0.62 + 0.62 * mounds) + lean) - 0.02 * (1.0 - min(8.0 * up, 1.0));
    }

    // The flakes of the layer l over color at x, after t seconds, `much` of them.
    static float3 flakes(float3 color, float2 x, float l, float t, float much) {
      float cell = 0.075 + 0.055 * l;
      float2 g = float2(x.x + 0.03 * sin(0.7 * t + 1.9 * l + 3.0 * x.y), x.y + (0.13 + 0.075 * l) * t) / cell + 5.3 * l;
      float2 id = floor(g);
      float3 h = hash3(id + 17.0 * l + 2.0);
      float2 d = (fract(g) - 0.28 - 0.44 * h.xy) * cell;
      d.x += 0.12 * cell * sin(1.3 * t + 6.28 * h.z);
      float size = (0.0036 + 0.0024 * l + 0.0012 * l * l) * (0.6 + 0.8 * h.y);
      float soft = l > 2.5 ? 0.1 : 0.35;
      float flake = 1.0 - smoothstep(soft, 1.0, length(d) / size);
      return mix(color, float3(0.97, 0.985, 1.0), (0.92 - 0.12 * l) * flake * step(h.z, 0.85 * much));
    }

    kernel void divineSnowCover(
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
      float uGrown = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 x = p / s;
      float3 plain = tap(frame, f0, p);
      float3 color = plain;
      // Cold light, more so close to the snow.
      float grey = dot(plain, float3(0.299, 0.587, 0.114));
      color = mix(color, mix(color, float3(grey), 0.35) * float3(0.92, 0.98, 1.08), uIntensity);
      float up = uGrown * uIntensity;
      float white = drift(x.x, 0.0, up);
      color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - float3(0.5, 0.6, 0.75) * 0.5 * uIntensity * uGrown * exp(-max(x.y - white, 0.0) / 0.16));
      color = flakes(color, x, 0.0, uTime, uIntensity);
      color = flakes(color, x, 1.0, uTime, uIntensity);
      for (int i = 0; i < 3; i++) {
        float n = float(i);
        float top = drift(x.x, n, up);
        float slope = (drift(x.x + 0.012, n, up) - drift(x.x - 0.012, n, up)) / 0.024;
        float in0 = top - x.y;
        float lumps = noise(float2(9.0 * x.x, 15.0 * x.y) + 5.0 * n);
        float3 snow = mix(float3(0.7, 0.8, 0.94), float3(0.985, 0.992, 1.0), clamp(0.74 + 0.5 * slope - 1.5 * in0 + 0.09 * n + 0.22 * (lumps - 0.5), 0.0, 1.0));
        snow += 0.09 * exp(-max(in0, 0.0) / 0.011);
        // Crystals that catch the light.
        float2 g = p / max(0.0065 * s, 1.5);
        float3 h = hash3(floor(g) + 31.0 * n);
        snow += step(0.965, h.x) * (0.18 + 0.16 * sin(2.2 * uTime + 40.0 * h.y)) * exp(-9.0 * dot(fract(g) - 0.5, fract(g) - 0.5));
        snow += 0.035 * (noise(p / (0.004 * s)) - 0.5);
        color = mix(color, clamp(snow, 0.0, 1.0), smoothstep(-0.003, 0.004, in0) * min(12.0 * uGrown * uIntensity, 1.0));
      }
      color = flakes(color, x, 2.0, uTime, uIntensity);
      color = flakes(color, x, 3.0, uTime, uIntensity);
      target.write(float4(clamp(color, 0.0, 1.0), 1.0), gid);
    }
    """
}
