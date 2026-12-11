import CoreImage
import Foundation
import divine_video_player
import pro_video_editor

/// LED wall: the picture as round glowing lights on a dark grid, as on a
/// stadium screen.
///
/// The frame is cut into square cells, each lit with the mean of four samples
/// around its centre, a little brighter and richer than the picture. A light
/// is hottest in its middle and glows faintly past its rim into the dark
/// between the cells; an unlit one still shows as a dim lens, so the grid
/// reads in black parts of the picture too.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// far the picture turns into the wall) and `size` (0.5–2.5: how large the
/// lights are, as a share of the default, a 64th of the frame's shorter side).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
final class LedWallVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.ledWall"

  private let intensity: Double
  private let fade: EffectFade
  private let size: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    size = Self.readNumber(params, "size", fallback: 1, in: 0.5...2.5)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in LedWallVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in LedWallVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, size] : nil
  }

  static let function = "divineLedWall"

  /// `s` is the frame's shorter side and `cell` one light's cell, in pixels;
  /// `d` is the distance from the cell's centre in cells, and a light's lens
  /// is 0.38 of a cell across from its centre.
  static let source = """
    kernel void divineLedWall(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uDot = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float cell = max(3.0, s / 64.0 * uDot);
      float2 index = floor(p / cell);
      float2 centre = (index + 0.5) * cell;
      float q = 0.25 * cell;
      float3 color = tap(frame, f, p);
      float3 block = 0.25 * (tap(frame, f, centre + float2(-q, -q)) + tap(frame, f, centre + float2(q, -q)) +
        tap(frame, f, centre + float2(-q, q)) + tap(frame, f, centre + float2(q, q)));
      float3 led = clamp(1.2 * block - 0.02, 0.0, 1.0);
      float d = length(p - centre) / cell;
      float lens = clamp((0.38 - d) * cell + 0.5, 0.0, 1.0);
      float hot = 1.0 + 0.3 * (1.0 - smoothstep(0.0, 0.38, d));
      float halo = 0.35 * (1.0 - smoothstep(0.3, 0.7, d));
      float3 wall = float3(0.012, 0.012, 0.016) + lens * (0.05 + led * hot) + (1.0 - lens) * halo * led;
      target.write(float4(mix(color, clamp(wall, 0.0, 1.0), uIntensity), 1.0), gid);
    }
    """
}
