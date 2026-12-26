import Foundation
import divine_video_player
import pro_video_editor

/// Slow zoom: the picture zooms slowly and smoothly in or out over the
/// effect's window, a Ken Burns move, drifting towards a point if one is set.
/// Unlike the zoom blur it stays sharp, and it never shows an edge of the
/// frame.
///
/// How far it is zoomed and where the middle of what shows lies come from
/// ``SlowZoom``, on the CPU; the kernel only zooms the picture by that much
/// about that point.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// it zooms), `direction` (1 to zoom in, -1 to zoom out), `centerX` and
/// `centerY` (the point it zooms towards, the middle by default) and
/// `durationUs`, how long its window lasts: it zooms once over it. It moves
/// with the time since the effect started, so it is zoomed as far in the
/// preview as in the export at the same moment. `fadeInUs` and `fadeOutUs`
/// fade it in and out, zoom and all; see ``EffectFade``.
/// `centerPath` moves the centre along a followed object; see ``EffectCenter``.
final class SlowZoomVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.slowZoom"

  private let intensity: Double
  private let fade: EffectFade
  private let windowUs: Int64
  private let center: EffectCenter
  private let zoom: SlowZoom

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    windowUs = (params[EffectFade.durationParam] as? NSNumber)?.int64Value ?? 0
    center = EffectCenter.read(params)
    let start = center.at(0)
    zoom = SlowZoom(
      zoomIn: Self.readDirection(params) > 0, centerX: start[0], centerY: start[1])
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in SlowZoomVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in SlowZoomVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return zoom.at(
      progress: SlowZoom.progress(effectTimeUs: effectTimeUs, windowUs: windowUs),
      strength: strength, towards: center.at(effectTimeUs))
  }

  static let function = "divineSlowZoom"

  /// `uFocus` is the middle of what shows, as shares of the width from the
  /// left and of the height from the top.
  static let source = """
    kernel void divineSlowZoom(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uZoom = u[3].x;
      float2 uFocus = u[3].yz;
      float2 p = pixelOf(u, gid, target.get_height());
      float2 c = float2(uFocus.x, 1.0 - uFocus.y) * uSize;
      target.write(float4(tap(frame, f0, c + (p - 0.5 * uSize) / uZoom), 1.0), gid);
    }
    """
}

/// How far the slow zoom has zoomed the picture in, and where the middle of
/// what shows lies, at each moment of its window. Mirrors the Kotlin
/// `SlowZoom` and the Dart one, which the picker tile zooms with.
///
/// Over its window the picture zooms once, smoothly, towards `centerX` and
/// `centerY`, shares of the frame's width from its left edge and of its height
/// from its top edge: a Ken Burns move. It starts and ends without a jolt (the
/// progress is eased with a smoothstep), and it zooms by the same factor in
/// each moment, as a camera's zoom does, so it never seems to speed up as it
/// closes in. The middle of what shows drifts in a straight line from the
/// middle of the frame towards the point, which is pulled in from the edges by
/// just enough that the zoomed picture still covers the frame: since the zoom
/// grows faster than the drift early on, no edge of the frame shows at any
/// moment in between either. Zoomed out (`zoomIn` false) it plays the same
/// move backwards.
struct SlowZoom {
  /// How far the picture is zoomed in at the end of the move at full
  /// strength, beyond its own size: 40%, so 28% at the default intensity.
  static let reach = 0.4

  /// The window of a zoom whose window is unknown: the longest video.
  static let defaultWindowUs: Int64 = 6_300_000

  let zoomIn: Bool
  let centerX: Double
  let centerY: Double

  /// How far through a window `windowUs` long the move is `effectTimeUs` into
  /// it, from 0 to 1; a window of zero or less lasts ``defaultWindowUs``.
  static func progress(effectTimeUs: Int64, windowUs: Int64) -> Double {
    let window = windowUs > 0 ? windowUs : defaultWindowUs
    return min(1, max(0, Double(effectTimeUs) / Double(window)))
  }

  /// How far the picture is zoomed in, 1 or more, and the middle of what
  /// shows, as shares of the frame's width from its left edge and of its
  /// height from its top edge, `progress` of the way through the move at
  /// `strength`, from 0 to 1: how far it zooms grows with it, up to
  /// ``reach``. It zooms towards `point`, its own centre unless a followed
  /// object has moved it.
  func at(progress: Double, strength: Double, towards point: [Double]? = nil) -> [Double] {
    let p = min(1, max(0, progress))
    let eased = p * p * (3 - 2 * p)
    let share = zoomIn ? eased : 1 - eased
    let furthest = 1 + Self.reach * min(1, max(0, strength))
    let half = 0.5 / furthest
    func toward(_ point: Double) -> Double {
      0.5 + share * (min(1 - half, max(half, point)) - 0.5)
    }
    return [pow(furthest, share), toward(point?[0] ?? centerX), toward(point?[1] ?? centerY)]
  }
}
