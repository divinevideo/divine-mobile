import Foundation
import divine_video_player
import pro_video_editor

/// Deep fried: the picture as a meme saved as a low-quality JPEG over and
/// over, with blown-out colours, a warm red-orange cast, bright halos on its
/// edges, posterized tones, blocky compression and grain. Mirrors the Android
/// `DeepFriedVideoEffect`.
///
/// The picture is read as one about 360 pixels on its shorter side, each of
/// its pixels `size` times 1/360 of the frame's shorter side, and cut into
/// blocks of 8 × 8 of them, as a JPEG is. Each block keeps the 16 coarsest
/// frequencies of its brightness, from a cosine transform of its 64 pixels,
/// each quantized by the JPEG luminance table at a quality of about 8 and
/// boosted the more the finer it is: dropping the finer ones makes edges
/// ring, and the boost oversharpens them into bright halos. Of its colour each
/// block keeps only the mean, quantized by the JPEG chrominance table, so the
/// colour turns blocky. The block's brightness and colour means are quantized
/// with a fixed dither of their own, so a flat area breaks into a patchwork of
/// blocks one step apart instead of all of it crossing a step at once as the
/// picture slowly changes.
///
/// The block is drawn back from those coefficients at each point inside it,
/// smoothly within the block and with a jump at its edges. Then the picture is
/// fried: pushed towards the cast colour, its contrast and saturation cranked
/// up, given grain on its 360-pixel grid and posterized into seven levels a
/// channel. Nothing in it moves, so it does not flash; the grain stays put.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the picture turns into the deep fried one), `color` (the colour it is pushed
/// towards, as an ARGB integer: red-orange by default), `size` (0.5–3: how
/// large the blocks are, as a share of the default 45 across the shorter side)
/// and `grain` (0–3: how much grain it adds, as a share of the default).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
final class DeepFriedVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.deepFried"

  /// The colour the picture is pushed towards unless the user picks another.
  static let defaultColor: Int64 = 0xFFFF_5914

  private let intensity: Double
  private let fade: EffectFade
  private let color: [Double]
  private let size: Double
  private let grain: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    color = Self.readColor(params, "color", fallback: Self.defaultColor)
    size = Self.readNumber(params, "size", fallback: 1, in: 0.5...3)
    grain = Self.readNumber(params, "grain", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in DeepFriedVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in DeepFriedVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, size, grain, 0] + color : nil
  }

  static let function = "divineDeepFried"

  /// `j` is one pixel of the 360-pixel picture and `cell` the block a point
  /// lies in, 8 `j` wide, counted from the bottom left. `k[i]` holds 1, cos a,
  /// cos 2a and cos 3a for the block's pixel `i` at a = (2i + 1)π/16, the
  /// cosine transform's terms; `m0`–`m3` sum each row's brightness times them,
  /// so `mv[u]` is the block's coefficient at u across and v up, before its
  /// scale. `deepFriedBand` quantizes one v of them by a row of the JPEG
  /// luminance table, at 6 times its steps (a quality of about 8), boosts each
  /// by 0.8 per step up in u + v, and sums them back at the point. The
  /// brightness's mean (u = v = 0) and the colour's means round with the
  /// block's own dither rather than at 0.5. The colour is in JPEG's YCbCr. The
  /// picture is pushed towards the cast colour by multiplying it by 0.7–1.3,
  /// its contrast and saturation raised by 1.55 and 2, and posterized into
  /// seven levels. `j` never drops below one of the frame's pixels, as no
  /// re-save of the video could have finer blocks.
  static let source = """
    static float deepFriedHash(float2 q) {
      float3 p = fract(q.xyx * 0.1031);
      p += dot(p, p.yzx + 3.33);
      return fract((p.x + p.y) * p.z);
    }

    static float4 deepFriedWaves(float c) {
      return float4(1.0, c, 2.0 * c * c - 1.0, c * (4.0 * c * c - 3.0));
    }

    static float deepFriedBand(float4 sums, float v, float4 table, float4 across, float dither) {
      float4 scale = float4(0.70710678, 1.0, 1.0, 1.0) * (v == 0.0 ? 0.70710678 : 1.0) * 0.25;
      float4 boost = 1.0 + 0.8 * (float4(0.0, 1.0, 2.0, 3.0) + v);
      float4 quant = table * (6.0 / 255.0);
      float4 n = floor(sums * scale * boost / quant + float4(dither, 0.5, 0.5, 0.5));
      return dot(n * quant * scale, across);
    }

    kernel void divineDeepFried(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uBlock = u[3].y;
      float uGrain = u[3].z;
      float3 uColor = u[4].xyz;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float j = max(1.0, s / 360.0 * uBlock);
      float2 cell = floor(p / (8.0 * j));
      float2 origin = cell * 8.0 * j;
      float4 k[8];
      for (int i = 0; i < 8; i++) {
        k[i] = deepFriedWaves(cos((float(i) + 0.5) * 0.39269908));
      }
      float4 m0 = float4(0.0);
      float4 m1 = float4(0.0);
      float4 m2 = float4(0.0);
      float4 m3 = float4(0.0);
      float2 chroma = float2(0.0);
      for (int y = 0; y < 8; y++) {
        float4 row = float4(0.0);
        for (int x = 0; x < 8; x++) {
          float3 c = tap(frame, f, origin + (float2(float(x), float(y)) + 0.5) * j);
          row += dot(c, float3(0.299, 0.587, 0.114)) * k[x];
          chroma += float2(
            dot(c, float3(-0.168736, -0.331264, 0.5)),
            dot(c, float3(0.5, -0.418688, -0.081312)));
        }
        m0 += row * k[y].x;
        m1 += row * k[y].y;
        m2 += row * k[y].z;
        m3 += row * k[y].w;
      }
      float2 at = (p - origin) / j * 0.39269908;
      float4 across = deepFriedWaves(cos(at.x));
      float4 up = deepFriedWaves(cos(at.y));
      float luma = up.x * deepFriedBand(m0, 0.0, float4(16.0, 11.0, 10.0, 16.0), across, deepFriedHash(cell))
        + up.y * deepFriedBand(m1, 1.0, float4(12.0, 12.0, 14.0, 19.0), across, 0.5)
        + up.z * deepFriedBand(m2, 2.0, float4(14.0, 13.0, 16.0, 24.0), across, 0.5)
        + up.w * deepFriedBand(m3, 3.0, float4(14.0, 17.0, 22.0, 29.0), across, 0.5);
      float quant = 17.0 * 6.0 / 255.0 / 8.0;
      float2 dither = float2(
        deepFriedHash(cell + float2(37.0, 11.0)), deepFriedHash(cell + float2(71.0, 53.0)));
      float2 cbcr = floor(chroma / 64.0 / quant + dither) * quant;
      float3 c = luma + float3(1.402 * cbcr.y, -0.344136 * cbcr.x - 0.714136 * cbcr.y, 1.772 * cbcr.x);
      c *= 0.7 + 0.6 * uColor;
      c = (c - 0.5) * 1.55 + 0.56;
      float l = dot(c, float3(0.299, 0.587, 0.114));
      c = l + (c - l) * 2.0;
      c += (deepFriedHash(floor(p / j) + 0.5) - 0.5) * 0.2 * uGrain;
      c = clamp(floor(c * 6.0 + 0.5) / 6.0, 0.0, 1.0);
      target.write(float4(mix(tap(frame, f, p), c, uIntensity), 1.0), gid);
    }
    """
}
