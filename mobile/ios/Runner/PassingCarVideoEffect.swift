import Foundation
import divine_video_player
import pro_video_editor

/// Passing car: a dark room that the headlights of a car driving by sweep
/// across, through a window.
///
/// The picture is dimmed to a blue night. Once every five seconds the light of
/// the window's four panes slides over it from left to right, leaning over as
/// the car passes, and shows the picture in full where it falls. It comes and
/// goes softly, so it does not flash.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// dark the room is), `speed` (0–3: how fast the cars drive by, as a share of
/// the default; 0 stops the light) and `color` (the headlights'). `fadeInUs`,
/// `fadeOutUs` and `durationUs` fade its strength in and out.
final class PassingCarVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.passingCar"

  private let intensity: Double
  private let fade: EffectFade
  private let color: [Double]
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    color = Self.readColor(params, "color", fallback: 0xFFFF_E0A8)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in PassingCarVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in PassingCarVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000 * speed] + color
  }

  static let function = "divinePassingCar"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `PassingCarVideoEffect`'s shader line for line.
  static let source = """
    kernel void divinePassingCar(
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
      float3 uColor = float3(u[3].z, u[3].w, u[4].x);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float3 base = tap(frame, f0, p);
      // The car passes once every five seconds, the light quickest when nearest.
      float way = fract(uTime / 5.0 + 0.32);
      float pass = 2.0 * way - 1.0;
      float x = (p.x - 0.5 * uSize.x) / uSize.x;
      float y = p.y / uSize.y;
      float at = 1.15 * (0.55 * pass + 0.45 * pass * pass * pass);
      float lean = 0.42 * (y - 0.5) * pass + 0.1 * (y - 0.5);
      float wide = 0.17 + 0.07 * (1.0 - pass * pass);
      float across = (x - at - lean) / wide;
      // The window's two panes throw the beam in two with a bar between.
      float soft = 0.16 + 0.1 * abs(pass);
      float beam = smoothstep(-1.0 - soft, -1.0 + soft, across) * (1.0 - smoothstep(1.0 - soft, 1.0 + soft, across));
      beam *= 1.0 - 0.75 * exp(-across * across / 0.012);
      float v = (y - 0.55 - 0.04 * pass) / 0.4;
      beam *= smoothstep(-1.12, -0.88, v) * (1.0 - smoothstep(0.88, 1.12, v)) * (1.0 - 0.7 * exp(-v * v / 0.0022));
      float spill = exp(-(x - at) * (x - at) / 0.16);
      float come = smoothstep(0.0, 0.16, way) * (1.0 - smoothstep(0.84, 1.0, way));
      float level = dot(base, float3(0.299, 0.587, 0.114));
      float3 night = mix(float3(level), base, 0.45) * float3(0.12, 0.15, 0.25);
      float3 lit = base * uColor * (1.25 * beam + 0.22 * spill) + uColor * 0.07 * beam;
      float3 color = mix(base, min(night + come * lit, float3(1.0)), k);
      target.write(float4(color, 1.0), gid);
    }
    """
}
