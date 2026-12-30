import CoreImage
import Foundation
import pro_video_editor

/// Divine's own clip transitions, drawn with one fragment shader over the two
/// clips' frames each. pro_video_editor blends them into the export and into
/// the seams the editor preview plays.
///
/// Each is registered under the id the Dart `DivineClipTransition` names. The
/// kernels mirror the Android `DivineClipTransitions`' shaders and the picker's
/// `shaders/transition_*.frag` line for line.
enum DivineClipTransition: String, CaseIterable {
  /// Ink: the incoming clip runs into the picture like ink on wet paper.
  ///
  /// Ink runs out from a drop in the middle and five more around it, each a
  /// little later than the one before. Noise curls its edge and lets wisps run
  /// ahead of it. `inside` is how far behind the edge a pixel lies: close to it
  /// the ink is still thick and dark, further in it clears and the incoming
  /// clip shows.
  case ink = "divine.ink"

  /// Broken glass: the outgoing clip cracks, and its shards fall away from the
  /// incoming one.
  ///
  /// The shards are the cells around seeds scattered over a grid. For the first
  /// fifth cracks run out from where the glass was hit; then the shards come
  /// loose, those by the hit first, and fall back and down, turning and
  /// shrinking as they go. A pixel is drawn from the shard that has fallen
  /// least of those that cover it, which it finds by moving itself back along
  /// each shard's way.
  case glass = "divine.glass"

  /// Water wave: a wave runs out from the middle and leaves the incoming clip
  /// behind it.
  ///
  /// `behind` is how far behind the wave's crest a pixel lies. The picture
  /// turns from one clip into the other as the crest passes, and the ripples
  /// that trail it bend both, darken where they lean away from the light and
  /// glint on their tops. The wave rises from still water and has calmed down
  /// again by the end.
  case wave = "divine.wave"

  /// Smoke: a bank of smoke rolls up over the outgoing clip and thins out over
  /// the incoming one.
  ///
  /// The bank is widest halfway up the frame when the transition is halfway, and
  /// the clips change over inside it, where nothing shows through. Noise that is
  /// bent by noise of its own gives it billows, which turn over as they rise and
  /// are lit from above.
  case smoke = "divine.smoke"

  /// Registers every transition, and compiles its shader ahead of the first
  /// frame.
  static func register() {
    for transition in allCases {
      CustomClipTransitions.register(transition.rawValue) { _ in
        ShaderClipTransition(transition)
      }
      ShaderVideoEffectKernel.prepare(function: transition.function, source: transition.source)
    }
  }

  var function: String {
    switch self {
    case .ink: return "divineTransitionInk"
    case .glass: return "divineTransitionGlass"
    case .wave: return "divineTransitionWave"
    case .smoke: return "divineTransitionSmoke"
    }
  }

  var source: String {
    switch self {
    case .ink: return Self.prelude + Self.inkSource
    case .glass: return Self.prelude + Self.glassSource
    case .wave: return Self.prelude + Self.waveSource
    case .smoke: return Self.prelude + Self.smokeSource
    }
  }

  private static let prelude = """
    static float3 outgoingAt(texture2d<float, access::sample> from, Frame f0, float2 q) {
      return tap(from, f0, q);
    }

    static float3 incomingAt(texture2d<float, access::sample> to, Frame f0, float2 q) {
      return earlierAt(to, f0, clamp(q, float2(0.5), f0.size - 0.5));
    }

    """

  private static let inkSource = """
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

    kernel void divineTransitionInk(
      texture2d<float, access::sample> from [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> to [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uProgress = u[3].x;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 c = 0.5 * uSize;
      float unit = length(c);
      float k = uProgress;
      float2 x = p / s;
      // Ink curls as it spreads.
      float2 curl = float2(noise(2.6 * x + 1.1 * k), noise(2.6 * x + 19.0 - 0.9 * k)) - 0.5;
      curl += 0.45 * (float2(noise(7.0 * x + 3.0 * curl), noise(7.0 * x + 31.0 + 3.0 * curl)) - 0.5);
      float2 d = p - c + 0.3 * s * curl;
      float reached = length(d) / unit;
      // Where the further drops fall, spread by the golden angle, and when.
      for (int i = 1; i < 6; i++) {
        float n = float(i);
        float a = 2.3999632 * n + 0.4;
        float2 at = float2(cos(a), sin(a)) * sqrt(n / 6.0) * 0.9 * c;
        reached = min(reached, 0.06 + 0.055 * n + length(d - at) / unit);
      }
      float ragged = 0.6 * noise(6.0 * x + 4.0 * curl) + 0.28 * noise(17.0 * x + 5.0) + 0.12 * noise(50.0 * x + 9.0);
      // How far inside the ink's edge the pixel lies, as a share of unit.
      float inside = 1.16 * k - reached - 0.3 * max(ragged - 0.22, 0.0) - 0.015;
      float started = min(10.0 * k, 1.0);
      float ending = 1.0 - smoothstep(0.75, 1.0, k);
      float shown = max(smoothstep(-0.006, 0.006, inside) * started, 1.0 - step(k, 0.999));
      float wet = exp(-max(inside, 0.0) / 0.075) * ending;
      float wisp = exp(-max(-inside, 0.0) / 0.05) * smoothstep(0.35, 0.8, ragged) * started * ending;
      float3 ink = mix(float3(0.03, 0.03, 0.11), float3(0.13, 0.07, 0.3), smoothstep(0.02, 0.12, inside));
      float3 before = outgoingAt(from, f0, p);
      before *= mix(float3(1.0), float3(0.2, 0.18, 0.42), 0.75 * wisp);
      float3 after = incomingAt(to, f0, p + 0.02 * s * curl * wet);
      float3 color = mix(before, mix(after, ink, 0.95 * wet), shown);
      target.write(float4(color, 1.0), gid);
    }
    """

