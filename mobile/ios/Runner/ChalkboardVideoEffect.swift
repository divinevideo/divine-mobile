import Foundation
import divine_video_player
import pro_video_editor

/// Chalkboard: the picture drawn in chalk on a school board. Outlines are chalk
/// lines, bright areas are hatched in slanting strokes, both in pale tints of
/// the picture's own colours, and the board shows wiped streaks.
///
/// The outlines are where the brightness changes, a little wobbly. A grain that
/// stays with the board breaks lines and strokes up as chalk skips over it.
/// Nothing depends on time, so it stands still where the picture does.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the drawing shows over the picture), `outline` (0–2: how strong and
/// wide the outlines are, as a share of the default) and `color` (the board's).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
final class ChalkboardVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.chalkboard"

  private let intensity: Double
  private let fade: EffectFade
  private let outline: Double
  private let board: [Double]

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    outline = Self.readNumber(params, "outline", fallback: 1, in: 0...2)
    board = Self.readColor(params, "color", fallback: 0xFF1A_3D2B)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in ChalkboardVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in ChalkboardVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, outline] + board : nil
  }

  static let function = "divineChalkboard"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `ChalkboardVideoEffect`'s shader line for line.
  static let source = """
    static float hash1(float2 p) {
      float3 q = fract(float3(p.xyx) * 0.1031);
      q += dot(q, q.yzx + 3.33);
      return fract((q.x + q.y) * q.z);
    }

    static float noise(float2 x) {
      float2 i = floor(x);
      float2 f = fract(x);
      float2 w = f * f * (3.0 - 2.0 * f);
      float a = hash1(i);
      float b = hash1(i + float2(1.0, 0.0));
      float c = hash1(i + float2(0.0, 1.0));
      float d = hash1(i + float2(1.0, 1.0));
      return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
    }

    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    // The picture's brightness around q, softened over e.
    static float soft(texture2d<float, access::sample> frame, Frame f0, float2 q, float e) {
      return 0.25 * (luma(tap(frame, f0, q + float2(e, e))) + luma(tap(frame, f0, q + float2(-e, e))) + luma(tap(frame, f0, q + float2(e, -e))) + luma(tap(frame, f0, q - float2(e, e))));
    }

    kernel void divineChalkboard(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uOutline = u[3].y;
      float3 uBoard = float3(u[3].z, u[3].w, u[4].x);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float e = max(1.0, s / 540.0);
      // A hand never draws quite straight.
      float2 q = p + 2.2 * e * (float2(noise(p / (18.0 * e)), noise(p / (18.0 * e) + 40.0)) - 0.5);
      float w = 1.6 * e * (0.6 + 0.4 * uOutline);
      float gx = soft(frame, f0, q + float2(w, 0.0), 0.7 * e) - soft(frame, f0, q - float2(w, 0.0), 0.7 * e);
      float gy = soft(frame, f0, q + float2(0.0, w), 0.7 * e) - soft(frame, f0, q - float2(0.0, w), 0.7 * e);
      float edge = length(float2(gx, gy)) * (0.6 + 0.4 * uOutline);
      float grain = 0.55 * noise(p / (1.7 * e)) + 0.45 * noise(p / (3.6 * e) + 7.0);
      float line = smoothstep(0.035, 0.16, edge) * smoothstep(0.12, 0.5, grain + 0.6 * edge);
      float3 base = tap(frame, f0, p);
      float level = soft(frame, f0, p, 3.0 * e);
      float along = (p.x + p.y) * 0.70710678;
      float across = (p.x - p.y) * 0.70710678 + 5.0 * e * noise(p / (30.0 * e));
      float stroke = 0.5 + 0.5 * cos(6.2831853 * across / (9.0 * e));
      float dust = noise(float2(along / (9.0 * e), across / (1.6 * e)));
      float fill = smoothstep(0.42, 0.95, level) * (0.3 + 0.7 * stroke) * smoothstep(0.3, 0.75, dust + 0.35 * level) * 0.75;
      float wiped = noise(float2((p.x + 0.35 * p.y) / (0.6 * s), (p.y - 0.35 * p.x) / (0.07 * s)));
      float3 board = uBoard * (0.8 + 0.25 * noise(p / (0.4 * s))) + 0.05 * wiped + 0.015 * grain;
      float3 pastel = mix(float3(0.95, 0.96, 0.93), clamp(base / max(luma(base), 0.12) * 0.85, 0.0, 1.0), 0.4);
      float3 drawn = mix(board, pastel, clamp(max(line, fill), 0.0, 1.0));
      target.write(float4(mix(base, drawn, uIntensity), 1.0), gid);
    }
    """
}
