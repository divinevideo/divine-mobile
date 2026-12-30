import Foundation
import divine_video_player
import pro_video_editor

/// Doodle notebook: the picture drawn with a ballpoint pen on squared paper, by a
/// hand that draws it anew eight times a second.
///
/// The lines are where the picture is darker than what lies around it, each gone
/// over twice, a little off. Dark parts are scribbled in with slanted lines, the
/// darkest crossed.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how much
/// of the picture is drawn), `size` (0.5–2: how large the squares of the paper
/// are, as a share of the default) and `color` (the ink's, as an ARGB integer).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
final class DoodleNotebookVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.doodleNotebook"

  /// The ink of a blue ballpoint pen.
  static let defaultInk: Int64 = 0xFF17_2B9E

  private let intensity: Double
  private let fade: EffectFade
  private let square: Double
  private let ink: [Double]

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    square = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    ink = Self.readColor(params, "color", fallback: Self.defaultInk)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in DoodleNotebookVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in DoodleNotebookVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// Which drawing shows `effectTimeUs` after the effect started: a new one
  /// every eighth of a second, and after 16 the first again, as the noise would
  /// grow coarse further out. Mirrors the Android
  /// `DoodleNotebookVideoEffect.strokeOf`.
  static func stroke(_ effectTimeUs: Int64) -> Int64 {
    let stroke = Int64((Double(effectTimeUs) / 125_000).rounded(.down)) % 16
    return stroke < 0 ? stroke + 16 : stroke
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [strength, Double(Self.stroke(effectTimeUs)), square] + ink
  }

  static let function = "divineDoodleNotebook"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/doodle_notebook.frag` line for line.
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

    // How far the hand is off at q, from -1 to 1 each way, in its nth line of the
    // drawing `stroke`.
    static float2 shake(float2 q, float n, float stroke) {
      return 2.0 * float2(noise(q + 17.3 * stroke + 5.1 * n), noise(q + 41.7 + 23.9 * stroke + 3.7 * n)) - 1.0;
    }

    // How much of a line there is at q, how much darker it is close by than further
    // out, and how bright it is all around.
    static float2 line(texture2d<float, access::sample> frame, Frame f0, float2 q, float e) {
      float near0 = 0.0;
      float wide = 0.0;
      float2 dir = float2(1.0, 0.0);
      for (int i = 0; i < 8; i++) {
        near0 += luma(tap(frame, f0, q + 0.75 * e * dir));
        wide += luma(tap(frame, f0, q + 2.6 * e * dir));
        dir = float2(0.70710678 * (dir.x - dir.y), 0.70710678 * (dir.x + dir.y));
      }
      near0 /= 8.0;
      wide /= 8.0;
      float drop = (wide - near0) / (0.14 + 0.5 * wide);
      return float2(smoothstep(0.045, 0.15, drop), wide);
    }

    // Slanted lines `gap` apart and `wide` wide, in a hand that shakes; `d` is the
    // way across them.
    static float scribble(float2 q, float2 d, float gap, float wide, float seed) {
      float across = dot(q, d);
      float along = dot(q, float2(-d.y, d.x));
      across += gap * (0.9 * (noise(float2(along / (9.0 * gap), across / (6.0 * gap)) + seed) - 0.5));
      float n = floor(across / gap);
      float off = abs(fract(across / gap) - 0.5 + 0.34 * (hash1(float2(n, seed)) - 0.5)) * gap;
      float press = 0.55 + 0.45 * noise(float2(along / (5.0 * gap), 3.7 * n + seed));
      return press * (1.0 - smoothstep(0.35 * wide, 1.1 * wide, off));
    }

    kernel void divineDoodleNotebook(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uStroke = u[3].y;
      float uSquare = u[3].z;
      float3 uInk = float3(u[3].w, u[4].x, u[4].y);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float e = max(1.0, 0.0034 * s);
      float3 color = tap(frame, f0, p);
      // Squared paper, a little uneven.
      float square = 0.0525 * s * uSquare;
      float2 g = abs(fract(p / square) - 0.5) * square;
      float ruled = max(1.0 - smoothstep(0.3, 1.0, (0.5 * square - max(g.x, g.y)) / max(0.0013 * s, 0.6)), 0.0);
      float fibre = 0.6 * noise(p / (0.006 * s)) + 0.4 * noise(p / (0.0022 * s));
      float3 paper = float3(0.985, 0.98, 0.955) * (0.965 + 0.035 * fibre) * (1.0 - 0.05 * noise(2.0 * p / s + 3.0));
      paper = mix(paper, float3(0.62, 0.76, 0.9), 0.62 * ruled);
      // The lines, gone over twice.
      float2 one = line(frame, f0, p + 0.0055 * s * shake(p / (0.075 * s), 0.0, uStroke) + 0.0016 * s * shake(p / (0.016 * s), 0.0, uStroke), e);
      float2 two = line(frame, f0, p + 0.0085 * s * shake(p / (0.11 * s), 1.0, uStroke) + 0.0016 * s * shake(p / (0.016 * s), 1.0, uStroke), e);
      float press = 0.72 + 0.28 * noise(p / (0.03 * s) + uStroke);
      float mark = 1.0 - (1.0 - 0.92 * press * one.x) * (1.0 - 0.6 * press * two.x);
      // The dark parts, scribbled in.
      float dark = 0.5 * (one.y + two.y) + 0.1 * (noise(p / (0.035 * s) + 2.0 * uStroke) - 0.5);
      float gap = 0.0135 * s;
      float pen = max(0.0026 * s, 0.8);
      float2 q = p + 0.002 * s * shake(p / (0.05 * s), 2.0, uStroke);
      float fill = scribble(q, float2(0.76604444, 0.64278761), gap, pen, uStroke) * (1.0 - smoothstep(0.3, 0.44, dark));
      fill = max(fill, scribble(q, float2(0.93969262, -0.34202014), 0.9 * gap, pen, uStroke + 7.0) * (1.0 - smoothstep(0.14, 0.24, dark)));
      mark = 1.0 - (1.0 - mark) * (1.0 - 0.72 * fill);
      // A ballpoint skips on the grain of the paper.
      mark *= 0.86 + 0.14 * smoothstep(0.25, 0.5, fibre);
      float3 page = mix(paper, uInk * (0.82 + 0.3 * fibre), mark);
      target.write(float4(mix(color, page, uIntensity), 1.0), gid);
    }
    """
}
