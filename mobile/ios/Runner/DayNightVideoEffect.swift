import Foundation
import divine_video_player
import pro_video_editor

/// Day and night: the light over the picture goes once round the day over the
/// effect's window, from noon through a warm evening into a blue night with a
/// moon and stars, and back through a rosy morning to noon, so a video that
/// loops goes on without a jump.
///
/// Stars only show in the upper part, and only where the picture is smooth, so
/// they lie in a sky rather than over a face.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strongly the light changes the picture) and `durationUs`, the window the day
/// goes round in; see ``EffectRound``. `fadeInUs`, `fadeOutUs` and `durationUs`
/// fade its strength in and out.
final class DayNightVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.dayNight"

  private let intensity: Double
  private let fade: EffectFade
  private let round: EffectRound

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    round = EffectRound(params: params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in DayNightVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in DayNightVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [strength, round.at(effectTimeUs)]
  }

  static let function = "divineDayNight"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/day_night.frag` line for line.
  static let source = """
    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    static float3 screen(float3 a, float3 b) {
      return 1.0 - (1.0 - clamp(a, 0.0, 1.0)) * (1.0 - clamp(b, 0.0, 1.0));
    }

    kernel void divineDayNight(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uPhase = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 uv = p / uSize;
      float turn = 6.2831853 * uPhase;
      float high = cos(turn);
      float side = sin(turn) > 0.0 ? 0.0 : 1.0;
      float night = 1.0 - smoothstep(-0.55, 0.12, high);
      float low = exp(-high * high / 0.13);
      float3 plain = tap(frame, f0, p);

      // How much the picture changes close to the pixel.
      float rough = 0.0;
      float grey = luma(plain);
      float2 dir = float2(1.0, 0.0);
      for (int i = 0; i < 8; i++) {
        rough = max(rough, abs(luma(tap(frame, f0, p + 0.02 * s * dir)) - grey));
        dir = float2(dir.x * 0.70710678 - dir.y * 0.70710678, dir.x * 0.70710678 + dir.y * 0.70710678);
      }

      // The low sun: warm light that comes in from its side, long and soft.
      float3 warm = side < 0.5 ? float3(1.16, 0.84, 0.56) : float3(1.13, 0.88, 0.78);
      float3 glow = side < 0.5 ? float3(1.0, 0.46, 0.13) : float3(1.0, 0.55, 0.42);
      float3 lit = plain * mix(float3(1.0), warm, 0.9 * low);
      lit = mix(lit, lit * lit * (3.0 - 2.0 * lit), 0.35 * low);
      float2 sun = float2(mix(-0.04, 1.04, side) * uSize.x, (0.6 + 0.35 * high) * uSize.y);
      float away = length((p - sun) / s);
      lit = screen(lit, glow * low * (0.62 * exp(-2.1 * away) + 0.2 * exp(-0.8 * away)));

      // The night: dark, blue and less coloured, lighter where the moon shines.
      float3 dim = mix(plain, float3(grey), 0.55);
      dim = pow(dim, float3(1.25)) * float3(0.17, 0.27, 0.52);

      // The moon goes over the sky in an arc while the sun is down.
      float across = clamp((uPhase - 0.27) / 0.46, 0.0, 1.0);
      float2 moon = float2(mix(0.98, 0.02, across), 0.7 + 0.72 * across * (1.0 - across)) * uSize;
      float2 d = (p - moon) / (0.062 * s);
      float r = length(d);
      float disc = clamp((1.0 - r) * 0.062 * s + 0.5, 0.0, 1.0);
      float seas = 0.13 * exp(-5.0 * dot(d - float2(-0.3, 0.25), d - float2(-0.3, 0.25))) + 0.1 * exp(-8.0 * dot(d - float2(0.32, -0.1), d - float2(0.32, -0.1))) + 0.09 * exp(-9.0 * dot(d - float2(-0.1, -0.45), d - float2(-0.1, -0.45)));
      float up = smoothstep(0.55, 0.95, night);
      dim += float3(0.1, 0.15, 0.24) * exp(-0.16 * r) * up;

      // Stars, one to a cell of two grids at most, that twinkle gently.
      float sky = smoothstep(0.66, 0.9, uv.y) * (1.0 - smoothstep(0.05, 0.13, rough)) * smoothstep(0.6, 1.0, night);
      float stars = 0.0;
      for (int i = 0; i < 2; i++) {
        float n = float(i);
        float2 g = p / ((0.055 + 0.05 * n) * s) + 13.7 * n;
        float3 h = hash3(floor(g) + 7.0 + 31.0 * n);
        float2 off = (fract(g) - 0.2 - 0.6 * h.xy) * (0.055 + 0.05 * n) * s;
        float size = max(0.0016 + 0.0022 * h.z * h.z, 0.7 / s) * s;
        float twinkle = 0.75 + 0.25 * sin(turn * floor(5.0 + 6.0 * h.x) + 40.0 * h.y);
        stars += step(0.45, h.z) * twinkle * exp(-dot(off, off) / (size * size));
      }
      dim = screen(dim, float3(0.92, 0.95, 1.0) * stars * sky);
      dim = mix(dim, float3(0.98, 0.96, 0.88) * (1.0 - seas) * (1.0 - 0.12 * r * r), disc * up);

      float3 color = mix(lit, dim, night);
      target.write(float4(mix(plain, clamp(color, 0.0, 1.0), uIntensity), 1.0), gid);
    }
    """
}

/// How far round an effect is that goes once round over its window, so it ends
/// where it began and a video that loops goes on without a jump. Mirrors the
/// Android `EffectRound`.
struct EffectRound {
  /// The round's length when the window's is unknown.
  static let naturalWindowUs = 6_300_000.0

  /// How long the round takes, in microseconds: `durationUs` of the params.
  let windowUs: Double

  init(params: [String: Any]) {
    let duration = (params[EffectFade.durationParam] as? NSNumber)?.doubleValue ?? 0
    windowUs = duration.isFinite && duration > 0 ? duration : Self.naturalWindowUs
  }

  /// How far round it is, 0 to 1, `effectTimeUs` after its window started.
  func at(_ effectTimeUs: Int64) -> Double {
    let passed = Double(effectTimeUs) / windowUs
    return passed - passed.rounded(.down)
  }
}
