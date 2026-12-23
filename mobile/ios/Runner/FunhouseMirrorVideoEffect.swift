import Foundation
import divine_video_player
import pro_video_editor

/// Funhouse mirror: the picture in a wavy mirror that makes it thick in one
/// place and thin in another.
///
/// Two sines down the frame bend the glass. Where it bulges the picture is
/// drawn wider about the middle, where it is hollow narrower, and what is
/// missing at the sides there is the picture mirrored. A third sine pulls it up
/// and down, and a soft sheen follows the bends.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// bent the mirror is), `size` (0.5–2: how long its waves are, as a share of
/// the default) and `speed` (0–3: how fast they move, as a share of the
/// default; 0 holds them still). `fadeInUs`, `fadeOutUs` and `durationUs` fade
/// its strength in and out.
final class FunhouseMirrorVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.funhouseMirror"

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
    CustomVideoEffects.register(id) { params in FunhouseMirrorVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in FunhouseMirrorVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000 * speed, scale]
  }

  static let function = "divineFunhouseMirror"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `FunhouseMirrorVideoEffect`'s shader line for line.
  static let source = """
    kernel void divineFunhouseMirror(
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
      float2 c = 0.5 * uSize;
      float k = uIntensity;
      float t = uTime;
      float y = p.y / uSize.y / uScale;
      // How bent the glass is here: bulging at 1, hollow at -1.
      float bend = 0.65 * sin(7.5 * y + 0.7 * t) + 0.35 * sin(12.5 * y - 0.45 * t + 1.3);
      float tall = sin(6.2831853 * y - 0.5 * t);
      float2 q = float2(c.x + (p.x - c.x) * (1.0 - 0.62 * k * bend), p.y);
      // Where the glass squeezes the picture, it repeats mirrored beside itself.
      q.x = uSize.x - abs(uSize.x - abs(q.x));
      q.y = c.y + (p.y - c.y) * (1.0 - 0.1 * k) + 0.045 * k * uSize.y * uScale * tall;
      float x = (p.x - c.x) / c.x;
      float sheen = exp(-(x - 0.55 * bend) * (x - 0.55 * bend) / 0.05) * (0.5 + 0.5 * bend);
      float3 color = tap(frame, f0, q) * (1.0 - 0.18 * k * x * x * (1.0 - bend)) + 0.09 * k * sheen;
      color = min(color, float3(1.0));
      target.write(float4(color, 1.0), gid);
    }
    """
}
