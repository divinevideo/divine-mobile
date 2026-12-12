import Foundation
import divine_video_player
import pro_video_editor

/// Firelight: the picture is lit as by a campfire just below its bottom edge,
/// warm and brightest near the fire, darker and cooler away from it and in
/// the corners, and the fire's glow flickers.
///
/// The picture is graded towards the fire's colour and lit by an ambient
/// light that dims and cools with the distance from the fire and towards the
/// corners. The fire's glow is a soft ellipse around a point a little below
/// the bottom edge, spreading half as far again sideways as it rises: it
/// brightens and warms what it falls on, multiplying the picture, so dark
/// parts stay dark, and hangs as a faint haze just above the fire.
///
/// The flicker is three wobbles of time: the glow reaches further and less
/// far, the fire sways a little from side to side, and its light brightens
/// and dims, a little later further along the picture, so licks of light run
/// across it. Each wobble is three sine waves at unrelated paces, each bent
/// by a slower one, so it never settles into a regular pulse. Over the last
/// second of the effect's window, or its last third when that is shorter,
/// the wobbles blend into the ones it started with, so an effect over the
/// whole video loops without a jump.
///
/// It must not flash (WCAG 2.3.1): the picture is drawn twice, with a steady
/// and with a flickering fire, and the difference is softly limited in linear
/// light against the general and saturated-red flash thresholds. The flicker
/// depends on position, time and the effect window, so the preview and export
/// flicker alike.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strong the effect is), `color` (the fire's colour, ARGB, amber by
/// default), `centerX` (0–1: where the fire sits along the bottom edge, as a
/// share of the width from the left), `reach` (0.25–1: how far up the glow
/// rises, as a share of the height), `flicker` (0–2: how strongly it
/// flickers, as a share of the default; 0 holds it steady) and `speed` (0–3:
/// how fast, as a share of the default; 0 holds it still).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out,
/// and `durationUs` is the window its flicker loops over.
final class FirelightVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.firelight"

  private let intensity: Double
  private let fade: EffectFade
  private let loopSeconds: Double
  private let center: Double
  private let color: [Double]
  private let reach: Double
  private let flicker: Double
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    loopSeconds =
      max(0, (params[EffectFade.durationParam] as? NSNumber)?.doubleValue ?? 0) / 1_000_000
    center = Self.readNumber(params, "centerX", fallback: 0.35, in: 0...1)
    color = Self.readColor(params, "color", fallback: 0xFFFF_8A2E)
    reach = Self.readNumber(params, "reach", fallback: 0.55, in: 0.25...1)
    flicker = Self.readNumber(params, "flicker", fallback: 1, in: 0...2)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in FirelightVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in FirelightVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0
      ? [intensity, Double(effectTimeUs) / 1_000_000, loopSeconds, center] + color
        + [reach, flicker, speed] : nil
  }

  static let function = "divineFirelight"

  /// `p` is in pixels with y up, from the bottom left; `s` is the shorter
  /// side.
  static let source = """
    static float fireWobble(float t, float seed) {
      return 0.5 * sin(3.1 * t + 1.7 * sin(0.83 * t + seed) + seed) +
        0.3 * sin(7.3 * t + 1.1 * sin(1.9 * t + 2.0 * seed) + 3.0 * seed) +
        0.2 * sin(13.1 * t + 0.6 * sin(3.7 * t + 3.0 * seed) + 5.0 * seed);
    }

    static float fireFlicker(float lead, float seed, float time, float loop, float speed) {
      float t = time * speed + lead;
      float blend = loop > 0.0
        ? smoothstep(loop - min(1.0, 0.3 * loop), loop, time)
        : 0.0;
      return mix(fireWobble(t, seed), fireWobble(t - loop * speed, seed), blend);
    }

    static float3 firelit(float3 base, float3 ambient, float2 q, float lick, float3 color) {
      float glow = exp(-dot(q, q));
      float3 heat = mix(color, float3(1.0, 0.85, 0.6), 0.4 * glow);
      float3 lit = clamp(base * (ambient + heat * (0.9 * glow * lick)), 0.0, 1.0);
      float3 haze = clamp(heat * (0.3 * glow * glow * lick), 0.0, 1.0);
      return 1.0 - (1.0 - lit) * (1.0 - haze);
    }

    static float fireLinearChannel(float c) {
      return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
    }

    static float3 fireLinearRgb(float3 c) {
      return float3(fireLinearChannel(c.r), fireLinearChannel(c.g), fireLinearChannel(c.b));
    }

    static float fireSrgbChannel(float c) {
      return c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1.0 / 2.4) - 0.055;
    }

    static float3 limitFireFlicker(float3 steady, float3 flickering) {
      float3 start = fireLinearRgb(steady);
      float3 end = fireLinearRgb(flickering);
      float3 delta = end - start;
      float lumaSwing = abs(dot(delta, float3(0.2126, 0.7152, 0.0722)));
      float3 redWeights = float3(1.0, -1.0, -1.0);
      float redStart = dot(start, redWeights);
      float redEnd = dot(end, redWeights);
      float redSwing = max(redStart, redEnd) > 0.0 ? abs(redEnd - redStart) : 0.0;
      // Same linear-light bounds as the Android and picker shaders.
      float3 lit = start + delta / (1.0 + max(lumaSwing / 0.035, redSwing / 0.016));
      return float3(fireSrgbChannel(lit.r), fireSrgbChannel(lit.g), fireSrgbChannel(lit.b));
    }

    kernel void divineFirelight(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uTime = u[3].y;
      float uLoop = u[3].z;
      float uCenter = u[3].w;
      float3 uColor = u[4].xyz;
      float uReach = u[4].w;
      float uFlicker = u[5].x;
      float uSpeed = u[5].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 radii = float2(1.5, 1.0) * (uReach * uSize.y);
      float2 fire = float2(uCenter * uSize.x, -0.15 * radii.y);
      float2 still = (p - fire) / radii;
      float3 base = tap(frame, f, p);
      float3 tint = mix(float3(1.0), uColor / max(max(uColor.r, uColor.g), max(uColor.b, 0.001)), 0.35);
      float corner = smoothstep(0.5, 1.4, length(p / uSize * 2.0 - 1.0));
      float far = smoothstep(0.6, 1.8, length(still));
      float shade = clamp(0.6 * far + 0.4 * corner, 0.0, 1.0);
      float3 ambient = mix(float3(0.8), float3(0.4, 0.46, 0.6), shade) * tint;
      float3 steady = firelit(base, ambient, still, 1.0, uColor);
      float sway = 0.03 * s * uFlicker * fireFlicker(0.0, 4.1, uTime, uLoop, uSpeed);
      float reach = 1.0 + 0.12 * uFlicker * fireFlicker(0.0, 0.0, uTime, uLoop, uSpeed);
      float lick = 1.0 + 0.1 * uFlicker * fireFlicker(0.4 * p.x / s, 2.3, uTime, uLoop, uSpeed);
      float3 flickering =
        firelit(base, ambient, (p - fire - float2(sway, 0.0)) / (radii * reach), lick, uColor);
      float3 lit = limitFireFlicker(mix(base, steady, uIntensity),
                                   mix(base, flickering, uIntensity));
      target.write(float4(lit, 1.0), gid);
    }
    """
}
