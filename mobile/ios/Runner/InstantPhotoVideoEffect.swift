import Foundation
import divine_video_player
import pro_video_editor

/// Instant photo: the picture as an instant photo that is still developing. It
/// sits in a white paper frame, wider at the bottom, and comes up out of a pale
/// grey-green haze, first in grey and then in the film's faded colours, a
/// little sooner in some patches than in others.
///
/// The frame, the haze and the shade along the photo's edge scale with the
/// shorter side. The photo is the whole picture, scaled up just enough to fill
/// the opening, so nothing stretches. Once it has developed it stands still.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// faded the film is; below the default the frame shrinks and the haze thins as
/// well) and `developUs` (0–5 s: how long the photo takes to develop; 0 shows
/// it finished). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in
/// and out.
final class InstantPhotoVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.instantPhoto"

  private let intensity: Double
  private let fade: EffectFade
  private let development: InstantPhotoDevelopment

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    development = InstantPhotoDevelopment(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in InstantPhotoVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in InstantPhotoVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity, development.at(effectTimeUs)] : nil
  }

  static let function = "divineInstantPhoto"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `InstantPhotoVideoEffect`'s shader line for line.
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

    kernel void divineInstantPhoto(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uDeveloped = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      // The frame is whole from the default intensity on; beyond it the film
      // only gets more faded.
      float k = min(1.45 * uIntensity, 1.0);
      float2 low = float2(0.055, 0.21) * s * k;
      float2 high = uSize - float2(0.055, 0.06) * s * k;
      float2 middle = 0.5 * (low + high);
      float2 extent = 0.5 * (high - low);
      float zoom = 0.5 * min(uSize.x / extent.x, uSize.y / extent.y);
      float3 photo = tap(frame, f0, 0.5 * uSize + (p - middle) * zoom);
      float level = dot(photo, float3(0.299, 0.587, 0.114));
      float3 film = mix(float3(level), photo, 0.8) * 0.84 + 0.09;
      film += mix(float3(-0.015, 0.02, 0.035), float3(0.05, 0.025, -0.05), level);
      float2 v = float2(0.8 * p.x + 0.6 * p.y, 0.8 * p.y - 0.6 * p.x) / s;
      float blotch = 0.6 * noise(5.0 * v + 3.0) + 0.28 * noise(11.0 * v.yx) + 0.12 * noise(25.0 * v);
      float ready = smoothstep(0.0, 1.0, clamp(1.35 * uDeveloped - 0.35 * blotch, 0.0, 1.0));
      float3 milk = float3(0.56, 0.61, 0.6);
      float3 developed = mix(float3(level * 0.84 + 0.09), film, ready);
      float corner = 0.012 * s * k;
      float2 q = abs(p - middle) - extent + corner;
      float d = length(max(q, float2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
      photo = mix(photo, mix(milk, mix(photo, developed, uIntensity), ready), k);
      photo *= 1.0 - 0.3 * k * exp(min(d, 0.0) / (0.01 * s));
      float fiber = noise(p / (0.006 * s)) - 0.5;
      float3 paper = float3(0.955, 0.945, 0.92) * (1.0 + 0.025 * fiber);
      paper *= 1.0 - 0.16 * exp(-max(d, 0.0) / (0.006 * s));
      target.write(float4(mix(paper, photo, clamp(0.5 - d, 0.0, 1.0)), 1.0), gid);
    }
    """
}

/// How far an instant photo has developed at a moment of its window: evenly
/// from 0 to 1 over its `developUs`, or over ``share`` of its `durationUs`
/// when the window is too short for that, so the finished photo always shows.
/// The frost's ice grows the same way.
/// Mirrors the Kotlin `InstantPhotoDevelopment`.
struct InstantPhotoDevelopment {
  /// The most of its window a photo may take to develop.
  static let share = 0.8

  private let timeUs: Double

  init(_ params: [String: Any]) {
    let developUs = ShaderVideoEffect.readNumber(
      params, "developUs", fallback: 2_000_000, in: 0...5_000_000)
    let window = (params[EffectFade.durationParam] as? NSNumber)?.doubleValue ?? 0
    timeUs =
      window.isFinite && window > 0 ? min(developUs, window * Self.share) : developUs
  }

  /// How far the photo has developed `effectTimeUs` after its window started.
  func at(_ effectTimeUs: Int64) -> Double {
    timeUs <= 0 ? 1 : min(1, max(0, Double(effectTimeUs) / timeUs))
  }
}
