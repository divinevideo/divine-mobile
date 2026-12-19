import Foundation
import divine_video_player
import pro_video_editor

/// The fisheye and the pinch: the middle of the picture bulges out, as through
/// a wide-angle lens, or is pulled in, the fisheye turned the other way round,
/// while the corners stay where they are.
///
/// Both follow Core Image's `CIBumpDistortion` around the centre, the middle
/// unless the user moves it, with the radius at half the frame's diagonal at
/// the fisheye's default size, so the whole picture bulges and the corners
/// stay put, and at a quarter of it at the pinch's, so it pulls the middle in
/// without reading past the edges. That filter's mapping, measured to within
/// 0.002 px either way round, is
///
///     source = centre + offset * (1 - scale * (1 - smoothstep(0, 1, t)))
///
/// with t the distance from the centre over the radius. The fisheye's scale
/// is positive, so every pixel samples closer to the centre; the pinch's is
/// negative, so every pixel samples further out, and where that lies past the
/// frame's edge the picture is mirrored back in. The filter itself cannot
/// draw the pinch: it reads past the part of a mirrored picture it asks Core
/// Image for. So the kernel draws the mapping itself, line for line the
/// Android `FisheyeVideoEffect`'s shader and the picker tile's
/// `shaders/fisheye.frag`.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the middle bulges out or is pulled in), `centerX` and `centerY` (0–1: where
/// the bulge sits, as shares of the width from the left and of the height from
/// the top; the middle by default) and `size` (0.3–1.5: the radius, as a share
/// of half the diagonal). `fadeInUs`, `fadeOutUs` and `durationUs` swell the
/// bulge from flat at the start of the effect's window and flatten it back at
/// its end; see ``EffectFade``.
/// `centerPath` moves the centre along a followed object; see ``EffectCenter``.
final class FisheyeVideoEffect: ShaderVideoEffect {
  /// The ids the Dart `CustomVideoEffect` names.
  static let id = "divine.fisheye"
  static let pinchId = "divine.pinch"

  /// The bump scale at intensity 1; 1 would pinch the centre to a point.
  private static let maxScale = 0.8
  /// The pinch's radius, as a share of half the diagonal, when the user set
  /// none: about half the shorter side of a portrait or landscape frame.
  private static let defaultPinchSize = 0.5

  private let scale: Double
  private let center: EffectCenter
  private let radius: Double
  private let fade: EffectFade

  init(pinch: Bool = false, params: [String: Any]) {
    scale = (pinch ? -Self.maxScale : Self.maxScale) * Self.readIntensity(params)
    center = EffectCenter.read(params)
    radius = Self.readNumber(
      params, "size", fallback: pinch ? Self.defaultPinchSize : 1, in: 0.3...1.5)
    fade = EffectFade.read(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the fisheye and the pinch for exports and for the editor
  /// preview, and compiles their shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in FisheyeVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in FisheyeVideoEffect(params: params) }
    CustomVideoEffects.register(pinchId) { params in
      FisheyeVideoEffect(pinch: true, params: params)
    }
    VideoFrameEffects.register(pinchId) { params in
      FisheyeVideoEffect(pinch: true, params: params)
    }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let scale = self.scale * fade.at(effectTimeUs)
    guard scale != 0 else { return nil }
    // The kernel counts y up from the bottom, the param down from the top.
    let center = self.center.at(effectTimeUs)
    return [scale, center[0], 1 - center[1], radius]
  }

  static let function = "divineFisheye"

  /// A point past an edge, which only the pinch reads, is mirrored back in.
  static let source = """
    kernel void divineFisheye(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uScale = u[3].x;
      float2 uCenter = u[3].yz;
      float uRadius = u[3].w;
      float2 center = uCenter * uSize;
      float2 offset = pixelOf(u, gid, target.get_height()) - center;
      float t = length(offset) / (uRadius * length(0.5 * uSize));
      float pull = 1.0 - uScale * (1.0 - smoothstep(0.0, 1.0, t));
      float2 q = center + offset * pull;
      q = uSize - abs(uSize - abs(q));
      target.write(float4(tap(frame, f0, q), 1.0), gid);
    }
    """
}
