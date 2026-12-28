import Foundation
import divine_video_player
import pro_video_editor

/// Four seasons: a branch hangs into the picture from the top, and the year
/// goes once round over the effect's window, from blossoms in spring through
/// green summer leaves and red autumn ones to bare twigs under snow, and back
/// to blossoms. The light takes on the season's colour, and petals, motes of
/// light, leaves and snow fall.
///
/// What falls comes down a whole number of cells of its grids over the window,
/// `uRows`, and the cells repeat after as many, so a video that loops goes on
/// without a jump.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strongly the seasons show), `speed` (0–3: how fast everything falls, as a
/// share of the default) and `durationUs`, the window the year goes round in;
/// see ``EffectRound``. `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out.
final class FourSeasonsVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.fourSeasons"

  private let intensity: Double
  private let fade: EffectFade
  private let round: EffectRound
  private let rows: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    round = EffectRound(params: params)
    rows = Self.rows(
      windowUs: round.windowUs, speed: Self.readNumber(params, "speed", fallback: 1, in: 0...3))
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in FourSeasonsVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in FourSeasonsVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// How long the default speed takes to fall one cell, in microseconds.
  private static let rowUs = 1_050_000.0

  /// How many cells everything falls over a window of `windowUs` at `speed`:
  /// a whole number, and at least one.
  static func rows(windowUs: Double, speed: Double) -> Double {
    max(1, (windowUs * speed / rowUs + 0.5).rounded(.down))
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [strength, round.at(effectTimeUs), rows]
  }

  static let function = "divineFourSeasons"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/four_seasons.frag` line for line.
  static let source = """
    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    static float noise(float2 p) {
      float2 i = floor(p);
      float2 f = p - i;
      f = f * f * (3.0 - 2.0 * f);
      return mix(mix(hash3(i).x, hash3(i + float2(1.0, 0.0)).x, f.x), mix(hash3(i + float2(0.0, 1.0)).x, hash3(i + float2(1.0, 1.0)).x, f.x), f.y);
    }

    // How far inside a leaf q lies, pointed at both ends, along x from -1 to 1.
    static float leaf(float2 q, float wide) {
      float x = clamp(q.x, -1.0, 1.0);
      return min(wide * (1.0 - x * x) * (1.0 - 0.25 * x) - abs(q.y), 1.0 - abs(q.x));
    }

    // Signed distance to a twig from a to b, as thick as `wide` at a and thinner
    // towards b.
    static float twig(float2 q, float2 a, float2 b, float wide) {
      float2 d = b - a;
      float along = clamp(dot(q - a, d) / dot(d, d), 0.0, 1.0);
      return length(q - a - d * along) - wide * (1.0 - 0.7 * along);
    }

    // Signed distance to the twigs in a top corner; q counts from it, inwards and
    // down.
    static float twigs(float2 q) {
      float d = min(twig(q, float2(-0.03, 0.2), float2(0.2, 0.075), 0.011), twig(q, float2(0.2, 0.075), float2(0.47, 0.035), 0.0075));
      d = min(d, min(twig(q, float2(0.05, 0.155), float2(0.13, 0.27), 0.006), twig(q, float2(0.17, 0.09), float2(0.27, 0.185), 0.0055)));
      d = min(d, min(twig(q, float2(0.27, 0.065), float2(0.38, 0.125), 0.0045), twig(q, float2(0.0, 0.185), float2(0.045, 0.32), 0.0055)));
      d = min(d, min(twig(q, float2(0.095, 0.22), float2(0.075, 0.3), 0.0035), twig(q, float2(0.12, 0.118), float2(0.17, 0.0), 0.005)));
      return min(d, min(twig(q, float2(0.22, 0.138), float2(0.22, 0.215), 0.0032), twig(q, float2(0.33, 0.056), float2(0.4, -0.01), 0.004)));
    }

    kernel void divineFourSeasons(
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
      float uRows = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float3 plain = tap(frame, f0, p);
      float4 off = abs(fract(float4(uPhase) - float4(0.0, 0.25, 0.5, 0.75) + 0.5) - 0.5) * 4.0;
      float4 w = 1.0 - smoothstep(float4(0.2), float4(0.8), off);
      float turn = 6.2831853 * uPhase;

      // The light of the season.
      float grey = luma(plain);
      float3 color = plain * (w.x * float3(1.05, 1.0, 1.03) + w.y * float3(1.1, 1.04, 0.86) + w.z * float3(1.1, 0.93, 0.72) + w.w * float3(0.86, 0.95, 1.1));
      color = mix(float3(grey), color, 1.0 + 0.12 * w.x + 0.18 * w.y - 0.5 * w.w);
      // Green turns to rust in autumn and pales under snow in winter.
      float green = clamp(3.0 * (plain.g - max(plain.r * 0.92, plain.b)), 0.0, 1.0);
      color = mix(color, float3(1.25, 0.72, 0.22) * (0.25 + 0.95 * grey), 0.75 * w.z * green);
      color = mix(color, float3(0.86, 0.92, 1.0) * (0.35 + 0.8 * grey), w.w * (0.22 + 0.5 * green));
      // Summer sun from the top right.
      float2 sun = (p - uSize * float2(0.92, 1.0)) / s;
      color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - float3(1.0, 0.82, 0.42) * 0.55 * w.y * exp(-1.9 * length(sun)));

      // What falls, in three layers from far to near.
      for (int n = 0; n < 3; n++) {
        float l = float(n);
        float cell = (0.2 + 0.075 * l) * s;
        float fallen = uRows * uPhase;
        float2 g = float2(p.x / cell + 0.31 * l, p.y / cell + fallen + 0.47 * l);
        float2 id = floor(g);
        float row = id.y - uRows * floor(id.y / uRows);
        float3 h = hash3(float2(id.x + 23.0 * l, row + 5.0));
        float3 e = hash3(float2(row + 61.0, id.x + 7.0 * l));
        if (h.z > 0.68 * k) continue;
        float sway = turn * floor(uRows * (0.5 + 0.5 * h.x) + 1.0) + 6.2831853 * h.y;
        float2 at = 0.5 + 0.34 * float2(h.x - 0.5, e.x - 0.5) + float2(0.17 * sin(sway), 0.05 * cos(2.0 * sway));
        float2 d = (fract(g) - at) * cell / s;
        float spin = 6.2831853 * e.y + 1.1 * sin(sway + 1.0);
        float2 q = float2(cos(spin) * d.x + sin(spin) * d.y, cos(spin) * d.y - sin(spin) * d.x);
        float fold = 0.35 + 0.65 * abs(cos(sway * 0.5 + 3.0 * e.z));
        float big = 0.75 + 0.3 * l + 0.4 * e.x;
        float soft = 1.0 / s;
        // A petal, notched at its tip.
        float2 a = q / (0.017 * big);
        a.y /= fold;
        float petal = (1.0 - length(a * float2(0.85, 1.15)) - 0.35 * exp(-9.0 * a.y * a.y) * smoothstep(0.55, 1.1, a.x)) * 0.012 * big;
        color = mix(color, mix(float3(1.0, 0.72, 0.82), float3(1.0, 0.93, 0.95), 0.5 + 0.5 * a.x) * (0.8 + 0.2 * fold), w.x * clamp(petal / soft + 0.5, 0.0, 1.0));
        // A mote of light.
        float mote = exp(-dot(d, d) / (0.00005 * big * big)) + 0.3 * exp(-dot(d, d) / (0.0006 * big * big));
        color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - float3(1.0, 0.88, 0.5) * min(0.8 * w.y * mote, 1.0));
        // A leaf, with a rib and a stalk.
        float2 b = q / (0.034 * big);
        b.y /= fold;
        float blade = leaf(b, 0.46) * 0.034 * big * fold;
        float stalk = max(abs(b.y) - 0.035, max(-b.x - 1.45, b.x + 0.9)) * -0.034 * big;
        float3 rust = mix(float3(0.78, 0.17, 0.05), float3(0.98, 0.66, 0.12), e.z) * (0.72 + 0.28 * fold) * (1.0 - 0.3 * exp(-abs(b.y) / 0.05)) * (0.92 + 0.16 * step(0.0, b.y));
        color = mix(color, rust, w.z * clamp(max(blade, stalk) / soft + 0.5, 0.0, 1.0));
        // A snowflake, soft.
        float flake = 1.0 - smoothstep(0.35, 1.0, length(d) / (0.0095 * big));
        color = mix(color, float3(0.97, 0.99, 1.0), 0.92 * w.w * flake);
      }
      // Snow is denser than leaves: two more layers of small flakes.
      for (int n = 0; n < 2; n++) {
        float l = float(n);
        float cell = (0.075 + 0.03 * l) * s;
        float2 g = float2(p.x / cell + 0.4 * sin(turn * 2.0 + l + p.y / (0.5 * s)), p.y / cell + (2.0 + l) * uRows * uPhase);
        float2 id = floor(g);
        float rows = (2.0 + l) * uRows;
        float3 h = hash3(float2(id.x + 90.0 + 11.0 * l, id.y - rows * floor(id.y / rows) + 3.0));
        float r = length(fract(g) - 0.25 - 0.5 * h.xy) * cell / s;
        color = mix(color, float3(0.97, 0.99, 1.0), 0.85 * w.w * step(h.z, 0.8 * k) * (1.0 - smoothstep(0.3, 1.0, r / (0.0042 + 0.0035 * h.x))));
      }

      // The branch: leaves in the cells of three grids, over dark twigs.
      float2 x = p / s;
      float top = uSize.y / s;
      float middle = abs(p.x / uSize.x - 0.5) * 2.0;
      float hang = (0.05 + 0.27 * middle * middle) * smoothstep(0.0, 0.3, k);
      float breeze = 0.006 * sin(turn * 3.0 + 5.0 * x.x);
      // The twigs under the leaves, the same on both sides, with snow on top of
      // them in winter.
      float2 from0 = float2((0.5 * uSize.x - abs(p.x - 0.5 * uSize.x)) / s, top - x.y);
      from0 += 0.02 * (float2(noise(8.0 * x), noise(8.0 * x + 30.0)) - 0.5) + float2(0.0, 0.4 * breeze);
      float rise = smoothstep(0.0, 0.3, k);
      float white = smoothstep(0.35, 1.0, w.w) * (0.004 + 0.008 * noise(26.0 * x));
      color = mix(color, float3(0.95, 0.975, 1.0), step(0.0005, white) * rise * clamp((white - twigs(from0 + float2(0.0, 0.006))) * s + 0.5, 0.0, 1.0));
      color = mix(color, float3(0.24, 0.17, 0.12) * (0.75 + 0.5 * noise(float2(40.0 * x.x, 90.0 * x.y))), rise * clamp(0.5 - twigs(from0) * s, 0.0, 1.0));
      for (int n = 0; n < 3; n++) {
        float l = float(n);
        float cell = 0.062 - 0.006 * l;
        float2 g = float2(0.8 * (x.x + breeze) + 0.6 * x.y, 0.8 * x.y - 0.6 * (x.x + breeze)) / cell + 9.3 * l;
        if (n == 1) g = float2(0.96 * (x.x + breeze) - 0.28 * x.y, 0.96 * x.y + 0.28 * (x.x + breeze)) / cell;
        if (n == 2) g = float2(0.6 * (x.x + breeze) - 0.8 * x.y, 0.6 * x.y + 0.8 * (x.x + breeze)) / cell + 4.1;
        float2 id = floor(g);
        float3 h = hash3(id + 3.0 + 40.0 * l);
        float3 e = hash3(id.yx + 77.0 + 13.0 * l);
        float from = top - x.y + 0.05 * (h.x - 0.5);
        float edge = hang * (0.75 + 0.5 * noise(3.0 * x + 2.0)) - from;
        if (edge < 0.0) continue;
        float2 d = fract(g) - 0.5 - 0.22 * (h.xy - 0.5);
        float spin = 6.2831853 * h.z + 0.25 * sin(turn * 4.0 + 9.0 * h.y);
        float2 q = float2(cos(spin) * d.x + sin(spin) * d.y, cos(spin) * d.y - sin(spin) * d.x);
        float deep = 0.62 + 0.19 * l;
        float soft = 1.0 / (s * cell);
        // Leaves: young in spring, full in summer, turned in autumn, gone in
        // winter, each at a time of its own.
        float grown = clamp(0.55 * w.x + 1.0 * w.y + 1.4 * w.z * step(0.18, e.x) - 1.2 * w.w * (0.4 + e.y), 0.0, 1.0);
        float2 b = q / (0.52 * max(grown, 0.01));
        float blade = leaf(b, 0.42) * 0.52 * grown;
        float3 fresh = mix(float3(0.5, 0.74, 0.24), float3(0.18, 0.47, 0.13), clamp(w.y * 1.3, 0.0, 1.0));
        float3 turned = mix(float3(0.75, 0.13, 0.05), float3(0.97, 0.62, 0.1), e.z);
        float3 skin = mix(fresh, turned, clamp(2.0 * w.z - 0.6 * e.x * w.y, 0.0, 1.0)) * deep * (1.0 - 0.28 * exp(-abs(b.y) / 0.04)) * (0.9 + 0.2 * step(0.0, b.y));
        color = mix(color, skin, step(0.02, grown) * clamp(blade / soft + 0.5, 0.0, 1.0));
        // Blossoms of five petals.
        float bloom = clamp(1.7 * w.x - 0.5 * e.y, 0.0, 1.0) * step(e.z, 0.72);
        float r = length(d) / (0.5 * max(bloom, 0.01));
        float round0 = atan2(d.y, d.x) + 6.2831853 * h.x;
        float rim = 0.68 + 0.27 * abs(cos(2.5 * round0));
        float3 pink = mix(float3(0.99, 0.62, 0.76), float3(1.0, 0.92, 0.95), clamp(1.2 * r, 0.0, 1.0)) * (0.78 + 0.11 * l);
        pink = mix(pink, float3(0.98, 0.8, 0.3), 1.0 - smoothstep(0.12, 0.18, r));
        color = mix(color, pink, step(0.02, bloom) * clamp((rim - r) * 0.5 * bloom / soft + 0.5, 0.0, 1.0));
      }
      target.write(float4(mix(plain, clamp(color, 0.0, 1.0), min(1.6 * k, 1.0)), 1.0), gid);
    }
    """
}
