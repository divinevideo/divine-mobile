import Foundation
import divine_video_player
import pro_video_editor

/// Robot vision: the picture as a machine sees it, in one colour, with a frame
/// on its target and readouts that run down the side.
///
/// The picture's brightness is drawn in the one colour with fine lines across
/// it. The target's frame has four corners, a broken ring that turns, a cross
/// and a mark that slides up and down beside it. The readouts are rows of
/// characters in seven strokes, which a hash picks; some change twice a second
/// as the rows scroll.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of it shows), `centerX` and `centerY` (where the target is, as shares
/// of the width from the left and of the height from the top; the middle by
/// default), `size` (0.5–2: how large its frame is, as a share of the default)
/// and `color` (the picture's one colour). `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade its strength in and out. `centerPath` moves the target
/// along a followed object; see ``EffectCenter``.
final class RobotVisionVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.robotVision"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double
  private let center: EffectCenter
  private let color: [Double]

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    center = EffectCenter.read(params)
    color = Self.readColor(params, "color", fallback: 0xFFFF_1F14)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in RobotVisionVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in RobotVisionVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000, scale] + center.at(effectTimeUs) + color
  }

  static let function = "divineRobotVision"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `RobotVisionVideoEffect`'s shader line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    // Distance to the segment from a to b.
    static float segment(float2 p, float2 a, float2 b) {
      float2 pa = p - a;
      float2 ba = b - a;
      float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
      return length(pa - ba * h);
    }

    // Whether a character whose strokes add up to `strokes` has the stroke `bit`.
    static bool has(float strokes, float bit) {
      return fract(0.5 * floor(strokes / bit)) > 0.25;
    }

    // Distance to character `n` of eighteen, the digits and some letters, in a unit
    // cell, drawn in seven strokes as on a calculator.
    static float character(float2 p, float n) {
      float k = 62.0;
      if (n < 17.0) k = 115.0;
      if (n < 16.0) k = 56.0;
      if (n < 15.0) k = 118.0;
      if (n < 14.0) k = 113.0;
      if (n < 13.0) k = 121.0;
      if (n < 12.0) k = 57.0;
      if (n < 11.0) k = 119.0;
      if (n < 10.0) k = 111.0;
      if (n < 9.0) k = 127.0;
      if (n < 8.0) k = 7.0;
      if (n < 7.0) k = 125.0;
      if (n < 6.0) k = 109.0;
      if (n < 5.0) k = 102.0;
      if (n < 4.0) k = 79.0;
      if (n < 3.0) k = 91.0;
      if (n < 2.0) k = 6.0;
      if (n < 1.0) k = 63.0;
      float d = 1.0;
      if (has(k, 1.0)) d = min(d, segment(p, float2(0.2, 0.86), float2(0.72, 0.86)));
      if (has(k, 2.0)) d = min(d, segment(p, float2(0.72, 0.86), float2(0.72, 0.5)));
      if (has(k, 4.0)) d = min(d, segment(p, float2(0.72, 0.5), float2(0.72, 0.14)));
      if (has(k, 8.0)) d = min(d, segment(p, float2(0.2, 0.14), float2(0.72, 0.14)));
      if (has(k, 16.0)) d = min(d, segment(p, float2(0.2, 0.5), float2(0.2, 0.14)));
      if (has(k, 32.0)) d = min(d, segment(p, float2(0.2, 0.86), float2(0.2, 0.5)));
      if (has(k, 64.0)) d = min(d, segment(p, float2(0.2, 0.5), float2(0.72, 0.5)));
      return d;
    }

    kernel void divineRobotVision(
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
      float2 uCenter = float2(u[3].w, u[4].x);
      float3 uColor = u[4].yzw;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float t = uTime;
      float3 base = tap(frame, f0, p);
      float level = dot(base, float3(0.299, 0.587, 0.114));
      float tone = smoothstep(0.02, 0.95, level);
      float line = 0.86 + 0.14 * cos(6.2831853 * p.y / max(0.011 * s, 3.0));
      float3 color = uColor * (0.1 + 0.95 * tone) * line + float3(0.35) * tone * tone * tone;
      float pen = max(0.0035 * s, 0.75);
      float2 d = p - float2(uCenter.x, 1.0 - uCenter.y) * uSize;
      float reach = 0.24 * s * uScale;
      float2 a = abs(d);
      // The frame's four corners, the ring that turns within it and the cross.
      float corner = max(abs(max(a.x, a.y) - reach), 0.62 * reach - min(a.x, a.y));
      float r = length(d);
      float turned = atan2(d.y, d.x + 0.0001) / 6.2831853;
      float ring = max(abs(r - 0.6 * reach), 0.6 * reach * (abs(fract(3.0 * turned + 0.12 * t) - 0.5) - 0.32));
      float cross = max(min(a.x, a.y), max(0.1 * reach - r, r - 0.32 * reach));
      float mark = min(min(corner, ring), cross);
      // The bar that slides up and down the frame's right side.
      float slide = reach * 0.8 * sin(0.8 * t);
      mark = min(mark, max(abs(d.x - 1.12 * reach) - 0.02 * reach, abs(d.y - slide) - 0.1 * reach));
      float ink = clamp(pen + 0.5 - mark, 0.0, 1.0);
      // The readouts: rows of characters down the left side that scroll upwards.
      float2 cell = float2(0.021, 0.034) * s;
      float2 q = float2(p.x - 0.05 * s, uSize.y - 0.07 * s - p.y) / cell;
      float col = floor(q.x);
      float row = floor(q.y);
      if (col >= 0.0 && row >= 0.0 && row < 9.0) {
        float n = row + floor(1.5 * t);
        float3 h = hash3(float2(n, 5.0));
        if (col < 4.0 + floor(8.0 * h.x) && hash3(float2(col, n)).x > 0.15) {
          float change = floor(t * 2.0 * step(0.7, hash3(float2(col, n + 9.0)).y));
          float glyph = character(float2(q.x - col, 1.0 - q.y + row), floor(18.0 * hash3(float2(col + 17.0 * change, n)).z));
          ink = max(ink, 0.9 * clamp((0.08 - glyph) * cell.x + 0.5, 0.0, 1.0));
        }
      }
      color = mix(color, mix(uColor, float3(1.0), 0.8), ink);
      color = mix(base, color, uIntensity);
      target.write(float4(color, 1.0), gid);
    }
    """
}
