import Foundation
import divine_video_player
import pro_video_editor

/// Pixel sort: the bright parts of the picture are sorted by brightness along
/// its columns or rows, so they run into long streaks from dark to bright.
/// Mirrors the Android `PixelSortVideoEffect`.
///
/// Each column, or each row, is cut into segments, each starting at its own
/// place and about a quarter of the frame long, so the streaks do not line
/// up. A segment is read at ``slots`` points along its length, and the points
/// at least as bright as a threshold trade places among themselves, sorted
/// from the darkest to the brightest, while the darker ones stay where they
/// are. A bright pixel then shows the sorted colours at its place, blended
/// between the two nearest points, and a darker one stays as it is. A true
/// sort of every pixel is too much work for one pass of a GPU; the points
/// sort the same way in the preview and the export, so both match.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the sorted picture shows over the plain one), `sensitivity` (0–1:
/// how bright a pixel must be to be sorted; 0.5 by default, higher sorts
/// darker ones too), `length` (0.3–2: how long the segments are, as a share
/// of the default quarter of the frame) and `direction` (which way the
/// streaks run from dark to bright: 0 down, 1 up, 2 right, 3 left; see
/// ``axis(_:)``). `fadeInUs`, `fadeOutUs` and `durationUs` fade the streaks in
/// and out; see ``EffectFade``.
final class PixelSortVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.pixelSort"

  /// How many points of each segment are sorted.
  static let slots = 32

  private let intensity: Double
  private let fade: EffectFade
  private let threshold: Double
  private let length: Double
  private let direction: [Double]

  /// Each streak is one pixel of the frame wide, finer than a pixel of a
  /// smaller picture, which would show other streaks.
  override var drawsSmaller: Bool { false }

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    threshold = Self.threshold(Self.readNumber(params, "sensitivity", fallback: 0.5, in: 0...1))
    length = Self.readNumber(params, "length", fallback: 1, in: 0.3...2)
    direction = Self.axis((params["direction"] as? NSNumber)?.intValue ?? 0)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in PixelSortVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in PixelSortVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// The luma a pixel needs to be sorted at `sensitivity`: 0.5 by default,
  /// down to 0.2 at the highest and up to 0.8 at the lowest.
  static func threshold(_ sensitivity: Double) -> Double { 0.8 - 0.6 * sensitivity }

  /// How far a point lies along the streaks, as a share of the frame from the
  /// edge they start at, as `dot(uv, axis.xy) + axis.z` for a point uv in
  /// shares of the frame with y up: for `direction` 0 from the top down, 1
  /// from the bottom up, 2 from the left to the right, 3 from the right to
  /// the left. `axis.xy` is also the way along the streaks, in pixels.
  static func axis(_ direction: Int) -> [Double] {
    switch direction {
    case 1: return [0, 1, 0]
    case 2: return [1, 0, 0]
    case 3: return [-1, 0, 1]
    default: return [0, -1, 1]
    }
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, threshold, length, 0] + direction : nil
  }

  static let function = "divinePixelSort"

  // `t` is how far along the streaks the pixel lies, in pixels; a line is a
  // column or row of a 1080p frame, and its hashes move and stretch its
  // segments. `u` is where the pixel lies among the segment's points, `q` how
  // many bright points lie before it, and `r` which of the sorted bright
  // points it shows. A point's rank is how many bright points are darker, or
  // as bright and before it.
  static let source = """
    static float pixelSortHash(float n) {
      n = fract(n * 0.1031);
      n *= n + 33.33;
      n *= n + n;
      return fract(n);
    }

    kernel void divinePixelSort(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float intensity = u[3].x;
      float threshold = u[3].y;
      float lengthShare = u[3].z;
      float3 axis = u[4].xyz;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 weights = float3(0.299, 0.587, 0.114);
      float extent = abs(dot(f.size, axis.xy));
      float t = (dot(p / f.size, axis.xy) + axis.z) * extent;
      float line = floor(abs(dot(p, axis.yx)) * 1080.0 / min(f.size.x, f.size.y));
      float len = lengthShare * 0.25 * extent * (0.6 + 0.8 * pixelSortHash(line + 517.5));
      float offset = pixelSortHash(line + 0.5) * len;
      float start = floor((t + offset) / len) * len - offset;
      float slot = (t - start) / len * 32.0;

      float3 c[32];
      float y[32];
      float bright[32];
      float count = 0.0;
      float q = 0.0;
      for (int m = 0; m < 32; m++) {
        float at = start + (float(m) + 0.5) * len / 32.0;
        c[m] = tap(frame, f, p + (at - t) * axis.xy);
        y[m] = dot(c[m], weights);
        bright[m] = at >= 0.0 && at < extent && y[m] >= threshold ? 1.0 : 0.0;
        count += bright[m];
        q += bright[m] * clamp(slot - float(m), 0.0, 1.0);
      }

      float3 own = tap(frame, f, p);
      float3 sorted = own;
      if (count > 0.0 && dot(own, weights) >= threshold) {
        float r = clamp(q - 0.5, 0.0, count - 1.0);
        float r0 = floor(r);
        float r1 = min(r0 + 1.0, count - 1.0);
        float3 c0 = own;
        float3 c1 = own;
        for (int j = 0; j < 32; j++) {
          if (bright[j] > 0.5) {
            float rank = 0.0;
            for (int k = 0; k < 32; k++) {
              rank += bright[k] * (y[k] < y[j] || (y[k] == y[j] && k < j) ? 1.0 : 0.0);
            }
            if (rank == r0) c0 = c[j];
            if (rank == r1) c1 = c[j];
          }
        }
        sorted = mix(c0, c1, r - r0);
      }
      target.write(float4(mix(own, sorted, intensity), 1.0), gid);
    }
    """
}
