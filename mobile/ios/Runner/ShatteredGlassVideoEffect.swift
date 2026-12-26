import Foundation
import divine_video_player
import pro_video_editor

/// Shattered glass: the picture breaks into sharp shards around a point of
/// impact, small near it and long further out, each slightly shifted, tilted
/// and zoomed, with a sheen of its own. Each shard's edges catch the light where
/// they face the top left and lie in shadow where they face away, and the glass
/// is crushed white where it was hit.
///
/// The shards are cut from a mesh around the impact: cracks run out from it, 14
/// at the default size, and rings cross them, each ring e^(9.8 / cracks) times
/// further out than the one before, from 0.56 / cracks of the shorter side.
/// Every corner of the mesh lies off its place, round and out, by up to 0.35 of
/// a piece, so the cracks zigzag, and four in five of the pieces between two
/// cracks and two rings are split corner to corner into two triangles. Within
/// the first ring the pieces are wedges meeting at the impact. Each shard turns,
/// zooms and shifts the picture around its own middle, by up to 4 degrees, 2%
/// and 2.5% of the shorter side, all scaled by the strength; a point past an
/// edge is mirrored back in. The cracks are 1/550 of the shorter side wide, 1.2
/// pixels at least, and show fully from half the intensity up.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the shards shift, turn and zoom, and how much their edges show), `centerX`
/// and `centerY` (0–1: where the glass was hit, as shares of the width from the
/// left and of the height from the top; the middle by default), `size` (0.5–2:
/// how large the shards are, as a share of the default; see
/// ``ShatteredGlass/cracks(size:)``) and, for an effect on the beat,
/// `beatsUs`: the beats, in microseconds after the effect's start. On the beat
/// the glass breaks anew on each beat and mends over half a second, like the
/// blur hits; see ``BlurHits`` and
/// ``ShatteredGlass/breakAt(beatsUs:effectTimeUs:)``. `fadeInUs`, `fadeOutUs`
/// and `durationUs` fade its strength in and out; see ``EffectFade``.
/// `centerPath` moves the centre along a followed object; see ``EffectCenter``.
final class ShatteredGlassVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.shatteredGlass"

  private let intensity: Double
  private let fade: EffectFade
  private let center: EffectCenter
  private let cracks: Int
  private let beatsUs: [Int64]?

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    center = EffectCenter.read(params)
    cracks = ShatteredGlass.cracks(size: Self.readNumber(params, "size", fallback: 1, in: 0.5...2))
    beatsUs = BlurHits.beats(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in ShatteredGlassVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in ShatteredGlassVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength =
      BlurHits.strength(intensity: intensity, beatsUs: beatsUs, effectTimeUs: effectTimeUs)
      * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    let seed = ShatteredGlass.breakAt(beatsUs: beatsUs, effectTimeUs: effectTimeUs)
    return [strength] + center.at(effectTimeUs) + [Double(cracks), Double(seed)]
  }

  static let function = "divineShatteredGlass"

  /// `x` is how far round the impact a pixel lies, in cracks, and `y` how far
  /// out, in rings; the piece it lies in is one of the four around the
  /// nearest corner. A triangle repeats its last corner, which then weighs
  /// double in its middle and adds no edge. The hash is Dave Hoskins' "hash
  /// without sine" with 3.33 in place of its 33.33, as the stained glass uses
  /// it. `s` is the frame's shorter side.
  static let source = """
    static float2 hash2(float2 q) {
      float3 r = fract(float3(q.xyx) * float3(0.1031, 0.1030, 0.0973));
      r += dot(r, r.yzx + 3.33);
      return fract((r.xx + r.yz) * r.zy);
    }

    static float2 corner(
      float i, float j, float2 c, float first, float growth, float uCells, float seed
    ) {
      if (i < 0.5) {
        return c;
      }
      float w = j - uCells * floor(j / uCells);
      float2 h = hash2(float2(w, i) + seed);
      float radius = first * exp(growth * (i - 1.0 + 0.7 * (h.x - 0.5)));
      float a = 6.2831853 * (j + 0.7 * (h.y - 0.5)) / uCells;
      return c + radius * float2(cos(a), sin(a));
    }

    static float side(float2 a, float2 b, float2 p) {
      return (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
    }

    static bool inside(float2 a, float2 b, float2 c, float2 p) {
      float area = side(a, b, c);
      if (abs(area) < 0.0001) {
        return false;
      }
      float u = side(a, b, p) * sign(area);
      float v = side(b, c, p) * sign(area);
      float w = side(c, a, p) * sign(area);
      return u >= 0.0 && v >= 0.0 && w >= 0.0;
    }

    static float gapTo(float2 a, float2 b, float2 p) {
      float2 e = b - a;
      float t = clamp(dot(p - a, e) / max(dot(e, e), 0.0001), 0.0, 1.0);
      return length(p - a - e * t);
    }

    kernel void divineShatteredGlass(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float2 uCenter = u[3].yz;
      float uCells = u[3].w;
      float uSeed = u[4].x;
      float2 p = pixelOf(u, gid, target.get_height());
      if (uIntensity <= 0.0) {
        target.write(float4(tap(frame, f0, p), 1.0), gid);
        return;
      }
      float s = min(uSize.x, uSize.y);
      float2 c = float2(uCenter.x, 1.0 - uCenter.y) * uSize;
      float2 d = p - c;
      float r = length(d);
      if (r < 0.001) {
        d = float2(0.001, 0.0);
      }
      float seed = 7.0 * uSeed;
      float first = 0.56 * s / uCells;
      float growth = 9.8 / uCells;
      float x = atan2(d.y, d.x) / 6.2831853 * uCells;
      float y = max(log(max(r, 0.001) / first) / growth + 1.0, 0.0);
      float ci = floor(y + 0.5);
      float cj = floor(x + 0.5);
      bool found = false;
      float2 k0 = p;
      float2 k1 = p;
      float2 k2 = p;
      float2 k3 = p;
      float2 shard = float2(cj, ci);
      for (int a = -1; a <= 0; a++) {
        for (int b = -1; b <= 0; b++) {
          float i = ci + float(a);
          float j = cj + float(b);
          if (!found && i >= 0.0) {
            float2 qa = corner(i, j, c, first, growth, uCells, seed);
            float2 qb = corner(i, j + 1.0, c, first, growth, uCells, seed);
            float2 qc = corner(i + 1.0, j + 1.0, c, first, growth, uCells, seed);
            float2 qd = corner(i + 1.0, j, c, first, growth, uCells, seed);
            float w = j - uCells * floor(j / uCells);
            float cut = hash2(float2(w, i + 31.0) + seed).x;
            float2 id = float2(w, i) + seed;
            bool acOk = i < 0.5 ||
                sign(side(qa, qb, qc)) * sign(side(qa, qc, qd)) > 0.0;
            bool bdOk = i < 0.5 ||
                sign(side(qa, qb, qd)) * sign(side(qb, qc, qd)) > 0.0;
            if (cut < 0.8) {
              if ((cut < 0.4 && acOk) || (cut >= 0.4 && !bdOk)) {
                if (inside(qa, qb, qc, p)) {
                  found = true;
                  k0 = qa;
                  k1 = qb;
                  k2 = qc;
                  k3 = qc;
                  shard = id;
                } else if (inside(qa, qc, qd, p)) {
                  found = true;
                  k0 = qa;
                  k1 = qc;
                  k2 = qd;
                  k3 = qd;
                  shard = id + 0.5;
                }
              } else {
                if (inside(qa, qb, qd, p)) {
                  found = true;
                  k0 = qa;
                  k1 = qb;
                  k2 = qd;
                  k3 = qd;
                  shard = id;
                } else if (inside(qb, qc, qd, p)) {
                  found = true;
                  k0 = qb;
                  k1 = qc;
                  k2 = qd;
                  k3 = qd;
                  shard = id + 0.5;
                }
              }
            } else if (acOk
                ? (inside(qa, qb, qc, p) || inside(qa, qc, qd, p))
                : (inside(qa, qb, qd, p) || inside(qb, qc, qd, p))) {
              found = true;
              k0 = qa;
              k1 = qb;
              k2 = qc;
              k3 = qd;
              shard = id;
            }
          }
        }
      }
      float2 middle = 0.25 * (k0 + k1 + k2 + k3);
      float g0 = gapTo(k0, k1, p);
      float g1 = gapTo(k1, k2, p);
      float g2 = gapTo(k2, k3, p);
      float g3 = gapTo(k3, k0, p);
      float gap = min(min(g0, g1), min(g2, g3));
      float2 from = k3;
      float2 to = k0;
      if (g0 <= gap) {
        from = k0;
        to = k1;
      } else if (g1 <= gap) {
        from = k1;
        to = k2;
      } else if (g2 <= gap) {
        from = k2;
        to = k3;
      }
      if (!found) {
        gap = 0.0;
      }
      float2 along = to - from;
      float2 away = float2(along.y, -along.x) / max(length(along), 0.0001);
      if (dot(away, middle - from) > 0.0) {
        away = -away;
      }
      float facing = dot(away, float2(-0.6, 0.8));
      float2 h = hash2(shard + 41.0);
      float2 l = hash2(shard + 83.0);
      float2 z = hash2(shard + 127.0);
      float tilt = 0.07 * uIntensity * (2.0 * l.x - 1.0);
      float co = cos(tilt);
      float si = sin(tilt);
      float2 e = (p - middle) / (1.0 + 0.04 * uIntensity * (z.x - 0.5));
      float2 q = middle + float2(co * e.x - si * e.y, si * e.x + co * e.y);
      q += 0.025 * s * uIntensity * (2.0 * h - 1.0);
      q = uSize - abs(uSize - abs(q));
      float turn = 6.2831853 * z.y;
      float sheen = clamp(dot(p - middle, float2(cos(turn), sin(turn))) / (0.15 * s), -1.0, 1.0);
      float3 color = tap(frame, f0, q) * (1.0 + uIntensity * (0.14 * (l.y - 0.5) + 0.07 * sheen));
      float show = min(1.0, 2.0 * uIntensity);
      float line = max(0.6, s / 1100.0);
      float core = show * (1.0 - smoothstep(line - 0.5, line + 0.5, gap));
      float lit = smoothstep(-0.3, 0.7, facing);
      float bevel = show * (1.0 - smoothstep(0.0, 0.012 * s, gap));
      color *= 1.0 + 0.15 * bevel * facing;
      color *= 1.0 - 0.55 * core * (1.0 - lit);
      color = mix(color, float3(0.94, 0.97, 1.0), 0.9 * core * lit);
      float crush = show * 0.75 * (1.0 - smoothstep(0.0, 0.03 * s, r));
      color = mix(color, float3(0.94, 0.97, 1.0), crush);
      target.write(float4(clamp(color, 0.0, 1.0), 1.0), gid);
    }
    """
}

/// How shattered glass breaks. Mirrors the Kotlin `ShatteredGlass` and the
/// Dart `shatteredGlassCells`.
enum ShatteredGlass {
  /// How many cracks run out from the impact at the default size.
  static let defaultCracks = 14

  /// How many cracks run out from the impact at `size`: fewer as it grows, 7
  /// to 28.
  static func cracks(size: Double) -> Int {
    min(28, max(7, Int((Double(defaultCracks) / size).rounded())))
  }

  /// Which break shows `effectTimeUs` after the effect started, each drawing
  /// its own shards: 0 all through, or on the beat the number of the last
  /// beat at or before it, from 0.
  static func breakAt(beatsUs: [Int64]?, effectTimeUs: Int64) -> Int {
    guard let beatsUs else { return 0 }
    return max(0, beatsUs.lastIndex(where: { $0 <= effectTimeUs }) ?? 0)
  }
}
