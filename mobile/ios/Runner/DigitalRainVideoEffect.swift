import Foundation
import divine_video_player
import pro_video_editor

/// Digital rain: the picture made of green characters that rain down a black
/// screen. Bright parts of the picture glow through their characters, and drops
/// with a white head and a fading trail run down every column.
///
/// Each character is a few strokes picked by its cell, and changes to another
/// one now and then. The drops only ever light characters up, two per column at
/// their own speeds, so the picture stays readable and nothing flashes.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the rain shows over the picture), `size` (0.5–2.5: how large the
/// characters are, as a share of the default), `speed` (0–3: how fast the drops
/// fall, as a share of the default; 0 holds them still) and `color` (the
/// characters'). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in
/// and out.
final class DigitalRainVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.digitalRain"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double
  private let speed: Double
  private let color: [Double]

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2.5)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    color = Self.readColor(params, "color", fallback: 0xFF1A_FF59)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in DigitalRainVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in DigitalRainVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000, scale, speed] + color
  }

  static let function = "divineDigitalRain"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `DigitalRainVideoEffect`'s shader line for line.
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

    // Distance to a made-up character in a unit cell, a few strokes `seed` picks.
    static float character(float2 p, float2 seed) {
      float3 a = hash3(seed);
      float3 b = hash3(seed + 31.0);
      float3 c = hash3(seed + 67.0);
      float d = segment(p, float2(0.18 + 0.2 * a.x, 0.82), float2(0.82, 0.82));
      float x = 0.28 + 0.44 * a.z;
      d = min(d, segment(p, float2(x, 0.86), float2(x + 0.25 * (b.x - 0.5), 0.14)));
      if (a.y > 0.35) d = min(d, segment(p, float2(0.2, 0.52), float2(0.8 - 0.2 * b.y, 0.52)));
      if (b.z > 0.5) d = min(d, segment(p, float2(0.2, 0.16), float2(0.82, 0.16)));
      if (c.x > 0.5) d = min(d, segment(p, float2(0.8, 0.8), float2(0.8 - 0.3 * c.y, 0.3)));
      if (c.z > 0.55) d = min(d, segment(p, float2(0.18, 0.62), float2(0.36, 0.3)));
      return d;
    }

    // How brightly the drop in column `x` lights row `row` from the top, of
    // `rows`, at the moment `t`: 1 at its head, fading along its trail; `slot`
    // tells the column's drops apart.
    static float drop(float x, float row, float rows, float t, float slot) {
      float3 h = hash3(float2(x, 3.0 + 11.0 * slot));
      float trail = 9.0 + 16.0 * h.y;
      float way = rows + 2.0 * trail;
      float head = fract(t * (6.0 + 9.0 * h.x) / way + h.z) * way;
      float behind = head - row;
      return behind < 0.0 ? 0.0 : exp(-behind / (0.4 * trail)) * step(behind, 2.0 * trail);
    }

    kernel void divineDigitalRain(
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
      float uSpeed = u[3].w;
      float3 uColor = u[4].xyz;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 cell = max(float2(0.026, 0.032) * s * uScale, float2(4.0));
      float2 id = floor(p / cell);
      float2 q = p / cell - id;
      float2 o = (id + 0.5) * cell;
      float2 e = 0.25 * cell;
      float3 mean = 0.25 * (tap(frame, f0, o + e) + tap(frame, f0, o - e) + tap(frame, f0, o + float2(e.x, -e.y)) + tap(frame, f0, o + float2(-e.x, e.y)));
      float level = dot(mean, float3(0.299, 0.587, 0.114));
      float rows = ceil(uSize.y / cell.y);
      float row = rows - 1.0 - id.y;
      float t = uTime * uSpeed;
      float light = max(drop(id.x, row, rows, t, 0.0), drop(id.x, row, rows, t, 1.0));
      float3 h = hash3(id + 91.0);
      float change = floor(t * (0.8 + 2.2 * h.x) + 9.0 * h.y);
      float d = character(q, id + change * float2(13.0, 29.0));
      float blur = 1.0 / min(cell.x, cell.y);
      float ink = 1.0 - smoothstep(0.06 - 0.5 * blur, 0.06 + blur, d);
      float shown = smoothstep(0.04, 0.85, level);
      float bright = clamp(shown * (0.5 + 0.75 * light) + 0.35 * light, 0.0, 1.0);
      float head = smoothstep(0.82, 1.0, light);
      float3 tint = mix(uColor, float3(1.0), 0.75 * head + 0.35 * shown * shown);
      float3 rain = uColor * (0.2 * shown * shown + 0.05 * light) + tint * ink * bright;
      target.write(float4(mix(tap(frame, f0, p), clamp(rain, 0.0, 1.0), uIntensity), 1.0), gid);
    }
    """
}
