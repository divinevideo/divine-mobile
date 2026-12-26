import Foundation
import divine_video_player
import pro_video_editor

/// Star glint: small bright points of the picture, such as lamps, sequins and
/// reflections, sparkle as four-pointed stars, as through a star filter on the
/// lens.
///
/// Each pixel looks out along the four rays for a light that is brighter than
/// the sensitivity asks for and brighter than what lies to either side of it,
/// so a white wall or the sky makes no star. The rays keep the light's own
/// colour, warm near it and cooler towards their tips. Interleaved gradient
/// noise shifts the 18 steps of each ray from pixel to pixel, so they leave a
/// fine grain rather than dots.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// bright the stars are), `length` (0.3–2: how long their rays are, as a share
/// of the default), `sensitivity` (0–1: how dim a light may be and still make a
/// star) and `angle` (-45–45: how far the rays are turned, in degrees
/// anticlockwise). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength
/// in and out.
final class StarGlintVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.starGlint"

  private let intensity: Double
  private let fade: EffectFade
  private let length: Double
  private let threshold: Double
  private let turn: [Double]

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    length = Self.readNumber(params, "length", fallback: 1, in: 0.3...2)
    threshold = 0.85 - 0.5 * Self.readNumber(params, "sensitivity", fallback: 0.5, in: 0...1)
    turn = Self.turn(degrees: Self.readNumber(params, "angle", fallback: 20, in: -45...45))
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in StarGlintVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in StarGlintVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, length, threshold] + turn : nil
  }

  static let function = "divineStarGlint"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `StarGlintVideoEffect`'s shader line for line.
  static let source = """
    static float glare(float3 c) {
      return 0.5 * max(max(c.r, c.g), c.b) + 0.5 * dot(c, float3(0.299, 0.587, 0.114));
    }

    // How much of the light at q makes a star, in its own colour: none below
    // `threshold`, and none of a wide bright area, whose surroundings `e` to
    // either side are bright as well.
    static float3 spark(texture2d<float, access::sample> frame, Frame f0, float2 q, float threshold, float2 e) {
      float3 c = tap(frame, f0, q);
      float bright = glare(c);
      if (bright <= threshold) return float3(0.0);
      float around = max(glare(tap(frame, f0, q + e)), glare(tap(frame, f0, q - e)));
      return c * smoothstep(threshold, threshold + 0.1, bright) * smoothstep(0.08, 0.35, bright - around);
    }

    kernel void divineStarGlint(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uLength = u[3].y;
      float uThreshold = u[3].z;
      float2 uTurn = float2(u[3].w, u[4].x);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float reach = 0.16 * s * uLength;
      float jitter = fract(52.9829189 * fract(dot(p, float2(0.06711056, 0.00583715))));
      float2 one = uTurn;
      float2 two = float2(-uTurn.y, uTurn.x);
      float2 e = 0.028 * s * float2(0.8, 0.6);
      float3 star = float3(0.0);
      for (int i = 0; i < 18; i++) {
        float t = (float(i) + jitter) / 18.0;
        float far = reach * t;
        float w = (1.0 - t) * (1.0 - t);
        float3 sum = spark(frame, f0, p + one * far, uThreshold, e) + spark(frame, f0, p - one * far, uThreshold, e);
        sum += spark(frame, f0, p + two * far, uThreshold, e) + spark(frame, f0, p - two * far, uThreshold, e);
        star += sum * w * mix(float3(1.0, 0.96, 0.88), float3(0.72, 0.86, 1.0), t);
      }
      star *= uIntensity;
      float3 color = 1.0 - (1.0 - tap(frame, f0, p)) * (1.0 - clamp(star, 0.0, 1.0));
      target.write(float4(color, 1.0), gid);
    }
    """
}
