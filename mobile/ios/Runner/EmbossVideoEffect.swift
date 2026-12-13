import Foundation
import divine_video_player
import pro_video_editor

/// Emboss: the picture pressed into a grey metal plate, raised where it is
/// bright and sunk where it is dark, lit from the top left.
///
/// The relief's slope is the brightness's gradient, found with a Sobel filter
/// whose taps stay about the same share of the frame at every resolution, so
/// the plate rises where the picture brightens. Light falling from the top
/// left catches the slopes that face it and leaves those turned away in
/// shadow, with a metallic glint where a slope tilts halfway towards it.
/// Sunken parts darken a little, as in a stamped plate, and the whole plate is
/// a shade lighter at the top left. It holds still.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the picture turns into the plate) and `depth` (0–2: how steep the relief
/// is, as a share of the default; 0 leaves the plate flat). Mirrors the Kotlin
/// `EmbossSettings`. `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength
/// in and out.
final class EmbossVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.emboss"

  private let intensity: Double
  private let fade: EffectFade
  private let depth: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    depth = Self.readNumber(params, "depth", fallback: 1, in: 0...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in EmbossVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in EmbossVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, depth] : nil
  }

  static let function = "divineEmboss"

  /// `s` is the frame's shorter side and `r` the Sobel filter's step, 2
  /// pixels of a 540p frame. `n` is the plate's normal, `l` the direction of
  /// the light, from the top left 35° above the plate, and `h` lies halfway
  /// between it and the viewer. A flat plate is lit to its own grey. The
  /// glint's base is kept at 0 or above before its power, which GLSL and Metal
  /// leave undefined for a negative base.
  static let source = """
    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    kernel void divineEmboss(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uDepth = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float r = 2.0 * max(1.0, s / 540.0);
      float3 color = tap(frame, f, p);
      float tl = luma(tap(frame, f, p + float2(-r, r)));
      float tc = luma(tap(frame, f, p + float2(0.0, r)));
      float tr = luma(tap(frame, f, p + float2(r, r)));
      float ml = luma(tap(frame, f, p + float2(-r, 0.0)));
      float mr = luma(tap(frame, f, p + float2(r, 0.0)));
      float bl = luma(tap(frame, f, p + float2(-r, -r)));
      float bc = luma(tap(frame, f, p + float2(0.0, -r)));
      float br = luma(tap(frame, f, p + float2(r, -r)));
      float gx = tr + 2.0 * mr + br - tl - 2.0 * ml - bl;
      float gy = tl + 2.0 * tc + tr - bl - 2.0 * bc - br;
      float height = (luma(color) + tl + tc + tr + ml + mr + bl + bc + br) / 9.0;
      float3 n = normalize(float3(-0.5 * uDepth * gx, -0.5 * uDepth * gy, 1.0));
      float3 l = float3(-0.57735027, 0.57735027, 0.57735027);
      float3 h = float3(-0.32505758, 0.32505758, 0.88807383);
      float lit = max(dot(n, l), 0.0) / l.z;
      float shine = pow(max(dot(n, h), 0.0), 16.0);
      float sheen = 1.0 + 0.14 * dot(p / uSize - 0.5, float2(-1.0, 1.0));
      float3 metal = float3(0.56, 0.58, 0.61) * (0.8 + 0.3 * height) * sheen;
      float3 plate = metal * (0.1 + 0.9 * lit) + 0.6 * shine;
      target.write(float4(mix(color, clamp(plate, 0.0, 1.0), uIntensity), 1.0), gid);
    }
    """
}
