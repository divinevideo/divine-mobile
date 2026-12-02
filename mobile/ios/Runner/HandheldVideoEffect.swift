import Foundation
import divine_video_player
import pro_video_editor

/// Handheld screen: the picture on the screen of an early handheld console,
/// in chunky pixels and four shades between a dark and a light green.
///
/// The shorter side is cut into 144 pixels, as many as the console's screen
/// had, each the average of four taps inside it. Its brightness, its contrast
/// raised a little, picks one of four shades, a 4 × 4 ordered dither mixing
/// neighbouring ones. The shades lie at 0, 0.3, 0.85 and 1 of the way from the
/// dark colour to the light one, as on the console's screen, whose two light
/// shades are close and two dark ones far apart. Thin gaps along each pixel's
/// right and bottom edge let the light colour through, as between the pixels
/// of its LCD. Unlike the 8-bit effect, it keeps none of the picture's colour.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the picture turns into the handheld screen), `size` (0.5–3: how large the
/// pixels are, as a share of the default), `pixelGrid` (0–2: how strongly the
/// gaps between them show, as a share of the default), `color` (the lightest
/// shade) and `color2` (the darkest), as ARGB integers: pea green by default.
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
final class HandheldVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.handheld"

  private let intensity: Double
  private let fade: EffectFade
  private let pixel: Double
  private let grid: Double
  private let light: [Double]
  private let dark: [Double]

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    pixel = Self.readNumber(params, "size", fallback: 1, in: 0.5...3)
    grid = Self.readNumber(params, "pixelGrid", fallback: 1, in: 0...2)
    light = Self.readColor(params, "color", fallback: 0xFF9B_BC0F)
    dark = Self.readColor(params, "color2", fallback: 0xFF0F_380F)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in HandheldVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in HandheldVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, pixel, grid] + light + dark : nil
  }

  static let function = "divineHandheld"

  /// `s` is the frame's shorter side, `cell` one screen pixel's size and `w`
  /// a gap's width, in frame pixels. `bayer` is one step of the ordered
  /// dither, as the 8-bit effect's; two steps make the 4 × 4 threshold.
  static let source = """
    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    static float bayer(float2 a) {
      a = floor(a);
      return fract(a.x * 0.5 + a.y * a.y * 0.75);
    }

    kernel void divineHandheld(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uPixel = u[3].y;
      float uGrid = u[3].z;
      float3 uLight = float3(u[3].w, u[4].x, u[4].y);
      float3 uDark = float3(u[4].z, u[4].w, u[5].x);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float cell = max(2.0, s / 144.0 * uPixel);
      float2 index = floor(p / cell);
      float2 centre = (index + 0.5) * cell;
      float q = 0.25 * cell;
      float3 color = tap(frame, f, p);
      float3 block = 0.25 * (tap(frame, f, centre + float2(-q, -q)) + tap(frame, f, centre + float2(q, -q)) +
        tap(frame, f, centre + float2(-q, q)) + tap(frame, f, centre + float2(q, q)));
      float level = clamp(1.2 * (luma(block) - 0.5) + 0.5, 0.0, 1.0);
      float threshold = 0.25 * bayer(0.5 * index) + bayer(index);
      float shade = clamp(floor(3.0 * level + threshold), 0.0, 3.0);
      float t = shade < 0.5 ? 0.0 : (shade < 1.5 ? 0.3 : (shade < 2.5 ? 0.85 : 1.0));
      float3 lcd = mix(uDark, uLight, t);
      float2 inCell = p - index * cell;
      float w = max(1.0, 0.12 * cell);
      float gap = max(step(cell - w, inCell.x), step(inCell.y, w));
      lcd = mix(lcd, uLight, min(1.0, 0.35 * uGrid) * gap);
      target.write(float4(mix(color, lcd, uIntensity), 1.0), gid);
    }
    """
}