  private static let glassSource = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    kernel void divineTransitionGlass(
      texture2d<float, access::sample> from [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> to [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uProgress = u[3].x;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uProgress;
      float cell = max(s / 4.2, max(uSize.x, uSize.y) / 9.0);
      float2 hit = float2(0.46, 0.58) * uSize;
      float span = length(max(hit, uSize - hit));
      float rows = ceil(uSize.y / cell);
      float columns = ceil(uSize.x / cell);
      float3 color = incomingAt(to, f0, p);
      float front = 10.0;
      // Every shard that may hang or fall over the pixel; the one that has fallen
      // least, and so is closest, hides the others.
      for (int j = 0; j < 9; j++) {
        if (float(j) >= rows) break;
        for (int i = 0; i < 9; i++) {
          if (float(i) >= columns) break;
          float2 id = float2(float(i), float(j));
          float3 h = hash3(id + 3.0);
          float2 seed = (id + 0.12 + 0.76 * h.xy) * cell;
          float near = length(seed - hit) / span;
          float t = max(k - 0.2 - 0.27 * near - 0.12 * h.z, 0.0);
          float2 out0 = (seed - hit) / span;
          float2 at = seed + float2(0.5 * out0.x * t, 0.3 * out0.y * t - 4.2 * uSize.y / s * t * t) * s;
          float grow = 1.0 - 2.6 * t;
          if (grow <= 0.02) continue;
          float2 d = (p - at) / grow;
          if (dot(d, d) > 2.6 * cell * cell) continue;
          if (t >= front) continue;
          float turn = 5.0 * (h.x - 0.5) * t;
          float tip = cos(min(4.5 * h.y * t, 1.35));
          float cs = cos(turn);
          float sn = sin(turn);
          float2 q = seed + float2(cs * d.x + sn * d.y, (cs * d.y - sn * d.x) / tip);
          if (t > 0.0 && (q.x < 0.0 || q.y < 0.0 || q.x > uSize.x || q.y > uSize.y)) continue;
          // The shard is what lies closer to its seed than to any other.
          float2 home = floor(q / cell);
          float own = dot(q - seed, q - seed);
          float edge = 10.0 * s;
          bool mine = true;
          for (int n = 0; n < 9; n++) {
            float2 other = home + float2(float(n) - 3.0 * floor(float(n) / 3.0), floor(float(n) / 3.0)) - 1.0;
            if (other.x == id.x && other.y == id.y) continue;
            if (other.x < 0.0 || other.y < 0.0 || other.x >= columns || other.y >= rows) continue;
            float2 o = (other + 0.12 + 0.76 * hash3(other + 3.0).xy) * cell;
            float gap = (dot(q - o, q - o) - own) / (2.0 * length(o - seed));
            if (gap < 0.0) {
              mine = false;
              break;
            }
            edge = min(edge, gap * grow);
          }
          if (!mine) continue;
          front = t;
          // Cracks run out from where it was hit, then the pieces shift apart.
          float cracked = smoothstep(0.0, 0.06, k / 0.2 - length(q - hit) / span);
          float2 bent = 0.012 * s * cracked * (h.yz - 0.5);
          float3 glass = outgoingAt(from, f0, q + bent);
          float glare = 0.5 + 0.5 * sin(9.0 * h.z + 7.0 * t + 2.0 * dot(q - seed, float2(0.8, 0.6)) / cell);
          glass *= 1.0 + cracked * (0.22 * (h.y - 0.5) - 0.12 * (1.0 - tip));
          glass += 0.2 * min(6.0 * t, 1.0) * glare * glare * glare;
          float line = 0.0035 * s;
          glass = mix(glass, float3(0.9, 0.97, 1.0), 0.8 * cracked * (1.0 - smoothstep(0.35 * line, line, edge)));
          glass *= 1.0 - 0.35 * cracked * exp(-abs(edge - 2.0 * line) / line);
          color = glass;
        }
      }
      target.write(float4(color, 1.0), gid);
    }
    """

  private static let waveSource = """
    kernel void divineTransitionWave(
      texture2d<float, access::sample> from [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> to [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uProgress = u[3].x;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 c = 0.5 * uSize;
      float unit = length(c);
      float k = uProgress;
      float2 d = p - c;
      float r = length(d);
      float2 n = d / max(r, 0.001);
      // How far behind the wave's crest the pixel lies, as a share of the way from
      // the middle to a corner.
      float behind = 1.42 * k - 0.14 - r / unit;
      float strength = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.82, 1.0, k));
      float swell = strength * exp(-4.5 * abs(behind)) * (behind > 0.0 ? 1.0 : exp(-14.0 * abs(behind)));
      float phase = 30.0 * behind * unit / (1.15 * s);
      float slope = cos(phase) * swell;
      float2 bent = p - 0.085 * s * slope * n;
      float turned = smoothstep(-0.03, 0.05, behind + 0.012 * slope);
      turned = max(turned, 1.0 - step(k, 0.999));
      float3 before = outgoingAt(from, f0, bent);
      float3 after = incomingAt(to, f0, bent);
      float3 color = mix(before, after, turned * step(0.001, k));
      // Water is darker where it leans away from the light and glints on its
      // crests.
      float light = dot(n, float2(-0.55, 0.83)) * slope;
      color *= 1.0 + 0.4 * light;
      color = mix(color, color * float3(0.78, 0.95, 1.06), 0.7 * swell);
      float glint = pow(clamp(0.5 + 0.5 * sin(phase + 0.9), 0.0, 1.0), 14.0) * swell * (0.45 + 0.55 * clamp(dot(n, float2(-0.55, 0.83)), 0.0, 1.0));
      color += (1.0 - clamp(color, 0.0, 1.0)) * 0.6 * glint;
      target.write(float4(color, 1.0), gid);
    }
    """

  private static let smokeSource = """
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

    // How thick the smoke is at x, billow by billow, 0 to 1.
    static float billows(float2 x) {
      float sum = 0.0;
      float share = 0.5;
      for (int i = 0; i < 5; i++) {
        sum += share * noise(x);
        x = float2(1.62 * x.x + 1.21 * x.y, 1.62 * x.y - 1.21 * x.x) + 5.3;
        share *= 0.52;
      }
      return sum;
    }

    kernel void divineTransitionSmoke(
      texture2d<float, access::sample> from [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> to [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uProgress = u[3].x;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uProgress;
      float2 x = p / s;
      // The billows rise with the bank and turn over.
      float2 y = 2.4 * x - float2(0.0, 2.2 * k);
      float2 bend = float2(billows(y + float2(0.0, 0.7 * k)), billows(y + float2(5.2, 1.3 - 0.6 * k))) - 0.5;
      float thick = billows(y + 0.9 * bend);
      float over = billows(y + 0.9 * bend + float2(-0.13, 0.3));
      // How far below the middle of the bank the pixel lies, in heights.
      float up = p.y / uSize.y + 0.16 * bend.x;
      float below = mix(-0.75, 1.75, k) - up;
      float body = 1.0 - smoothstep(0.16, 0.74, abs(below) + 0.9 * (0.5 - thick));
      float veil = smoothstep(0.0, 0.55, body) * smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.94, 1.0, k));
      float3 smoke = mix(float3(0.5, 0.52, 0.58), float3(0.95, 0.95, 0.96), clamp(0.56 + 1.5 * (thick - over) + 1.1 * (thick - 0.5), 0.0, 1.0));
      // It drags the picture along a little where it is thin.
      float2 pull = 0.05 * s * bend * veil;
      float3 seen = mix(outgoingAt(from, f0, p + pull), incomingAt(to, f0, p + pull), smoothstep(-0.07, 0.07, below + 0.2 * (thick - 0.5)) * step(0.001, k));
      if (k >= 0.999) seen = incomingAt(to, f0, p);
      target.write(float4(mix(seen, smoke, veil), 1.0), gid);
    }
    """
}

/// Draws one ``DivineClipTransition``: its kernel gets how far the transition
/// is, from 0, only the outgoing clip, to 1, only the incoming one. A curve
/// that overshoots stops there.
final class ShaderClipTransition: CustomClipTransitionRenderer {
  private let transition: DivineClipTransition

  init(_ transition: DivineClipTransition) {
    self.transition = transition
  }

  func render(_ frame: CustomClipTransitionFrame) -> CIImage {
    let progress = min(1, max(0, frame.progress))
    let extent = frame.outgoing.extent
    guard !extent.isEmpty, !extent.isInfinite else { return frame.incoming }
    do {
      return try ShaderVideoEffectKernel.apply(
        withExtent: extent,
        inputs: [frame.outgoing, frame.incoming],
        arguments: [
          ShaderVideoEffectKernel.extentKey: CIVector(cgRect: extent),
          ShaderVideoEffectKernel.functionKey: transition.function,
          ShaderVideoEffectKernel.sourceKey: transition.source,
          ShaderVideoEffectKernel.valuesKey: [progress],
          ShaderVideoEffectKernel.texturesKey: [CIVector(cgRect: frame.incoming.extent)],
          ShaderVideoEffectKernel.passesKey: [String](),
          ShaderVideoEffectKernel.passSizesKey: [CIVector](),
        ])
    } catch {
      // Only malformed arguments throw here, and these are always complete.
      return progress < 0.5 ? frame.outgoing : frame.incoming
    }
  }
}
