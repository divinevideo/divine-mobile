import Foundation
import divine_video_player
import pro_video_editor

/// Burning motion: flames rise from wherever something in the picture moves.
///
/// The flames over a pixel come from what moved below it: points down a column
/// that sways with rising noise are checked for movement, the difference
/// between two earlier frames, the lower ones in the newer pair and the higher
/// ones in the older, so the fire goes on rising after what lit it has passed.
/// The earlier frames are read an eighth of the size, where noise and grain do
/// not count as movement.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strong the fire is), `sensitivity` (0–1: how little movement lights it),
/// `size` (0.5–1.5: how high the flames reach, as a share of the default) and
/// `speed` (0–2: how fast they rise, as a share of the default; any faster they
/// could flash). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in
/// and out.
final class BurningMotionVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.burningMotion"

  private let intensity: Double
  private let fade: EffectFade
  private let spread: Double
  private let reach: Double
  private let speed: Double

  override var historyOffsetsUs: [Int64] { [3, 6, 12].map(TimeVideoEffects.frameOffsetUs) }

  override var historyScale: Double { 0.125 }

  override var repeatsNewer: Bool { true }

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    spread = Self.spread(Self.readNumber(params, "sensitivity", fallback: 0.5, in: 0...1))
    reach = Self.readNumber(params, "size", fallback: 1, in: 0.5...1.5)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in BurningMotionVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in BurningMotionVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// How far the change that counts as movement is scaled at `sensitivity`:
  /// 0.6 at the default 0.5, smaller as it rises. Mirrors the Android
  /// `BurningMotionVideoEffect.spreadOf`.
  static func spread(_ sensitivity: Double) -> Double {
    max(0.2, 1.2 - 1.2 * sensitivity)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [strength, Double(effectTimeUs) / 1_000_000 * speed, spread, reach]
  }

  static let function = "divineBurningMotion"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/burning_motion.frag` line for line, but for
  /// where the earlier frames come from.
  static let source = """
    // The earlier frame n at q, 0 the newest.
    static float3 earlier(texture2d<float, access::sample> earlier0, texture2d<float, access::sample> earlier1,
      texture2d<float, access::sample> earlier2, Frame f0, float2 q, float n) {
      q = clamp(q, float2(0.5), f0.size - 0.5);
      if (n < 0.5) return earlierAt(earlier0, f0, q);
      if (n < 1.5) return earlierAt(earlier1, f0, q);
      return earlierAt(earlier2, f0, q);
    }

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

    // How much moved at q between two earlier frames, older ones once `age` is
    // past a half.
    static float moved(texture2d<float, access::sample> earlier0, texture2d<float, access::sample> earlier1,
      texture2d<float, access::sample> earlier2, Frame f0, float2 q, float age, float spread) {
      float n = step(0.5, age);
      return smoothstep(0.09 * spread, 0.3 * spread, length(earlier(earlier0, earlier1, earlier2, f0, q, n) - earlier(earlier0, earlier1, earlier2, f0, q, n + 1.0)));
    }

    kernel void divineBurningMotion(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> earlier0 [[texture(2)]],
      texture2d<float, access::sample> earlier1 [[texture(3)]],
      texture2d<float, access::sample> earlier2 [[texture(4)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uTime = u[3].y;
      float uSpread = u[3].z;
      float uReach = u[3].w;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float3 color = tap(frame, f0, p);
      float reach = 0.42 * uReach * s;
      float2 x = p / s;
      // The air the flames rise in: it bends them, more the higher they are.
      float t = uTime;
      float2 flow = float2(noise(float2(5.0 * x.x + 9.0, 4.0 * x.y - 2.2 * t)), noise(float2(11.0 * x.x, 9.0 * x.y - 4.1 * t + 30.0))) - 0.5;
      // Tongues that stretch upwards and split.
      float2 lick = float2(15.0 * x.x + 3.2 * flow.x + 1.5 * flow.y, 4.2 * x.y - 3.1 * t);
      float tongue = 0.62 * noise(lick) + 0.38 * noise(float2(2.3 * lick.x + 7.0, 2.1 * lick.y - 1.3 * t));
      float heat = 0.0;
      float glow = 0.0;
      for (int i = 0; i < 36; i++) {
        float age = (float(i) + 0.5) / 36.0;
        float m = moved(earlier0, earlier1, earlier2, f0, p - float2((0.5 * flow.x + 0.22 * flow.y) * age * reach, age * reach), age, uSpread);
        // The higher above what moved, the narrower the tongues that get there.
        float gate = smoothstep(0.2 + 0.62 * age, 0.5 + 0.55 * age, tongue);
        heat += m * gate * (1.0 - 0.6 * age) * smoothstep(0.0, 0.2, age + 0.05);
        glow += m * (1.0 - age) / 18.0;
      }
      heat = (1.0 - exp(-0.165 * heat)) * uIntensity;
      // From a dark red edge through orange to a yellow heart.
      float cover = smoothstep(0.04, 0.4, heat);
      float3 fire = mix(float3(0.72, 0.07, 0.0), float3(1.0, 0.42, 0.03), smoothstep(0.08, 0.42, heat));
      fire = mix(fire, float3(1.0, 0.82, 0.28), smoothstep(0.4, 0.72, heat));
      fire = mix(fire, float3(1.0, 0.97, 0.78), 0.8 * smoothstep(0.76, 1.0, heat));
      color = mix(color, color * float3(1.0, 0.72, 0.5) + float3(0.2, 0.05, 0.0), 0.7 * min(glow, 1.0) * uIntensity);
      color = 1.0 - (1.0 - clamp(color, 0.0, 1.0) * (1.0 - 0.55 * cover)) * (1.0 - fire * cover);
      target.write(float4(clamp(color, 0.0, 1.0), 1.0), gid);
    }
    """
}
