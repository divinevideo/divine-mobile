import Foundation
import divine_video_player
import pro_video_editor

/// Mirror lake: the lower part of the picture is a lake that mirrors the rest
/// of it.
///
/// Below the shore the picture is shown upside down, stretched if there is more
/// water than picture above it. Two layers of noise, which look larger the
/// nearer the water is, move the reflection and glint on the waves. The water
/// is a little darker and bluer than what it mirrors, darkest along the shore.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// rough the water is), `position` (0.15–0.8: how high the water stands, as a
/// share of the height) and `speed` (0–3: how fast the waves move, as a share
/// of the default; 0 holds them still). `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade its strength in and out.
final class MirrorLakeVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.mirrorLake"

  private let intensity: Double
  private let fade: EffectFade
  private let level: Double
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    level = Self.readNumber(params, "position", fallback: 0.42, in: 0.15...0.8)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in MirrorLakeVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in MirrorLakeVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000 * speed, level]
  }

  static let function = "divineMirrorLake"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `MirrorLakeVideoEffect`'s shader line for line.
  static let source = """
    static float hash1(float2 p) {
      float3 q = fract(float3(p.xyx) * 0.1031);
      q += dot(q, q.yzx + 3.33);
      return fract((q.x + q.y) * q.z);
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

    kernel void divineMirrorLake(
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
      float uLevel = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float t = uTime;
      float shore = uLevel * uSize.y;
      float under = shore - p.y;
      float3 base = tap(frame, f0, p);
      // How near the water lies, 0 at the far shore, and its waves, which look
      // larger and further apart the nearer they are.
      float near = clamp(under / max(shore, 1.0), 0.0, 1.0);
      float far = 1.0 / (0.12 + near);
      float2 w = float2(p.x / s * (0.6 + 0.5 * far), 3.2 * far);
      float wave = noise(float2(3.0 * w.x + 0.3 * t, 4.0 * w.y + 1.3 * t)) + 0.5 * noise(float2(7.0 * w.x - 0.4 * t, 9.0 * w.y + 1.9 * t)) - 0.75;
      float swell = (0.012 + 0.075 * near) * s * k;
      float2 q = float2(p.x + 0.55 * swell * wave, shore + under * min((uSize.y - shore - 0.065 * s * k) / max(shore, 1.0), 1.0) + swell * wave);
      q.y = max(q.y, shore);
      float3 water = tap(frame, f0, q) * float3(0.66, 0.8, 0.86) + float3(0.0, 0.02, 0.035);
      water += 0.2 * smoothstep(0.32, 0.62, wave) * (0.35 + 0.65 * near) * (0.3 + water);
      water *= 1.0 - 0.35 * exp(-max(under, 0.0) / (0.012 * s));
      float wet = clamp(under + 0.5, 0.0, 1.0) * min(3.0 * k, 1.0);
      float3 color = mix(base, min(water, float3(1.0)), wet);
      target.write(float4(color, 1.0), gid);
    }
    """
}
