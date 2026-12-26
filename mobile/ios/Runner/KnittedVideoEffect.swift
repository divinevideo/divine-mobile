import Foundation
import divine_video_player
import pro_video_editor

/// Knitted: the picture as a knitted jumper, a stitch of one colour each.
///
/// The stitches stand in columns 3.6% of the shorter side wide. Each is a V:
/// its rows rise towards both sides of the column, so a pixel's row depends on
/// how far it is from the column's middle. A stitch takes the mean colour of
/// its place, and its two legs are lit as rounded strands with the twist of the
/// yarn across them.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the wool shows) and `size` (0.5–2: how large the stitches are, as a
/// share of the default). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out.
final class KnittedVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.knitted"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in KnittedVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in KnittedVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, scale]
  }

  static let function = "divineKnitted"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `KnittedVideoEffect`'s shader line for line.
  static let source = """
    kernel void divineKnitted(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uScale = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 cell = max(float2(0.036, 0.031) * s * uScale, float2(5.0));
      float col = floor(p.x / cell.x);
      // How far from the middle of the stitch, whose two legs rise outwards.
      float side = abs(2.0 * (p.x / cell.x - col) - 1.0);
      float y = p.y / cell.y - 0.85 * side;
      float row = floor(y);
      float v = 2.0 * (y - row) - 1.0;
      float2 o = float2(col + 0.5, row + 0.95) * cell;
      float2 e = 0.25 * cell;
      float3 yarn = 0.25 * (tap(frame, f0, o + e) + tap(frame, f0, o - e) + tap(frame, f0, o + float2(e.x, -e.y)) + tap(frame, f0, o + float2(-e.x, e.y)));
      float across = 1.0 - (2.0 * side - 1.0) * (2.0 * side - 1.0);
      float round0 = sqrt(max(1.0 - v * v, 0.0)) * sqrt(sqrt(max(across, 0.0)));
      float fiber = 0.5 + 0.5 * sin(6.2831853 * (1.6 * v + 2.2 * side));
      float light = (0.3 + 0.82 * round0) * (0.86 + 0.14 * fiber) + 0.08 * v * round0;
      float3 color = mix(tap(frame, f0, p), min(yarn * light + 0.03 * round0, float3(1.0)), uIntensity);
      target.write(float4(color, 1.0), gid);
    }
    """
}
