import Foundation
import divine_video_player
import pro_video_editor

/// Pixel dust: the picture crumbles into square grains from the right, and the
/// wind blows them away.
///
/// A ragged front runs down the frame, which noise lets wander. Left of it the
/// picture is whole; right of it each cell of a grid falls out once a hash says
/// so, all of them within 45% of the shorter side. Four layers of grains fly
/// over the gap, each at a pace of its own, in the colours the picture has near
/// the front.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// into the picture the front reaches), `size` (0.5–2: how large the grains
/// are, as a share of the default) and `speed` (0–3: how fast they fly, as a
/// share of the default; 0 holds them still). `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade its strength in and out.
final class PixelDustVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.pixelDust"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in PixelDustVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in PixelDustVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000 * speed, scale]
  }

  static let function = "divinePixelDust"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `PixelDustVideoEffect`'s shader line for line.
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

    kernel void divinePixelDust(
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
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float t = uTime;
      float grain = max(0.011 * s * uScale, 2.0);
      float2 id = floor(p / grain);
      float2 at = (id + 0.5) * grain;
      float reach = 0.45 * s;
      // Where the picture ends: it is whole left of the front and gone reach later.
      float front = uSize.x + 0.05 * s - k * (0.62 * uSize.x + 0.05 * s);
      float ragged = 0.3 * s * k * (noise(float2(3.0 * at.y / s, 0.35 * t)) - 0.5);
      float gone = (at.x - front - ragged) / reach + 0.35 * (noise(5.0 * at / s + float2(-0.5 * t, 0.0)) - 0.5) * min(4.0 * k, 1.0);
      float left = step(gone, 0.6 * hash1(id + 7.0));
      float3 color = mix(tap(frame, f0, p) * 0.06, mix(tap(frame, f0, p), tap(frame, f0, at), clamp(6.0 * gone + 1.0, 0.0, 1.0) * min(4.0 * k, 1.0)), left);
      // The grains blown off it, in four layers, the faster ones the denser.
      for (int j = 0; j < 4; j++) {
        float n = float(j);
        float cell = grain * (2.4 - 0.3 * n);
        float2 q = p - float2((0.16 + 0.07 * n) * s * t, 0.035 * s * sin(0.9 * t + 1.7 * n + 4.0 * p.x / s) + 0.02 * n * s * t);
        float2 cid = floor(q / cell);
        float3 h = hash3(cid + 53.0 * n);
        float2 d = abs(q - (cid + 0.25 + 0.5 * h.xy) * cell);
        float beyond = (p.x - front - ragged) / reach;
        float dense = smoothstep(-0.05, 0.25, beyond) * (0.7 - 0.45 * clamp(beyond - 0.3, 0.0, 1.0)) * min(4.0 * k, 1.0);
        float size = 0.5 * grain * (0.95 - 0.35 * clamp(beyond, 0.0, 1.2));
        float dust = (1.0 - step(dense, h.z)) * clamp(size + 0.5 - max(d.x, d.y), 0.0, 1.0);
        color = mix(color, tap(frame, f0, float2(p.x - (0.55 + 0.45 * h.x) * reach * max(beyond, 0.0), p.y - 0.06 * s * beyond)), dust);
      }
      target.write(float4(color, 1.0), gid);
    }
    """
}
