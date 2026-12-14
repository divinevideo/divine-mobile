import Foundation
import divine_video_player
import pro_video_editor

/// Black light: the picture as under a UV lamp at a party. It darkens to a
/// deep violet, while whites and light, vivid colours fluoresce, with a soft
/// glow around the brightest parts.
///
/// What fluoresces is what is bright, or light and vivid. Whites glow a cool
/// violet; colours glow violet and blue, turning neon green or pink where the
/// colour leans towards green or yellow, or towards red or magenta. The rest
/// of the picture keeps only its brightness, in deep violet, lifted above
/// black so dark parts stay visible.
///
/// The glow is what fluoresces around each pixel, read at 32 points spread
/// evenly over a disc, what fluoresces most strongly and what lies nearest
/// counting most, and laid over the picture with a screen blend. The points
/// lie on a golden-angle spiral that interleaved gradient noise turns from
/// pixel to pixel, so they leave a fine grain rather than ghost copies of hard
/// edges. It holds still: nothing depends on time, so it cannot flash.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// far the picture turns into the black light) and `glow` (0–2: how strongly
/// and how far the glow spreads, as a share of the default; 0 leaves none).
/// Mirrors the Kotlin `BlackLightSettings`. `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade its strength in and out.
final class BlackLightVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.blackLight"

  private let intensity: Double
  private let fade: EffectFade
  private let glow: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    glow = Self.readNumber(params, "glow", fallback: 1, in: 0...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in BlackLightVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in BlackLightVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, glow] : nil
  }

  static let function = "divineBlackLight"

  /// `p` is in pixels with y up, from the bottom left; `s` is the shorter
  /// side and `reach` the glow's radius, a share of it. `hue` is the colour
  /// stretched to span 0 to 1, so how far it leans towards pink, green or
  /// blue does not depend on how bright it is; where there is little
  /// colour, as in a grey, the colour its hue picks fades back to violet.
  static let source = """
    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    // How `c` fluoresces: the colour it glows in, and in `a` how strongly, 0 to 1.
    static float4 fluoresce(float3 c) {
      float hi = max(max(c.r, c.g), c.b);
      float lo = min(min(c.r, c.g), c.b);
      float chroma = hi - lo;
      float white = smoothstep(0.55, 0.95, luma(c));
      float vivid = smoothstep(0.4, 0.9, hi) * smoothstep(0.25, 0.65, chroma);
      float3 hue = (c - lo) / max(chroma, 0.001);
      float lean = smoothstep(0.1, 0.4, chroma);
      float pink = hue.r * (1.0 - hue.g);
      float green = hue.g * hue.g * (1.0 - hue.b);
      float blue = hue.b * (1.0 - hue.r);
      float3 violet = float3(0.55, 0.3, 1.0);
      float3 neon = (0.15 * violet + pink * float3(1.0, 0.2, 0.7) +
        green * float3(0.3, 1.0, 0.25) + blue * float3(0.25, 0.45, 1.0)) /
        (0.15 + pink + green + blue);
      neon = mix(violet, neon, lean);
      neon = mix(neon, float3(0.75, 0.75, 1.0), 0.5 * white * (1.0 - lean));
      return float4(neon, max(white, vivid));
    }

    kernel void divineBlackLight(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uGlow = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float3 color = tap(frame, f, p);
      float l = luma(color);
      float4 glow = fluoresce(color);
      float3 dark = float3(0.06, 0.02, 0.13) + l * (0.3 + 0.7 * l) * float3(0.22, 0.08, 0.4);
      float3 lit = 1.0 - (1.0 - dark) * (1.0 - glow.a * glow.rgb);
      float reach = s * (0.035 + 0.025 * uGlow);
      float spin = 6.2832 * fract(52.9829189 * fract(dot(p, float2(0.06711056, 0.00583715))));
      float3 halo = glow.a * glow.a * glow.rgb;
      float total = 1.0;
      for (int i = 0; i < 32; i++) {
        float n = float(i);
        float r = sqrt((n + 0.5) / 32.0);
        float angle = n * 2.399963 + spin;
        float4 g = fluoresce(tap(frame, f, p + reach * r * float2(cos(angle), sin(angle))));
        float w = exp(-3.0 * r * r);
        halo += w * g.a * g.a * g.rgb;
        total += w;
      }
      float3 bloom = clamp(0.7 * uGlow * halo / total, 0.0, 1.0);
      float3 black = 1.0 - (1.0 - lit) * (1.0 - bloom);
      target.write(float4(mix(color, black, uIntensity), 1.0), gid);
    }
    """
}
