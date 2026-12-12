import Foundation
import divine_video_player
import pro_video_editor

/// Frosted glass: the picture is seen through a pane of sandblasted glass,
/// its detail scattered into a soft, grainy, milky haze.
///
/// Each pixel averages eight reads of the picture, each scattered up to 3% of
/// the frame's shorter side away, unless the user frosts it more or less, in
/// a direction and by a distance a hash picks. Unlike a blur, which smooths,
/// this keeps a fine grain wherever the picture has detail, and a point of
/// light turns into a cloud of sparks. The haze is lifted towards white by up
/// to 14%, loses up to 30% of its colour and gets a faint sparkle of its own,
/// so a plain wall behind the glass still shows its texture. A read reaching
/// past an edge of the frame is mirrored back, rather than smearing the edge
/// pixels.
///
/// The hash reads nothing but the pixel's place on a grid 540 cells across
/// the frame's shorter side, so the pane holds still while the picture moves
/// behind it, and it looks the same in the preview and the export at any
/// size. Each read shifts the grid by a different fraction of a cell, so its
/// cells never show as blocks. Nothing in it changes over time, so it cannot
/// flash.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strongly the picture is frosted) and `frost` (0.3–3: how far the glass
/// scatters it, as a share of the default). `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade its strength in and out.
final class FrostedGlassVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.frostedGlass"

  private let intensity: Double
  private let fade: EffectFade
  private let frost: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    frost = Self.readNumber(params, "frost", fallback: 1, in: 0.3...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in FrostedGlassVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in FrostedGlassVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, frost] : nil
  }

  static let function = "divineFrostedGlass"

  /// `g` is the pixel's place on the hash's grid, 540 cells across the
  /// shorter side. Read `k` shifts the grid by the steps of the R2 sequence,
  /// which move independently on each axis so the shifts never line up on one
  /// diagonal, and salts the hash by a fraction of a cell, so no two reads
  /// hash the same cell, here or anywhere else in the frame. Of each hash, `x`
  /// turns the read, `y` picks how far it goes, evenly up to `reach`, so the
  /// reads crowd around the pixel and thin out further off, and `z` is the
  /// glass's sparkle.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    kernel void divineFrostedGlass(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uFrost = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 g = p * (540.0 / s);
      float reach = 0.03 * uFrost * uIntensity * s;
      float3 sum = float3(0.0);
      float sparkle = 0.0;
      for (int i = 0; i < 8; i++) {
        float k = float(i);
        float2 cell = floor(g + fract(k * float2(0.7548777, 0.5698403)));
        float3 h = hash3(cell + k * float2(61.37, 37.61));
        float a = 6.2831853 * h.x;
        float2 q = abs(p + reach * h.y * float2(cos(a), sin(a)));
        sum += tap(frame, f, uSize - abs(uSize - q));
        sparkle += h.z;
      }
      float3 color = sum / 8.0;
      float luma = dot(color, float3(0.299, 0.587, 0.114));
      color = mix(color, float3(luma), 0.3 * uIntensity);
      color += (1.0 - color) * 0.14 * uIntensity;
      color += 0.1 * uIntensity * (sparkle / 8.0 - 0.5);
      target.write(float4(clamp(color, 0.0, 1.0), 1.0), gid);
    }
    """
}
