import Foundation
import divine_video_player
import pro_video_editor

/// Sparkler: a sparkler is swung through the air in front of the picture and
/// draws a heart, a loop or a star in light, which goes on glowing for most of
/// a round, as on a long exposure, and cools from white to orange. Sparks fly
/// off it.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// bright the sparkler is, and how dark the picture around it), `figure` (0
/// heart, 1 loop, 2 star), `centerX` and `centerY` (0–1: the middle of the
/// figure, as shares of the frame from its top left), `size` (0.5–2: how large
/// it is, as a share of the default) and `speed` (0–3: how fast the sparkler
/// goes, as a share of the default). `fadeInUs`, `fadeOutUs` and `durationUs`
/// fade its strength in and out. `centerPath` moves the centre along a followed
/// object; see ``EffectCenter``.
final class SparklerVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.sparkler"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double
  private let speed: Double
  private let figure: Double
  private let center: EffectCenter

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    figure = Self.readFigure(params)
    center = EffectCenter.read(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in SparklerVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in SparklerVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// What the sparkler draws, from `figure`: a whole number from 0 (heart) to
  /// 2 (star), a heart when it is missing, as the Dart effect settings catalog
  /// stores it.
  static func readFigure(_ params: [String: Any]) -> Double {
    readNumber(params, "figure", fallback: 0, in: 0...2).rounded()
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [strength, Double(effectTimeUs) / 1_000_000 * speed, scale, figure]
      + center.at(effectTimeUs)
  }

  static let function = "divineSparkler"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/sparkler.frag` line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    // Where the sparkler is after `turn` rounds of the figure.
    static float2 way(float turn, float figure) {
      float a = 6.2831853 * turn;
      float2 shake = 0.008 * float2(sin(2.3 * a + 1.0), cos(1.7 * a));
      if (figure < 0.5) {
        float w = sin(a);
        return float2(16.0 * w * w * w, 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a) + 2.5) / 46.0 + shake;
      }
      if (figure < 1.5) return float2(0.36 * sin(a), 0.2 * sin(2.0 * a)) + shake;
      float n = 5.0 * fract(turn);
      float i = floor(n);
      float b0 = 1.5707963 + 2.5132741 * i;
      float b1 = b0 + 2.5132741;
      float f = fract(n);
      return 0.36 * mix(float2(cos(b0), sin(b0)), float2(cos(b1), sin(b1)), f * f * (3.0 - 2.0 * f)) + shake;
    }

    // Distance from q to the straight piece from a to b.
    static float piece(float2 q, float2 a, float2 b) {
      float2 d = b - a;
      return length(q - a - d * clamp(dot(q - a, d) / max(dot(d, d), 0.000001), 0.0, 1.0));
    }

    kernel void divineSparkler(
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
      float uFigure = u[3].w;
      float2 uCenter = u[4].xy;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float3 plain = tap(frame, f0, p);
      float2 q = (p - float2(uCenter.x, 1.0 - uCenter.y) * uSize) / (s * uScale);
      float pace = 0.36;
      float now = pace * uTime;
      float3 light = float3(0.0);
      // What it drew, thinner and redder the older it is.
      float2 a = way(now, uFigure);
      float2 head = a;
      for (int i = 0; i < 56; i++) {
        float old = (float(i) + 1.0) / 56.0;
        float2 b = way(now - 0.93 * old, uFigure);
        float d = piece(q, a, b);
        float left = 1.0 - old;
        float wide = 0.0022 + 0.0042 * left;
        float3 hue = mix(float3(1.0, 0.34, 0.06), float3(1.0, 0.86, 0.55), left * left);
        light = max(light, hue * (1.25 * exp(-d * d / (wide * wide)) + 0.34 * exp(-d / (0.012 + 0.012 * left))) * smoothstep(0.0, 0.5, left));
        a = b;
      }
      // The burning tip.
      float r = length(q - head);
      light += float3(1.0, 0.93, 0.78) * (1.8 * exp(-r * r / 0.0004) + 0.5 * exp(-r / 0.035));
      // The sparks.
      for (int i = 0; i < 72; i++) {
        float n = float(i);
        float life = 0.3 + 0.34 * hash3(float2(n, 3.0)).x;
        float beat = uTime / life + hash3(float2(n, 9.0)).y;
        float age = fract(beat);
        float3 h = hash3(float2(n + 0.5, floor(beat) + 1.0));
        float2 from0 = way(now - 0.3 * pace * age * life, uFigure);
        float turn = 6.2831853 * h.x;
        float2 dir = float2(cos(turn), sin(turn));
        float reach = 0.045 + 0.2 * h.y * h.y;
        float far = reach * (1.0 - exp(-4.0 * age));
        float tail = reach * (1.0 - exp(-4.0 * max(age - 0.2, 0.0)));
        float2 drop = float2(0.0, -0.05 * age * age);
        float2 tip = from0 + dir * far + drop;
        float d = piece(q, from0 + dir * tail + drop, tip);
        float glow = 1.0 - age;
        float spark = exp(-d * d / 0.0000032) + 0.16 * exp(-d / 0.006);
        // It splits into a star.
        float2 g = q - tip;
        float ray = exp(-abs(g.x * dir.x + g.y * dir.y) / 0.0014) + exp(-abs(g.x * dir.y - g.y * dir.x) / 0.0014) + 0.8 * exp(-abs(g.x * cos(turn + 0.7854) + g.y * sin(turn + 0.7854)) / 0.0014);
        spark += ray * exp(-length(g) / 0.008) * smoothstep(0.35, 0.6, age) * step(0.45, h.z);
        light += mix(float3(1.0, 0.55, 0.16), float3(1.0, 0.92, 0.7), glow) * spark * glow * 1.15;
      }
      // The night around it, lit warm by the light.
      float k = uIntensity;
      float3 color = plain * mix(float3(1.0), float3(0.52, 0.5, 0.58), 0.8 * k);
      color += plain * float3(1.0, 0.62, 0.3) * 0.55 * k * exp(-r / 0.24);
      color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - clamp(light * k, 0.0, 1.0));
      target.write(float4(color, 1.0), gid);
    }
    """
}
