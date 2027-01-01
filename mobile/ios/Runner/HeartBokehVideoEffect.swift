import Foundation
import divine_video_player
import pro_video_editor

/// Heart bokeh: lights in the picture open into soft hearts of their own colour, as
/// through a lens with a heart cut out in front of it.
///
/// The frame is divided into places, and each has one heart, which lies on the
/// light in it and shows as brightly as that stands out from what lies around it.
/// So a light that moves takes its heart along, and a bright sky gets none.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how bright
/// the hearts are), `size` (0.5–2: how large they are, as a share of the default),
/// `sensitivity` (0–1: how dim a light may be and still open into hearts) and
/// `speed` (0–3: how fast they sway, as a share of the default). `fadeInUs`,
/// `fadeOutUs` and `durationUs` fade its strength in and out.
final class HeartBokehVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.heartBokeh"

  private let intensity: Double
  private let fade: EffectFade
  private let speed: Double
  private let scale: Double
  private let threshold: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    threshold = 0.92 - 0.6 * Self.readNumber(params, "sensitivity", fallback: 0.5, in: 0...1)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in HeartBokehVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in HeartBokehVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [strength, Double(effectTimeUs) / 1_000_000 * speed, scale, threshold]
  }

  static let function = "divineHeartBokeh"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/heart_bokeh.frag` line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    // Signed distance to a heart around the origin, about two units tall.
    static float heart(float2 q) {
      q = float2(abs(q.x), 0.5 * q.y + 0.56) * float2(0.5, 1.0);
      if (q.x + q.y > 1.0) return 2.0 * (length(q - float2(0.25, 0.75)) - 0.35355339);
      float a = length(q - float2(0.0, 1.0));
      float2 b = q - 0.5 * max(q.x + q.y, 0.0);
      return 2.0 * min(a, length(b)) * sign(q.x - q.y);
    }

    kernel void divineHeartBokeh(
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
      float uThreshold = u[3].w;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float3 color = tap(frame, f0, p);
      float3 light = float3(0.0);
      float cell = 0.088 * s * uScale;
      float2 x = p / cell;
      float2 id = floor(x) - 1.0;
      for (int i = 0; i < 9; i++) {
        float row = floor(float(i) / 3.0);
        float2 at = id + float2(float(i) - 3.0 * row, row);
        float2 mid = (at + 0.5) * cell;
        // The light in this place: the brighter of seven points count for more, in
        // its colour and in where it lies.
        float3 seen = float3(0.0);
        float2 spot = float2(0.0);
        float sum = 0.0;
        float2 dir = float2(0.33, 0.0);
        for (int j = 0; j < 7; j++) {
          float2 off = j == 6 ? float2(0.0) : dir;
          float3 part = tap(frame, f0, mid + off * cell);
          float weight = max(max(part.r, part.g), part.b);
          weight = pow(weight, 12.0) + 0.000001;
          seen += part * weight;
          spot += off * weight;
          sum += weight;
          dir = float2(0.5 * dir.x - 0.8660254 * dir.y, 0.8660254 * dir.x + 0.5 * dir.y);
        }
        seen /= sum;
        spot /= sum;
        float3 h = hash3(at + 19.0);
        float drift = 6.2831853 * h.z + 0.7 * uTime;
        float2 q = x - at - 0.5 - spot - 0.04 * float2(cos(drift), sin(1.3 * drift));
        float big = 0.5 + 0.42 * h.x;
        float lean = 0.5 * (h.y - 0.5) + 0.06 * sin(drift);
        q = float2(q.x + lean * q.y, q.y - lean * q.x) / big;
        float edge = -heart(q);
        if (edge <= 0.0) continue;
        // How far it stands out from what lies around it.
        float2 r = float2(0.13, 0.06) * s;
        float round0 = dot(tap(frame, f0, mid + r) + tap(frame, f0, mid - r) + tap(frame, f0, mid + float2(-r.y, r.x)) + tap(frame, f0, mid - float2(-r.y, r.x)), float3(0.0833333));
        float bright = max(max(seen.r, seen.g), seen.b);
        float glow = smoothstep(uThreshold - 0.16, uThreshold + 0.16, bright) * smoothstep(0.08, 0.36, bright - round0);
        float3 hue = seen / max(bright, 0.05);
        hue = mix(hue, hue * hue, 0.7);
        // A lens leaves the rim of each a little brighter.
        float body = smoothstep(0.0, 0.09, edge) * (0.56 + 0.5 * exp(-edge / 0.1));
        light = 1.0 - (1.0 - light) * (1.0 - clamp(hue * body * glow * (0.86 + 0.1 * sin(drift)), 0.0, 1.0));
      }
      color = 1.0 - (1.0 - color) * (1.0 - light * uIntensity);
      target.write(float4(color, 1.0), gid);
    }
    """
}
