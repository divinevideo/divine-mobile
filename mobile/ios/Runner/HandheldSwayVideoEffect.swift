import Foundation
import divine_video_player
import pro_video_editor

/// Handheld sway: the picture drifts and rolls slightly, as if filmed by hand,
/// more calmly than the shake.
///
/// Where the picture stands comes from ``HandheldSway``, on the CPU: the
/// kernel moves it by that much, rolls it about its middle and zooms in by
/// just enough that the furthest the sway goes over its loop never shows an
/// edge of the frame.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// it sways), `roll` (0–2: how far it rolls, as a share of the default),
/// `speed` (0.25–2: how fast it drifts, as a share of the default) and
/// `durationUs`, how long its window lasts: the sway repeats over it, so over
/// the whole video it ends where it began and loops without a jump. It moves
/// with the time since the effect started, so it is in the same place in the
/// preview and in the export. `fadeInUs` and `fadeOutUs` fade it in and out,
/// zoom and all; see ``EffectFade``.
final class HandheldSwayVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.handheldSway"

  private let intensity: Double
  private let fade: EffectFade
  private let sway: HandheldSway

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    sway = HandheldSway(
      loopUs: (params[EffectFade.durationParam] as? NSNumber)?.int64Value ?? 0,
      speed: Self.readNumber(params, "speed", fallback: 1, in: 0.25...2),
      roll: Self.readNumber(params, "roll", fallback: 1, in: 0...2))
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in HandheldSwayVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in HandheldSwayVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return sway.at(effectTimeUs).map { $0 * strength } + [0]
      + sway.bound.map { $0 * strength }
  }

  static let function = "divineHandheldSway"

  /// `m` is how far the sway goes over its loop, in pixels, and `lean` the
  /// sine of how far it rolls. Turned by up to `lean` and moved by up to `m`,
  /// a picture zoomed by `zoom` still covers the frame.
  static let source = """
    kernel void divineHandheldSway(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float3 uSway = u[3].xyz;
      float3 uBound = u[4].xyz;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 m = uBound.xy * s;
      float lean = sin(uBound.z);
      float zoom = max(
        1.0 + (2.0 * m.x + (uSize.y + 2.0 * m.y) * lean) / uSize.x,
        1.0 + (2.0 * m.y + (uSize.x + 2.0 * m.x) * lean) / uSize.y);
      float2 c = 0.5 * uSize;
      float2 d = (p - c - uSway.xy * s) / zoom;
      float co = cos(uSway.z);
      float si = sin(uSway.z);
      float2 q = c + float2(co * d.x + si * d.y, co * d.y - si * d.x);
      target.write(float4(tap(frame, f0, q), 1.0), gid);
    }
    """
}

/// How far the handheld sway moves and rolls the picture at each moment of a
/// loop `loopUs` long. Mirrors the Kotlin `HandheldSway` and the Dart one,
/// which the picker tile sways with.
///
/// Each of its three channels, sideways, up and down and the roll, is value
/// noise read along a closed circle: a slow drift and a faster, weaker wobble.
/// The circle's length is how many cells of noise the sway passes in one loop,
/// so it drifts as fast whatever the loop's length and comes back to where it
/// began at the loop's end. Each channel is centred on its average over the
/// loop, so the picture sways around where it stands, and scaled so that its
/// furthest point over the loop is its reach, so it sways as far on a short
/// video as on a long one; ``bound`` holds that. `speed` scales how fast it
/// drifts and `roll` how far it rolls, as shares of the default. A loop of zero
/// or less lasts ``defaultLoopUs``.
struct HandheldSway {
  /// The furthest the picture moves at full intensity: sideways and up or
  /// down, as shares of the frame's shorter side, and the roll, in radians
  /// (2°).
  static let reachX = 0.03
  static let reachY = 0.025
  static let rollRadians = 2 * Double.pi / 180

  /// Cells of noise the drift and the wobble pass each second at the default
  /// speed, and the wobble's share of each channel.
  static let driftCellsPerSecond = 0.6
  static let wobbleCellsPerSecond = 1.8
  static let wobbleShare = 0.3

  /// Where each channel's drift and wobble read the noise, picked so that the
  /// three move about as much for videos of one and a half to six seconds.
  static let offsets: [[Double]] = [
    [61.4, 189.3, 2.1, 79.6],
    [142.4, 121.5, 166.6, 130.0],
    [174.5, 193.6, 172.4, 120.5],
  ]

