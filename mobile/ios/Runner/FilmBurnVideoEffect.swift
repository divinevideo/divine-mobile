import CoreImage
import Foundation
import divine_video_player
import pro_video_editor

/// Film burn: glowing holes open in the picture and eat through it, as film
/// stuck in a projector's gate melts from the heat of the lamp.
///
/// Three spots catch one after another, a third of the way apart, and from
/// three tenths of the way in the frame's edges catch too, in patches that burn
/// inward. Each hole grows from nothing when it catches to its widest at the
/// window's end, its front made ragged by noise that drifts slowly, so the
/// holes seem to bubble as they spread. Through a hole shows the lamp,
/// white-hot and yellower near the front; along the front glows a hot orange
/// rim, and beyond it the picture scorches brown.
///
/// The holes grow over the window and shrink only as the effect fades out or
/// follows the sound, which pulses at most twice a second, and the drift is
/// far slower than three changes a second: it does not flash (see the Dart
/// `isFlashingCustomVideoEffect`).
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// far the holes reach by the window's end), `seed` (where the spots catch: 0
/// for the default arrangement, another number for another) and `durationUs`
/// (how long its window lasts, which the holes take to grow; three seconds
/// without it). `fadeInUs` and `fadeOutUs` fade its strength in and out.
final class FilmBurnVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.filmBurn"

  /// How long the holes take to grow without a window length.
  static let defaultWindowUs: Int64 = 3_000_000

  /// How many arrangements of the spots the seed picks from.
  static let arrangements: Int64 = 256

  private let intensity: Double
  private let fade: EffectFade
  private let seed: Double
  private let windowUs: Int64

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    seed = Self.readSeed(params)
    windowUs = Self.readWindow(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in FilmBurnVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in FilmBurnVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// The arrangement `seed` picks, 0 to ``arrangements`` - 1, kept small so
  /// the kernel's hash stays exact.
  static func readSeed(_ params: [String: Any]) -> Double {
    let seed = (params["seed"] as? NSNumber)?.int64Value ?? 0
    return Double(((seed % arrangements) + arrangements) % arrangements)
  }

  /// How long the window lasts, from `durationUs`, or ``defaultWindowUs``.
  static func readWindow(_ params: [String: Any]) -> Int64 {
    guard let window = (params["durationUs"] as? NSNumber)?.int64Value, window > 0 else {
      return defaultWindowUs
    }
    return window
  }

  /// How far the holes have grown `effectTimeUs` into a window of
  /// `windowUs`, 0 to 1.
  static func progress(effectTimeUs: Int64, windowUs: Int64) -> Double {
    min(1, max(0, Double(effectTimeUs) / Double(max(1, windowUs))))
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    let progress = Self.progress(effectTimeUs: effectTimeUs, windowUs: windowUs)
    return [intensity, progress, Double(max(0, effectTimeUs)) / 1_000_000, seed]
  }

  static let function = "divineFilmBurn"

  /// Lengths are in shares of the frame's shorter side `s`; `q` is the pixel
  /// there, `size` the frame's size. `w` warps the holes' shapes with slow
  /// noise. Each spot's `grow` runs from 0 when it catches to 1 at the
  /// window's end, and `alive` keeps a spot that has not caught from glowing.
  /// `d0` is how far outside the nearest front the pixel lies, negative inside
  /// a hole.
  static let source = """
    static float hash(float2 q) {
      float3 r = fract(float3(q.xyx) * 0.1031);
      r += dot(r, r.yzx + 3.33);
      return fract((r.x + r.y) * r.z);
    }

    static float rowOf(float y) {
      return y - 256.0 * floor(y / 256.0);
    }

    static float noise(float2 q) {
      float2 i = floor(q);
      float2 f = q - i;
      f = f * f * (3.0 - 2.0 * f);
      float y0 = rowOf(i.y);
      float y1 = rowOf(i.y + 1.0);
      float bottom = mix(hash(float2(i.x, y0)), hash(float2(i.x + 1.0, y0)), f.x);
      float top = mix(hash(float2(i.x, y1)), hash(float2(i.x + 1.0, y1)), f.x);
      return mix(bottom, top, f.y);
    }

    static float fbm(float2 q) {
      return 0.5 * noise(q) + 0.3 * noise(2.03 * q + 17.0) + 0.2 * noise(4.01 * q + 41.0);
    }

    kernel void divineFilmBurn(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uProgress = u[3].y;
      float uTime = u[3].z;
      float uSeed = u[3].w;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 color = tap(frame, f, p);
      if (uIntensity <= 0.0) {
        target.write(float4(color, 1.0), gid);
        return;
      }
      float s = min(uSize.x, uSize.y);
      float2 size = uSize / s;
      float2 q = p / s;
      float2 o = uSeed * float2(0.37, 0.61);
      float drift = 0.2 * uTime;
      float2 w = float2(fbm(3.0 * q + o + float2(0.0, drift)), fbm(3.0 * q + o + float2(5.2, 1.3 - drift))) - 0.5;
      float2 r = q + 0.12 * w;
      float rough = noise(14.0 * q + o + float2(drift, 0.0)) - 0.5;
      float reach = 0.45 * uIntensity;
      float d0 = 1000.0;
      float glow = 0.0;
      float scorch = 0.0;
      for (int k = 0; k < 3; k++) {
        float n = float(k);
        float2 c = 0.15 + (size - 0.3) * float2(hash(float2(n + 1.0, uSeed + 3.0)), hash(float2(n + 7.0, uSeed + 11.0)));
        float start = n / 3.0;
        float grow = clamp((uProgress - start) / (1.0 - start), 0.0, 1.0);
        float radius = reach * (1.0 - 0.25 * n) * grow * (3.0 - 2.0 * grow) * grow;
        float alive = smoothstep(0.0, 0.03, radius);
        float d = length(r - c) - radius + 0.035 * rough * alive;
        d0 = min(d0, d);
        glow = max(glow, alive * (1.0 - smoothstep(0.0, 0.06, d)));
        scorch = max(scorch, alive * (1.0 - smoothstep(0.0, 0.16, d)));
      }
      float edgeGrow = clamp((uProgress - 0.3) / 0.7, 0.0, 1.0);
      float tongue = smoothstep(0.52, 0.64, fbm(1.3 * r + o + 9.0));
      float edgeReach = 0.6 * reach * edgeGrow * tongue;
      float edgeAlive = smoothstep(0.0, 0.02, edgeReach);
      float2 inside = min(r, size - r);
      float e = min(inside.x, inside.y) - edgeReach + 0.03 * rough * edgeAlive + 0.1 * (1.0 - edgeAlive);
      d0 = min(d0, e);
      glow = max(glow, edgeAlive * (1.0 - smoothstep(0.0, 0.06, e)));
      scorch = max(scorch, edgeAlive * (1.0 - smoothstep(0.0, 0.16, e)));
      float3 burnt = color * mix(float3(1.0), float3(0.45, 0.28, 0.16), 0.85 * scorch);
      burnt += glow * glow * float3(1.2, 0.5, 0.1);
      float3 lamp = mix(float3(1.0, 0.72, 0.3), float3(1.0, 0.97, 0.9), smoothstep(0.0, 0.08, -d0));
      float hole = 1.0 - smoothstep(-0.01, 0.0, d0);
      target.write(float4(clamp(mix(burnt, lamp, hole), 0.0, 1.0), 1.0), gid);
    }
    """
}
