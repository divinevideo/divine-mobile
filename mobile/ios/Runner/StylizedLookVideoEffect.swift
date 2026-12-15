import Foundation
import divine_video_player
import pro_video_editor

/// The cyberpunk and vaporwave looks: a colour grade with a glow, which the
/// lookup tables of ``LookVideoEffect`` cannot hold.
///
/// Each look grades every colour by its brightness: it sets the black and
/// white points and the contrast, keeps part of the colour, tints it from a
/// ramp of three colours running from the shadows to the highlights and
/// saturates or mutes the result, all without moving its brightness, then
/// maps it between a floor and a ceiling. A soft glow spreads from the
/// brightest parts on top.
///
/// Cyberpunk: deep blacks and high contrast, teal shadows, violet mids and hot
/// pink highlights, vivid, with a strong pink glow round the lights.
/// Vaporwave: lifted lavender blacks and low contrast, lavender shadows, pink
/// mids and turquoise highlights, muted to pastel, with a wide, faint haze.
///
/// The glow sums 32 taps spread over a disc on a golden-angle spiral, each
/// counted by how far it is above the look's glow threshold and less towards
/// the edge of the disc. The spiral is turned by a fixed noise per pixel, so a
/// small light spreads into a soft, slightly grainy halo rather than a ring of
/// copies; the noise depends only on the position, so it holds still. Nothing
/// in it moves, so it does not flash.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the look is mixed over the picture) and the `fadeInUs`,
/// `fadeOutUs` and `durationUs` that fade its strength in and out.
final class StylizedLookVideoEffect: ShaderVideoEffect {
  /// Which look; the raw value is what the shader tells them apart by.
  enum Style: Double, CaseIterable {
    case cyberpunk = 0
    case vaporwave = 1

    /// The id the Dart `CustomVideoEffect` names.
    var id: String {
      switch self {
      case .cyberpunk: return "divine.cyberpunk"
      case .vaporwave: return "divine.vaporwave"
      }
    }
  }

  private let style: Style
  private let intensity: Double
  private let fade: EffectFade

  init(style: Style, params: [String: Any]) {
    self.style = style
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers every look, each under its own id, for exports and for the
  /// editor preview, and compiles their shader ahead of the first frame.
  static func register() {
    for style in Style.allCases {
      CustomVideoEffects.register(style.id) { params in
        StylizedLookVideoEffect(style: style, params: params)
      }
      VideoFrameEffects.register(style.id) { params in
        StylizedLookVideoEffect(style: style, params: params)
      }
    }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, style.rawValue] : nil
  }

  static let function = "divineStylizedLook"

  /// The Android shader and the picker tile's `shaders/stylized_look.frag`,
  /// line for line. `pick` takes the cyberpunk value at style 0 and the
  /// vaporwave value at style 1. `p` is in pixels with y up, from the bottom
  /// left; `s` is the shorter side.
  static let source = """
    constant float kLookTurnCos = -0.7373688;
    constant float kLookTurnSin = 0.6754903;

    static float lookLuma(float3 c) {
      return dot(c, float3(0.2126, 0.7152, 0.0722));
    }

    static float pick(float a, float b, float style) {
      return mix(a, b, style);
    }

    static float3 pick3(float3 a, float3 b, float style) {
      return mix(a, b, style);
    }

    static float3 lookGrade(float3 c, float style) {
      float black = pick(0.07, 0.0, style);
      float white = pick(0.95, 1.0, style);
      float3 x = clamp((c - black) / (white - black), 0.0, 1.0);
      x = clamp(mix(x, x * x * (3.0 - 2.0 * x), pick(0.6, -0.4, style)), 0.0, 1.0);
      float y = lookLuma(x);
      float3 tint = mix(
        mix(pick3(float3(0.0, 0.65, 0.9), float3(0.55, 0.35, 0.95), style),
            pick3(float3(0.4, 0.3, 1.0), float3(1.0, 0.5, 0.8), style),
            smoothstep(pick(0.2, 0.1, style), pick(0.5, 0.4, style), y)),
        pick3(float3(1.0, 0.2, 0.7), float3(0.35, 0.95, 0.95), style),
        smoothstep(0.5, 0.85, y));
      float tinted = smoothstep(0.0, 0.08, y) * (1.0 - 0.5 * smoothstep(0.85, 1.0, y));
      float3 toned = mix(float3(y), x, pick(0.8, 0.55, style)) +
        (tint - lookLuma(tint)) * (pick(0.5, 0.65, style) * tinted);
      float3 vivid = clamp(float3(y) + (toned - y) * pick(1.35, 0.85, style), 0.0, 1.0);
      return mix(pick3(float3(0.0, 0.0, 0.015), float3(0.17, 0.11, 0.25), style),
                 pick3(float3(1.0), float3(0.94, 0.96, 0.98), style),
                 vivid);
    }

    static float3 lookGlow(
      texture2d<float, access::sample> frame, Frame f, float2 p, float radius, float threshold
    ) {
      float jitter = fract(52.9829189 * fract(dot(p, float2(0.06711056, 0.00583715))));
      float angle = 6.2831853 * jitter;
      float2 dir = float2(cos(angle), sin(angle));
      float3 sum = float3(0.0);
      for (int i = 0; i < 32; i++) {
        float t = (float(i) + 0.5) / 32.0;
        float3 c = tap(frame, f, p + dir * (radius * sqrt(t)));
        sum += c * (smoothstep(threshold, 1.0, lookLuma(c)) * (1.0 - t));
        dir = float2(dir.x * kLookTurnCos - dir.y * kLookTurnSin,
                     dir.x * kLookTurnSin + dir.y * kLookTurnCos);
      }
      return sum / 16.0;
    }

    kernel void divineStylizedLook(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uStyle = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float3 base = tap(frame, f, p);
      float3 graded = lookGrade(base, uStyle);
      float3 light = lookGlow(
        frame, f, p, pick(0.035, 0.06, uStyle) * s, pick(0.75, 0.55, uStyle));
      float3 glowTint = pick3(float3(1.0, 0.3, 0.85), float3(0.92, 0.88, 1.0), uStyle);
      float3 glow = mix(light, glowTint * (lookLuma(light) / lookLuma(glowTint)), 0.5) *
        pick(0.75, 0.45, uStyle);
      float3 look = 1.0 - (1.0 - graded) * (1.0 - clamp(glow, 0.0, 1.0));
      target.write(float4(mix(base, look, uIntensity), 1.0), gid);
    }
    """
}
