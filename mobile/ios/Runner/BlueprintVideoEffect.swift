import Foundation
import divine_video_player
import pro_video_editor

/// Blueprint: the picture drawn as an architectural blueprint, its outlines in
/// thin white and pale cyan lines on deep Prussian-blue paper, over a faint
/// grid.
///
/// The outlines follow where the brightness changes sharply, found with a
/// Sobel filter whose taps stay about the same share of the frame at every
/// resolution; the strongest ones draw white, fainter ones pale cyan. Behind
/// them a faint grid of fine lines, every fifth one a little brighter, is
/// centred on the frame and measured in its shorter side, so the preview and
/// the export draw the same number of cells. The paper is mottled and grained
/// like a print, a shade lighter where the picture is bright and darker
/// towards its corners. It holds still.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the picture turns into the blueprint), `sensitivity` (0–1: how faint an
/// outline still draws a line; 0 keeps only the strongest outlines) and
/// `density` (0.5–2: how close together the grid lines lie, as a share of the
/// default 24 cells across the shorter side). Mirrors the Kotlin
/// `BlueprintSettings`. `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out.
final class BlueprintVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.blueprint"

  private let intensity: Double
  private let fade: EffectFade
  private let sensitivity: Double
  private let density: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    sensitivity = Self.readNumber(params, "sensitivity", fallback: 0.5, in: 0...1)
    density = Self.readNumber(params, "density", fallback: 1, in: 0.5...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in BlueprintVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in BlueprintVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, sensitivity, density] : nil
  }

  static let function = "divineBlueprint"

  /// `s` is the frame's shorter side, `e` the Sobel filter's step, `g` the
  /// gap between grid lines and `w` their width, all in pixels; the grid runs
  /// from the frame's centre `q`. `lo` is the outline strength where a line
  /// starts to show, lower the more sensitive.
  static let source = """
    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    static float grain(float2 q) {
      return fract(52.9829189 * fract(dot(q, float2(0.06711056, 0.00583715))));
    }

    // Smooth noise: the grain of the four cells around `q`, blended.
    static float mottle(float2 q) {
      float2 i = floor(q);
      float2 f = q - i;
      f = f * f * (3.0 - 2.0 * f);
      float a = grain(i);
      float b = grain(i + float2(1.0, 0.0));
      float c = grain(i + float2(0.0, 1.0));
      float d = grain(i + float2(1.0, 1.0));
      return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
    }

    // How much of the output pixel at `x` (spanning `step` frame pixels) the
    // grid lines `g` apart and `w` wide cover, one of them at 0.
    static float rule(float x, float g, float w, float step) {
      float d = abs(fract(x / g + 0.5) - 0.5) * g;
      return clamp(0.5 * w - d + 0.5 * step, 0.0, min(w, step)) / step;
    }

    kernel void divineBlueprint(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uSensitivity = u[3].y;
      float uDensity = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float e = max(1.0, s / 540.0);
      float3 color = tap(frame, f, p);
      float tl = luma(tap(frame, f, p + float2(-e, e)));
      float tc = luma(tap(frame, f, p + float2(0.0, e)));
      float tr = luma(tap(frame, f, p + float2(e, e)));
      float ml = luma(tap(frame, f, p + float2(-e, 0.0)));
      float mr = luma(tap(frame, f, p + float2(e, 0.0)));
      float bl = luma(tap(frame, f, p + float2(-e, -e)));
      float bc = luma(tap(frame, f, p + float2(0.0, -e)));
      float br = luma(tap(frame, f, p + float2(e, -e)));
      float gx = tr + 2.0 * mr + br - tl - 2.0 * ml - bl;
      float gy = tl + 2.0 * tc + tr - bl - 2.0 * bc - br;
      float edge = length(float2(gx, gy));
      float lo = 0.5 - 0.4 * uSensitivity;
      float ink = smoothstep(lo, lo + 0.2, edge);
      float white = smoothstep(lo + 0.2, lo + 0.8, edge);
      float tone = (luma(color) + tl + tc + tr + ml + mr + bl + bc + br) / 9.0;
      float2 q = p - 0.5 * uSize;
      float2 step = u[2].zw;
      float g = max(6.0, s / 24.0 / uDensity);
      float w = max(1.0, s / 1080.0);
      float minor = max(rule(q.x, g, w, step.x), rule(q.y, g, w, step.y));
      float major = max(rule(q.x, 5.0 * g, w, step.x), rule(q.y, 5.0 * g, w, step.y));
      float grid = max(0.12 * minor, 0.3 * major);
      float fibre = grain(floor(p / e));
      float cloud = mottle(q / (0.25 * s));
      float2 corner = q / s;
      float shade = (0.86 + 0.12 * cloud + 0.06 * fibre + 0.16 * tone) * max(0.0, 1.0 - 0.15 * dot(corner, corner));
      float3 paper = float3(0.04, 0.2, 0.38) * shade;
      float3 board = mix(paper, float3(0.66, 0.86, 0.98), grid);
      float3 chalk = mix(float3(0.62, 0.87, 0.98), float3(0.97, 0.99, 1.0), white);
      float3 blueprint = mix(board, chalk, ink * (0.85 + 0.15 * fibre));
      target.write(float4(mix(color, blueprint, uIntensity), 1.0), gid);
    }
    """
}
