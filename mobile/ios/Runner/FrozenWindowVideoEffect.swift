import Foundation
import divine_video_player
import pro_video_editor

/// Frozen window: the picture in the window of an old computer that has hung:
/// the window drifts about a teal desktop and leaves frozen copies of itself
/// behind.
///
/// The window shrinks from the whole frame, so the picture in it is never
/// stretched, only cropped to fit under the title bar. It follows two slow
/// sines, one across and one up, that keep it within the frame. The copies
/// stand where it was a ninth of a second apart, so each stays put until it is
/// the oldest and vanishes. They show the current picture, dimmed title bars
/// apart, since a frozen one would need an earlier frame for each.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// small the window gets), `length` (0.3–2: how many copies it leaves, as a
/// share of the default eight) and `speed` (0–3: how fast it drifts, as a share
/// of the default; 0 holds it still). `fadeInUs`, `fadeOutUs` and `durationUs`
/// fade its strength in and out.
final class FrozenWindowVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.frozenWindow"

  private let intensity: Double
  private let fade: EffectFade
  private let trail: Double
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    trail = Self.readNumber(params, "length", fallback: 1, in: 0.3...2)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in FrozenWindowVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in FrozenWindowVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000 * speed, trail]
  }

  static let function = "divineFrozenWindow"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `FrozenWindowVideoEffect`'s shader line for line.
  static let source = """
    kernel void divineFrozenWindow(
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
      float uTrail = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float2 c = 0.5 * uSize;
      float2 b = c * (1.0 - 0.4 * k);
      float shown = min(4.0 * k, 1.0);
      float rim = 0.007 * s * shown;
      float bar = 0.06 * s * shown;
      float2 inner = float2(b.x - rim, b.y - rim - 0.5 * bar);
      float zoom = min(c.x / inner.x, c.y / inner.y);
      float count = floor(8.0 * uTrail + 0.5);
      float beat = floor(uTime * 9.0);
      float3 color = float3(0.0, 0.42, 0.44);
      // From the oldest copy to the window itself, which alone moves smoothly.
      for (int i = 0; i <= 16; i++) {
        float age = 16.0 - float(i);
        if (age > count) continue;
        float t = age < 0.5 ? uTime : (beat + 1.0 - age) / 9.0;
        float2 d = p - c - (c - b) * float2(sin(1.1 * t), sin(1.63 * t + 0.7));
        float cover = clamp(0.5 - max(abs(d.x) - b.x, abs(d.y) - b.y), 0.0, 1.0);
        if (cover <= 0.0) continue;
        float3 face = tap(frame, f0, c + (d + float2(0.0, 0.5 * bar)) * zoom);
        float top = b.y - rim - d.y;
        if (top < bar) {
          face = mix(float3(0.0, 0.0, 0.5), float3(0.06, 0.52, 0.82), clamp(0.5 + 0.5 * d.x / b.x, 0.0, 1.0));
          if (age > 0.5) face = float3(0.5) * (0.75 + 0.5 * face.g);
          float2 e = float2(b.x - rim - 0.5 * bar - d.x, top - 0.5 * bar);
          float key = max(abs(e.x), abs(e.y)) - 0.36 * bar;
          float cross = max(abs(abs(e.x) - abs(e.y)) - 0.07 * bar, max(abs(e.x), abs(e.y)) - 0.2 * bar);
          face = mix(face, float3(0.76), clamp(0.5 - key, 0.0, 1.0));
          face = mix(face, float3(0.05), clamp(0.5 - cross, 0.0, 1.0));
        }
        float out0 = max(abs(d.x) - b.x, abs(d.y) - b.y) + rim;
        float lit = step(d.x + b.x, rim) + step(b.y - d.y, rim);
        face = mix(face, lit > 0.5 ? float3(0.9) : float3(0.38), clamp(out0 + 0.5, 0.0, 1.0) * shown);
        color = mix(color, face, cover);
      }
      target.write(float4(color, 1.0), gid);
    }
    """
}