  /// How many moments of the loop the average and the furthest point are taken
  /// over, and how much ``bound`` is widened to cover the peaks between them.
  static let boundSamples = 256
  static let boundMargin = 1.01

  /// The least a channel is taken to move over the loop, so one that barely
  /// moves is not blown up from nothing.
  static let minimumSpread = 1e-9

  /// The loop of a sway whose window is unknown: the longest video.
  static let defaultLoopUs: Int64 = 6_300_000

  private let loopUs: Int64
  private let speed: Double
  private let scales: [Double]
  private let mean: [Double]
  private let spread: [Double]

  /// The furthest the picture moves sideways and up or down, as shares of the
  /// frame's shorter side, and rolls, in radians, over the loop at full
  /// intensity: the reaches, widened by ``boundMargin``.
  let bound: [Double]

  init(loopUs: Int64, speed: Double, roll: Double) {
    let loopUs = loopUs > 0 ? loopUs : Self.defaultLoopUs
    let scales = [Self.reachX, Self.reachY, Self.rollRadians * roll]
    let samples = (0..<Self.boundSamples).map {
      Self.raw(share: Double($0) / Double(Self.boundSamples), loopUs: loopUs, speed: speed)
    }
    let mean = (0..<3).map { c in
      samples.reduce(0) { $0 + $1[c] } / Double(Self.boundSamples)
    }
    self.loopUs = loopUs
    self.speed = speed
    self.scales = scales
    self.mean = mean
    spread = (0..<3).map { c in
      max(samples.reduce(0) { max($0, abs($1[c] - mean[c])) }, Self.minimumSpread)
    }
    bound = scales.map { Self.boundMargin * $0 }
  }

  /// Where the picture stands `effectTimeUs` after the effect started, at full
  /// intensity: moved to the right and up, as shares of the frame's shorter
  /// side, and rolled anticlockwise, in radians.
  func at(_ effectTimeUs: Int64) -> [Double] {
    let raw = Self.raw(
      share: Double(effectTimeUs) / Double(loopUs), loopUs: loopUs, speed: speed)
    return (0..<3).map { (raw[$0] - mean[$0]) / spread[$0] * scales[$0] }
  }

  /// The three channels `share` of the way through the loop, from -1 to 1.
  private static func raw(share: Double, loopUs: Int64, speed: Double) -> [Double] {
    let angle = 2 * Double.pi * (share - share.rounded(.down))
    let seconds = Double(loopUs) / 1_000_000
    func loop(_ cellsPerSecond: Double, _ x: Double, _ y: Double) -> Double {
      let radius = cellsPerSecond * speed * seconds / (2 * Double.pi)
      return 2 * valueNoise(x + radius * cos(angle), y + radius * sin(angle)) - 1
    }
    return offsets.map { o in
      (loop(driftCellsPerSecond, o[0], o[1])
        + wobbleShare * loop(wobbleCellsPerSecond, o[2], o[3])) / (1 + wobbleShare)
    }
  }

  /// Value noise over ``hash(_:_:)``, eased with the quintic fade.
  private static func valueNoise(_ x: Double, _ y: Double) -> Double {
    let ix = x.rounded(.down)
    let iy = y.rounded(.down)
    let fx = fade(x - ix)
    let fy = fade(y - iy)
    let a = hash(ix, iy)
    let b = hash(ix + 1, iy)
    let c = hash(ix, iy + 1)
    let d = hash(ix + 1, iy + 1)
    let bottom = a + (b - a) * fx
    let top = c + (d - c) * fx
    return bottom + (top - bottom) * fy
  }

  private static func fade(_ t: Double) -> Double { t * t * t * (t * (6 * t - 15) + 10) }

  private static func fract(_ x: Double) -> Double { x - x.rounded(.down) }

  /// Dave Hoskins' "hash without sine", 0 to 1.
  private static func hash(_ x: Double, _ y: Double) -> Double {
    var a = fract(x * 0.1031)
    var b = fract(y * 0.1031)
    var c = fract(x * 0.1031)
    let d = a * (b + 33.33) + b * (c + 33.33) + c * (a + 33.33)
    a += d
    b += d
    c += d
    return fract((a + b) * c)
  }
}
