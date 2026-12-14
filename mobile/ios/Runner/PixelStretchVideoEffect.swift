import Foundation
import divine_video_player
import pro_video_editor

/// Pixel stretch: past a cut line across the picture, one line of its pixels
/// smears in long streaks to the edge of the frame, the classic pixel-drag
/// glitch. Mirrors the Android `PixelStretchVideoEffect`.
///
/// Every pixel past the cut line shows the colour the cut line has in its
/// column (or row, when the streaks run sideways); the pixels before it stay
/// as they are. Unlike the pixel sort, nothing is reordered: the streaks are
/// the cut line's own colours, held all the way to the edge.
///
/// The cut line drifts slowly back and forth, up to 5% of the frame either
/// way from where `reach` puts it, along two sine waves at unrelated paces,
/// 7 s and 3.1 s at the default speed. It moves with the time since the
/// effect started, so it is in the same place in the preview, when seeking
/// and in the export. Over the effect's window the drift blends, along a
/// smoothstep, into the drift one window earlier, which is where it began, so
/// an effect over the whole video loops without a jump; in a window shorter
/// than 3 s it drifts less far, in proportion, so the blend never hurries it.
///
/// The cut line moves smoothly and never jumps, so the effect itself does not
/// flash. What it shows comes from one line of the picture, though, so detail
/// that line drifts over would sweep across the whole streak: each streak
/// shows the line's colours averaged over 2% of the frame either way along
/// the streaks, weighted towards the line. At the fastest drift, stripes of
/// any width under the line then stay within the flash thresholds (the Dart
/// `pixel_stretch_test`); flashing footage still gets the final render's
/// flash check, as for any effect.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the streaks shows over the plain picture), `reach` (0.2–0.8: how
/// much of the frame lies past the cut line before it drifts), `speed` (0–2:
/// how fast it drifts, as a share of the default pace; 0 holds it still) and
/// `direction` (which way the streaks run from the cut line: 0 down, 1 up,
/// 2 right, 3 left, as the pixel sort's ``PixelSortVideoEffect/axis(_:)``).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out, and
/// `durationUs` is the window the drift loops over.
final class PixelStretchVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.pixelStretch"

  /// The window of an effect whose window is not known: the longest video.
  static let defaultLoopUs: Double = 6_300_000

  private let intensity: Double
  private let fade: EffectFade
  private let loopSeconds: Double
  private let reach: Double
  private let speed: Double
  private let direction: [Double]

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    loopSeconds = Self.loopSeconds(params)
    reach = Self.readNumber(params, "reach", fallback: 0.5, in: 0.2...0.8)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...2)
    direction = PixelSortVideoEffect.axis((params["direction"] as? NSNumber)?.intValue ?? 0)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in PixelStretchVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in PixelStretchVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// How long the effect's window lasts, in seconds, from `durationUs`, the
  /// window the drift loops over; ``defaultLoopUs`` when it is not known.
  static func loopSeconds(_ params: [String: Any]) -> Double {
    let durationUs = (params[EffectFade.durationParam] as? NSNumber)?.doubleValue
    if let durationUs, durationUs.isFinite, durationUs > 0 { return durationUs / 1_000_000 }
    return defaultLoopUs / 1_000_000
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0
      ? [intensity, Double(effectTimeUs) / 1_000_000, loopSeconds, reach] + direction + [speed]
      : nil
  }

  static let function = "divinePixelStretch"

  // `extent` is how long the frame is along the streaks, `along` how far the
  // pixel lies along them and `cut` how far the cut line does, in pixels.
  // `pixelStretchDrift` is the two sine waves, from -1 to 1. A streak's colour
  // is a tent of taps along the streaks around the point on the cut line, one
  // pixel apart and reaching 2% of `extent` either way: 39 a side in a
  // 1920-pixel frame. Taps further apart would all land on the same phase of
  // stripes whose width they divide, which would then sweep across the whole
  // streak unaveraged.
  static let source = """
    static float pixelStretchDrift(float t) {
      return 0.65 * sin(t * 0.8975979) + 0.35 * sin(t * 2.0268536);
    }

    kernel void divinePixelStretch(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float uIntensity = u[3].x;
      float uTime = u[3].y;
      float uLoop = u[3].z;
      float uReach = u[3].w;
      float3 uAxis = u[4].xyz;
      float uSpeed = u[4].w;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 own = tap(frame, f, p);
      float extent = abs(dot(f.size, uAxis.xy));
      float along = (dot(p / f.size, uAxis.xy) + uAxis.z) * extent;
      float t = uTime * uSpeed;
      float blend = uLoop > 0.0 ? smoothstep(0.0, uLoop, uTime) : 0.0;
      float wander = mix(pixelStretchDrift(t), pixelStretchDrift(t - uLoop * uSpeed), blend);
      float cut = (1.0 - uReach - 0.05 * clamp(uLoop / 3.0, 0.0, 1.0) * wander) * extent;
      float3 color = own;
      if (along > cut) {
        float2 onCut = p + (cut - along) * uAxis.xy;
        float span = extent * 0.02;
        float count = min(ceil(span), 39.0);
        float2 gap = uAxis.xy * max(1.0, span / 39.0);
        float3 streak = float3(0.0);
        for (int i = 0; i <= 78; i++) {
          float k = float(i) - count;
          if (k > count) break;
          streak += (count + 1.0 - abs(k)) * tap(frame, f, onCut + k * gap);
        }
        color = mix(own, streak / ((count + 1.0) * (count + 1.0)), uIntensity);
      }
      target.write(float4(color, 1.0), gid);
    }
    """
}
