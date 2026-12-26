import Foundation
import divine_video_player
import pro_video_editor

/// Photo rain: small instant photos of the picture itself flutter down over it,
/// and the video goes on playing in every one of them.
///
/// The photos fall in lanes, in three layers that get larger and faster from
/// far to near, each at a height and an angle of its own. They sway from side
/// to side and rock as they fall; about one in five turns over and shows its
/// white back. A photo shows the middle of the picture as wide as its shorter
/// side, and lays a soft shadow on what is under it.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// many photos fall), `size` (0.5–2: how large they are, as a share of the
/// default) and `speed` (0–3: how fast they fall, as a share of the default; 0
/// holds them still). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out.
final class PhotoRainVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.photoRain"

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
    CustomVideoEffects.register(id) { params in PhotoRainVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in PhotoRainVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000 * speed, scale]
  }

  static let function = "divinePhotoRain"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `PhotoRainVideoEffect`'s shader line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    // Signed distance to a box of half-size b around the origin.
    static float box(float2 p, float2 b) {
      float2 q = abs(p) - b;
      return length(max(q, float2(0.0))) + min(max(q.x, q.y), 0.0);
    }

    kernel void divinePhotoRain(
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
      float2 c = 0.5 * uSize;
      float k = uIntensity;
      float3 color = tap(frame, f0, p);
      // Three layers from far to near, each drawn from the photo in the pixel's
      // lane and the one in the lane beside it.
      for (int n = 0; n < 6; n++) {
        float layer = floor(0.5 * float(n));
        float w = s * uScale * (0.2 + 0.08 * layer);
        float wide = 1.5 * w;
        float tall = 2.9 * w;
        float lane = floor((p.x - c.x) / wide + 0.37 * layer - 0.5) + float(n) - 2.0 * layer;
        float3 a = hash3(float2(lane + 17.0, 31.0 * layer + 3.0));
        float fallen = 7.0 * a.y + uTime * s * (0.17 + 0.07 * layer) * (0.85 + 0.3 * a.x) / tall;
        float row = floor(p.y / tall + fallen);
        float3 h = hash3(float2(lane + 40.0 * layer + 5.0, row + 9.0));
        float3 g = hash3(float2(row + 71.0, lane + 13.0 * layer));
        float size = clamp(5.0 * (1.2 * k - h.x), 0.0, 1.0);
        if (size <= 0.0) continue;
        float sway = 1.6 * uTime + 6.2831853 * h.y;
        float2 at = float2(c.x + (lane + 0.5 - 0.37 * layer) * wide + 0.3 * w * sin(sway), (row + 0.5 - fallen + 0.24 * (h.z - 0.5)) * tall + 0.1 * w * cos(2.0 * sway));
        // Most rock to and fro as they fall; some turn over and show their back.
        float turn = 0.9 * (g.z - 0.5) + 0.32 * cos(sway);
        float roll = g.x > 0.82 ? 0.9 * sway : 0.95 * sin(0.8 * sway + 20.0 * g.y);
        float fold = cos(roll);
        float thin = max(abs(fold), 0.06);
        float2 d = p - at;
        float cs = cos(turn);
        float sn = sin(turn);
        float2 q = float2(cs * d.x + sn * d.y, (cs * d.y - sn * d.x) / thin) / (w * size);
        float2 below = float2(cs * -0.05 + sn * 0.08, (cs * 0.08 + sn * 0.05) / thin);
        float shade = box(q + below, float2(0.46, 0.55));
        color *= 1.0 - 0.42 * size * exp(-14.0 * max(shade, 0.0));
        float pixel = w * size * thin;
        float edge = box(q, float2(0.5, 0.6)) * pixel;
        if (edge > 0.5) continue;
        float3 paper = float3(0.965, 0.955, 0.93);
        float3 face = 0.86 * paper;
        if (fold > 0.0) {
          // The whole shorter side of the picture, above a wider white margin.
          float2 e = (q - float2(0.0, 0.07)) / 0.43;
          float2 from = c + 0.5 * s * e;
          float step0 = 0.29 * s / (w * size);
          float3 seen = tap(frame, f0, from + float2(step0, step0)) + tap(frame, f0, from + float2(-step0, step0)) + tap(frame, f0, from + float2(step0, -step0)) + tap(frame, f0, from - float2(step0, step0));
          float inner = (max(abs(e.x), abs(e.y)) - 1.0) * 0.43 * pixel;
          face = mix(paper, 0.25 * seen, clamp(0.5 - inner, 0.0, 1.0));
          float gloss = q.x + 0.6 * q.y - 1.7 * sin(roll);
          face += 0.2 * (1.0 - face) * exp(-22.0 * gloss * gloss);
        }
        face *= 0.8 + 0.2 * abs(fold);
        color = mix(color, face, clamp(0.5 - edge, 0.0, 1.0));
      }
      target.write(float4(color, 1.0), gid);
    }
    """
}
