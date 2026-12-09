import CoreImage
import Foundation
import Metal
import divine_video_player
import pro_video_editor

/// The echo trail (#9708): moving subjects leave fading copies of where they
/// were 100 ms, 200 ms, ... ago, or that times the spacing set, as many as the
/// intensity asks for.
///
/// Every copy is an earlier source frame of the same clip, which
/// pro_video_editor hands over, so the export looks the same however the clip
/// was played or seeked before. Mirrors the Android `EchoVideoEffect`.
///
/// The editor preview draws the same blend through divine_video_player,
/// whose earlier frames come from what the player showed while playing, in
/// one Metal kernel (``encode(_:on:)``) rather than Core Image filters, so the
/// echo does not keep the effects drawn with it off Metal as well.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: more
/// and stronger copies) and `spacing` (0.4–3: how far apart in time the copies
/// lie, as a share of the default tenth of a second). Each copy lightens the
/// frame, so the subject stays solid where the copies overlap it. `fadeInUs`,
/// `fadeOutUs` and `durationUs` fade the copies in and out at the ends of the
/// effect's window; see ``EffectFade``.
final class EchoVideoEffect: CustomVideoEffectRenderer, MetalVideoFrameEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.echo"

  private static let defaultIntensity = 0.7
  private static let spacingUs: Int64 = 100_000
  // Matches Android, where the frame and its copies share eight texture units.
  private static let maxCopies = 7

  let historyOffsetsUs: [Int64]

  // The copies fade anyway; Android keeps them at half size, so do the same.
  let historyScale = 0.5

  /// The weight of each copy, newest first: stronger copies, fading slower.
  private let weights: [CGFloat]

  /// How much of the copies' weight shows at each moment of the window.
  private let fade: EffectFade

  init(params: [String: Any]) {
    let intensity = min(
      1, max(0, (params["intensity"] as? NSNumber)?.doubleValue ?? Self.defaultIntensity))
    let copies = min(Self.maxCopies, max(1, Int((1 + 6 * intensity).rounded())))
    let spacing = ShaderVideoEffect.readNumber(params, "spacing", fallback: 1, in: 0.4...3)
    historyOffsetsUs = (1...copies).map { k in
      Int64((Double(Int64(k) * Self.spacingUs) * spacing).rounded())
    }
    weights = (0..<copies).map { k in
      CGFloat((0.25 + 0.55 * intensity) * pow(0.55 + 0.25 * intensity, Double(k)))
    }
    fade = EffectFade.read(params)
  }

  /// Registers the effect for exports and for the editor preview.
  static func register() {
    CustomVideoEffects.register(id) { params in EchoVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in EchoVideoEffect(params: params) }
  }

  func render(_ frame: CustomVideoEffectFrame) -> CIImage {
    blend(frame.image, frame.history, effectTimeUs: frame.effectTimeUs)
  }

  func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
    -> CIImage
  {
    blend(image, history, effectTimeUs: effectTimeUs)
  }

  /// Oldest copy first: each pixel moves by its weight towards the brighter
  /// of itself and the copy, `mix(color, max(color, copy), weight)`.
  private func blend(_ image: CIImage, _ history: [CIImage?], effectTimeUs: Int64) -> CIImage {
    let shown = CGFloat(fade.at(effectTimeUs))
    var color = image
    for (k, copy) in history.enumerated().reversed() {
      guard let copy else { continue }
      let weight = weights[k] * shown
      // Faded out, the copy leaves the picture as it is.
      guard weight > 0 else { continue }
      let brighter = copy.applyingFilter(
        "CILightenBlendMode", parameters: [kCIInputBackgroundImageKey: color])
      color = mix(color, brighter, weight)
    }
    return color
  }

  /// The copies are blended at the same points of every frame, so the
  /// preview may draw them at the size the video shows at.
  let drawsSmaller = true

  /// The same blend in one Metal pass, for the editor preview.
  func encode(_ frame: MetalVideoFrame, on commandBuffer: MTLCommandBuffer) throws -> Bool {
    let shown = fade.at(frame.effectTimeUs)
    var settings = [Double](repeating: 0, count: Self.maxCopies)
    var earlier: [MTLTexture] = []
    for k in 0..<Self.maxCopies {
      if k < frame.history.count, let copy = frame.history[k] {
        settings[k] = Double(weights[k]) * shown
        earlier.append(copy)
      } else {
        earlier.append(frame.source)
      }
    }
    guard settings.contains(where: { $0 > 0 }) else { return false }
    let extent = CGRect(origin: .zero, size: frame.size)
    try ShaderVideoEffectKernel.encode(
      function: Self.function, code: Self.source, settings: settings,
      extent: extent, outputOrigin: .zero, inputRegion: extent,
      pixelScale: ShaderVideoEffectKernel.pixelScale(of: frame),
      source: frame.source, target: frame.target, extras: earlier, passes: [],
      passTexture: { _, _ in throw ShaderVideoEffectKernel.Failure.noTexture },
      on: commandBuffer)
    return true
  }

  static let function = "divineEchoPreview"

  /// Oldest copy first, as ``blend(_:_:effectTimeUs:)`` mixes them.
  static let source = """
    kernel void divineEchoPreview(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> e0 [[texture(2)]],
      texture2d<float, access::sample> e1 [[texture(3)]],
      texture2d<float, access::sample> e2 [[texture(4)]],
      texture2d<float, access::sample> e3 [[texture(5)]],
      texture2d<float, access::sample> e4 [[texture(6)]],
      texture2d<float, access::sample> e5 [[texture(7)]],
      texture2d<float, access::sample> e6 [[texture(8)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 p = pixelOf(u, gid, target.get_height());
      float3 c = tap(frame, f, p);
      float4 a = u[3];
      float4 b = u[4];
      if (b.z > 0.0) c = mix(c, max(c, earlierAt(e6, f, p)), b.z);
      if (b.y > 0.0) c = mix(c, max(c, earlierAt(e5, f, p)), b.y);
      if (b.x > 0.0) c = mix(c, max(c, earlierAt(e4, f, p)), b.x);
      if (a.w > 0.0) c = mix(c, max(c, earlierAt(e3, f, p)), a.w);
      if (a.z > 0.0) c = mix(c, max(c, earlierAt(e2, f, p)), a.z);
      if (a.y > 0.0) c = mix(c, max(c, earlierAt(e1, f, p)), a.y);
      if (a.x > 0.0) c = mix(c, max(c, earlierAt(e0, f, p)), a.x);
      target.write(float4(c, 1.0), gid);
    }
    """

  /// `from` moved by `amount` towards `to`, both opaque.
  private func mix(_ from: CIImage, _ to: CIImage, _ amount: CGFloat) -> CIImage {
    from.applyingFilter(
      "CIDissolveTransition",
      parameters: [kCIInputTargetImageKey: to, kCIInputTimeKey: amount])
  }
}
