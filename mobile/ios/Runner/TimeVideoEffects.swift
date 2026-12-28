import CoreImage
import Foundation
import divine_video_player
import pro_video_editor

/// The Time effects besides the echo trail, and the datamosh listed with the
/// glitches: each builds the picture from earlier source frames of the same
/// clip as well as the current one, so all but the time mirror, which mirrors a
/// still picture too, only show where something moves.
/// Mirrors the Android `TimeVideoEffects`.
///
/// The earlier frames come as ``EchoVideoEffect``'s do: pro_video_editor hands
/// them to the export, and divine_video_player to the editor preview. They lie
/// whole frames back, ``frameOffsetUs(_:)``, so effects that ask for the same
/// moment share it, and the export decodes each moment once.
enum TimeVideoEffects {
  /// Registers every Time effect for exports and for the editor preview, and
  /// compiles the shaders of new effects ahead of their first frame.
  static func register() {
    register(TimeSplitVideoEffect.id) { TimeSplitVideoEffect(params: $0) }
    register(TimeMirrorVideoEffect.id) { TimeMirrorVideoEffect(params: $0) }
    register(LenticularVideoEffect.id) { LenticularVideoEffect(params: $0) }
    register(LongExposureVideoEffect.id) { LongExposureVideoEffect(params: $0) }
    register(MotionOnlyVideoEffect.id) { MotionOnlyVideoEffect(params: $0) }
    register(StutterVideoEffect.id) { StutterVideoEffect(params: $0) }
    register(TimeWarpVideoEffect.id) { TimeWarpVideoEffect(params: $0) }
    register(CloneTrailVideoEffect.id) { CloneTrailVideoEffect(params: $0) }
    register(TapeRewindVideoEffect.id) { TapeRewindVideoEffect(params: $0) }
    register(DatamoshVideoEffect.id) { DatamoshVideoEffect(params: $0) }
    let intensity = ShaderVideoEffect.defaultIntensity
    let datamosh = [
      DatamoshVideoEffect.function, "divineDatamoshCells", "divineDatamoshBlocks",
      "divineDatamoshMotion",
    ].map { (function: $0, source: DatamoshVideoEffect.source) }
    let kernels: [(function: String, source: String)] = [
      (TimeSplitVideoEffect.function, TimeSplitVideoEffect.source),
      (TimeMirrorVideoEffect.function, TimeMirrorVideoEffect.source),
      (LenticularVideoEffect.function, LenticularVideoEffect.source),
      (MotionOnlyVideoEffect.function, MotionOnlyVideoEffect.source),
      LongExposureVideoEffect.kernel(copies: LongExposureVideoEffect.copies(intensity)),
      TimeWarpVideoEffect.kernel(copies: TimeWarpVideoEffect.copies(intensity)),
      CloneTrailVideoEffect.kernel(copies: CloneTrailVideoEffect.copies(intensity)),
      (TapeRewindLook.function, TapeRewindLook.source),
    ] + datamosh
    for kernel in kernels {
      ShaderVideoEffectKernel.prepare(function: kernel.function, source: kernel.source)
    }
  }

  private static func register<T: CustomVideoEffectRenderer & VideoFrameEffect>(
    _ id: String, _ factory: @escaping ([String: Any]) -> T
  ) {
    CustomVideoEffects.register(id) { params in factory(params) }
    VideoFrameEffects.register(id) { params in factory(params) }
  }

  /// How far back the frame `frames` frames before the current one lies, at
  /// the 30 fps Divine records and exports at: rounded down to the
  /// microsecond, so a frame that starts a fraction of a microsecond later
  /// still counts. Mirrors the Android `TimeVideoEffects.frameOffsetUs`.
  static func frameOffsetUs(_ frames: Int) -> Int64 {
    Int64(frames) * 100_000 / 3
  }

  /// How long one frame lasts at 30 fps.
  static let frameUs = 1_000_000.0 / 30
}

/// Time split: red shows the current frame, green the frame 100 ms earlier
/// and blue the one 200 ms earlier, or as many times that as the delay set, so
/// still parts keep their colours and moving parts get rainbow ghosts. Mirrors
/// the Android `TimeSplitVideoEffect`.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// far the colours split, from the plain picture to the full split), `delay`
/// (0.34–3: how far back green and blue lag, as a share of the default; see
/// ``frames(_:)``) and, for an effect on the beat, `beatsUs`: the beats, in
/// microseconds after the effect's start. On the beat the colours only split on each hit and come
/// back together over half a second, as the zoom blur's streaks fade; see
/// ``BlurHits``. `fadeInUs`, `fadeOutUs` and `durationUs` split the colours
/// from none at the start of the effect's window and bring them back together
/// at its end; see ``EffectFade``.
///
/// The earlier frames are kept whole: green and blue carry every still part of
/// the picture too, and a smaller copy would blur them.
final class TimeSplitVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.timeSplit"

  private let intensity: Double
  private let beatsUs: [Int64]?
  private let fade: EffectFade
  private let offsets: [Int64]

  override var historyOffsetsUs: [Int64] { offsets }

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    beatsUs = BlurHits.beats(params)
    fade = EffectFade.read(params)
    let (green, blue) = Self.frames(params)
    offsets = [TimeVideoEffects.frameOffsetUs(green), TimeVideoEffects.frameOffsetUs(blue)]
    super.init(function: Self.function, source: Self.source)
  }

  /// How many frames back green and blue lag: three and six times the
  /// `delay` in `params`, at least one and one more. Mirrors the Android
  /// `TimeSplitVideoEffect.framesOf`.
  static func frames(_ params: [String: Any]) -> (green: Int, blue: Int) {
    let delay = readNumber(params, "delay", fallback: 1, in: 0.34...3)
    let green = max(1, Int((3 * delay).rounded()))
    return (green, max(green + 1, Int((6 * delay).rounded())))
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength =
      BlurHits.strength(intensity: intensity, beatsUs: beatsUs, effectTimeUs: effectTimeUs)
      * fade.at(effectTimeUs)
    return strength > 0 ? [strength] : nil
  }

  static let function = "divineTimeSplit"

  static let source = """
    kernel void divineTimeSplit(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> earlier0 [[texture(2)]],
      texture2d<float, access::sample> earlier1 [[texture(3)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float strength = u[3].x;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 now = tap(frame, f, p);
      float3 split = float3(
          now.r, earlierAt(earlier0, f, p).g, earlierAt(earlier1, f, p).b);
      target.write(float4(mix(now, split, strength), 1.0), gid);
    }
    """
}

/// Time mirror: the right half of the picture is the left half mirrored, as it
/// was a moment ago, so whoever moves on the left does it again on the right a
/// little later. Mirrors the Android `TimeMirrorVideoEffect`.
///
/// The two halves meet in the middle. A still part looks the same in every
/// frame, so there it is a plain mirror.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the mirrored half shows over the picture's own) and `delay` (0.34–3: how far
/// back it lags, as a share of the default 0.4 seconds; see ``frames(_:)``).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade it in and out; see
/// ``EffectFade``. The earlier frame is kept whole, as half the picture is
/// drawn from it.
final class TimeMirrorVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.timeMirror"

  private let intensity: Double
  private let fade: EffectFade
  private let offsets: [Int64]
  private let kept: Double

  override var historyOffsetsUs: [Int64] { offsets }
  override var historyScale: Double { kept }

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    let frames = Self.frames(params)
    offsets = [TimeVideoEffects.frameOffsetUs(frames)]
    kept = Self.scale(frames: frames)
    super.init(function: Self.function, source: Self.source)
  }

  /// How many frames back the mirrored half lags: twelve times the `delay` in
  /// `params`. Mirrors the Android `TimeMirrorVideoEffect.framesOf`.
  static func frames(_ params: [String: Any]) -> Int {
    Int((12 * readNumber(params, "delay", fallback: 1, in: 0.34...3)).rounded())
  }

  /// The most frames back the mirrored half lags at full size: 0.6 s.
  private static let wholeFrames = 18

  /// The size the earlier frames are kept at for a lag of `frames`. The preview
  /// keeps every frame in between, so past ``wholeFrames``, as far back as the
  /// time split reaches, they shrink to take no more memory. Mirrors the
  /// Android `TimeMirrorVideoEffect.historyScaleOf`.
  static func scale(frames: Int) -> Double {
    frames <= wholeFrames ? 1 : (Double(wholeFrames) / Double(frames)).squareRoot()
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    return strength > 0 ? [strength] : nil
  }

  static let function = "divineTimeMirror"

  static let source = """
    kernel void divineTimeMirror(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> earlier0 [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float strength = u[3].x;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 now = tap(frame, f, p);
      float3 late = earlierAt(earlier0, f, float2(f.size.x - p.x, p.y));
      float right = clamp(p.x - 0.5 * f.size.x + 0.5, 0.0, 1.0);
      target.write(float4(mix(now, late, right * strength), 1.0), gid);
    }
    """
}

/// Lenticular: the picture as a ribbed postcard that tilts to and fro and shows
/// one of two pictures, the current one and the one from a moment ago, so
/// whoever moves jumps between the two.
///
/// Under every rib a little of both pictures shows, whichever the tilt turns
/// towards the eye, so the change sweeps across the card. The ribs magnify,
/// their valleys are dark and light runs over them with the tilt. Mirrors the
/// Android `LenticularVideoEffect`.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strongly the ribs show), `delay` (0.34–3: how far back the second picture
/// lies, as a share of the default 0.4 seconds; see
/// ``TimeMirrorVideoEffect/frames(_:)``), `size` (0.5–2: how wide the ribs are,
/// as a share of the default), `speed` (0–3: how fast the card tilts, as a
/// share of the default; 0 holds it halfway) and `durationUs`, which a whole
/// number of tilts is fitted into; see ``LenticularTilt``. `fadeInUs` and
/// `fadeOutUs` fade it in and out; see ``EffectFade``.
final class LenticularVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.lenticular"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double
  private let tilt: LenticularTilt
  private let offsets: [Int64]
  private let kept: Double

  override var historyOffsetsUs: [Int64] { offsets }
  override var historyScale: Double { kept }

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    tilt = LenticularTilt(params: params)
    let frames = TimeMirrorVideoEffect.frames(params)
    offsets = [TimeVideoEffects.frameOffsetUs(frames)]
    kept = TimeMirrorVideoEffect.scale(frames: frames)
    super.init(function: Self.function, source: Self.source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    return strength > 0 ? [strength, tilt.at(effectTimeUs), scale] : nil
  }

  static let function = "divineLenticular"

  static let source = """
    kernel void divineLenticular(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> earlier0 [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uStrength = u[3].x;
      float uTilt = u[3].y;
      float uScale = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = min(2.0 * uStrength, 1.0);
      float pitch = 0.021 * s * uScale;
      float rib = floor(p.x / pitch);
      float lens = p.x / pitch - rib - 0.5;
      float across = p.x / uSize.x - 0.5;
      // Which of the two pictures the ribs show here: the current one below 0,
      // the earlier one above.
      float seen = 1.5 * uTilt + 0.9 * across + 0.42 * lens;
      float turned = smoothstep(-0.14, 0.14, seen);
      // Every rib magnifies the strip under it, and the two pictures lie at
      // different depths, so they slide against each other as the card tilts.
      float2 q = float2((rib + 0.5 + lens * (1.0 - 0.55 * k)) * pitch, p.y);
      float2 slide = float2(0.012 * s * k * uTilt, 0.0);
      float3 now = tap(frame, f0, q + slide);
      float3 late = earlierAt(earlier0, f0, q - slide);
      float3 color = mix(now, late, turned * k);
      float valley = 4.0 * lens * lens;
      color *= 1.0 - 0.3 * uStrength * valley * valley;
      float gleam = lens - 0.3 * uTilt;
      float band = across - 0.55 * uTilt;
      float sheen = exp(-70.0 * gleam * gleam) * (0.35 + 0.65 * exp(-14.0 * band * band));
      float3 tint = 0.5 + 0.5 * cos(6.2831853 * (1.6 * across - 0.8 * uTilt + float3(0.0, 0.33, 0.67)));
      float edge = 4.0 * turned * (1.0 - turned);
      color += (1.0 - clamp(color, 0.0, 1.0)) * uStrength * (0.3 * sheen + 0.22 * edge * tint);
      target.write(float4(color, 1.0), gid);
    }
    """
}

/// How far the lenticular card is tilted: to and fro once every 2.4 seconds at
/// the default `speed`, and always a whole number of times over the effect's
/// window, at least once, so a card over the whole video ends where it began
/// and loops without a jump.
///
/// Mirrors the Android `LenticularTilt`.
struct LenticularTilt {
  /// How long one tilt to and fro takes at the default speed.
  static let periodUs = 2_400_000.0

  /// The window the tilts spread over when its length is unknown.
  static let naturalWindowUs = 4_800_000.0

  private let speed: Double
  private let windowUs: Double

  init(params: [String: Any]) {
    speed = ShaderVideoEffect.readNumber(params, "speed", fallback: 1, in: 0...3)
    let window = (params[EffectFade.durationParam] as? NSNumber)?.doubleValue ?? 0
    windowUs = window.isFinite && window > 0 ? window : Self.naturalWindowUs
  }

  /// The card's tilt `effectTimeUs` after its window started: from -1, where it
  /// shows the current picture, to 1, where it shows the earlier one.
  func at(_ effectTimeUs: Int64) -> Double {
    guard speed > 0 else { return 0 }
    let rounds = max(1, (windowUs * speed / Self.periodUs + 0.5).rounded(.down))
    return -cos(2 * .pi * rounds * Double(effectTimeUs) / windowUs)
  }
}

/// Long exposure: bright parts leave trails, so a torch or a sparkler can
/// paint light in a dark room. Mirrors the Android `LongExposureVideoEffect`.
///
/// Each pixel takes the brightest of itself and of up to six earlier frames,
/// two frames apart, each counted only as far as it is bright and fading the
/// further back it lies. A still part looks the same in every frame and stays
/// as it is.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1:
/// longer trails, fading slower, and of less bright parts), `length` (0.5–3:
/// how far apart the earlier frames lie, as a share of the default two frames,
/// so how far back the trails reach) and `sensitivity` (0–1: how bright a part
/// must be to leave a trail; 0.5 by default, higher leaves trails sooner). The
/// trails are soft anyway, so the earlier frames are kept at half size.
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade the trails in from none at
/// the start of the effect's window and out at its end, as many as ever; see
/// ``EffectFade``.
final class LongExposureVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.longExposure"

  private let intensity: Double
  private let sensitivity: Double
  private let fade: EffectFade
  private let offsets: [Int64]

  override var historyOffsetsUs: [Int64] { offsets }

  override var historyScale: Double { 0.5 }

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    sensitivity = Self.readNumber(params, "sensitivity", fallback: 0.5, in: 0...1)
    fade = EffectFade.read(params)
    let copies = Self.copies(intensity)
    let length = Self.readNumber(params, "length", fallback: 1, in: 0.5...3)
    offsets = (0..<copies).map {
      TimeVideoEffects.frameOffsetUs(Self.framesBack($0, length: length))
    }
    let (function, source) = Self.kernel(copies: copies)
    super.init(function: function, source: source)
  }

  /// How many earlier frames an effect at `intensity` reads: 2 to 6.
  static func copies(_ intensity: Double) -> Int {
    min(6, max(2, Int((2 + 4 * intensity).rounded())))
  }

  /// How many frames back earlier frame `k` lies, newest first: two frames
  /// apart, times `length`, and at least one further back than the one
  /// before.
  static func framesBack(_ k: Int, length: Double) -> Int {
    max(k + 1, Int((Double(2 * (k + 1)) * length).rounded()))
  }

  /// A part starts to count from the first value, fully 0.25 above it; then
  /// how much of each earlier frame counts, newest first.
  override func values(effectTimeUs: Int64) -> [Double]? {
    let shown = fade.at(effectTimeUs)
    guard shown > 0 else { return nil }
    return [0.7 - 0.25 * intensity - 0.4 * (sensitivity - 0.5)]
      + offsets.indices.map { k in pow(0.7 + 0.25 * intensity, Double(k + 1)) * shown }
  }

  /// The kernel for `copies` earlier frames, by name and source.
  static func kernel(copies: Int) -> (function: String, source: String) {
    let function = "divineLongExposure\(copies)"
    let textures = (0..<copies).map {
      "  texture2d<float, access::sample> earlier\($0) [[texture(\($0 + 2))]],\n"
    }.joined()
    let trails = (0..<copies).map {
      "  color = max(color, trail(earlierAt(earlier\($0), f, p), threshold, v[\($0 + 1)]));\n"
    }.joined()
    let source = """
      static float3 trail(float3 c, float threshold, float weight) {
        float bright = smoothstep(threshold, threshold + 0.25, dot(c, float3(0.299, 0.587, 0.114)));
        return c * (bright * weight);
      }

      kernel void \(function)(
        texture2d<float, access::sample> frame [[texture(0)]],
        texture2d<float, access::write> target [[texture(1)]],
      \(textures)  constant float4 *u [[buffer(0)]],
        uint2 gid [[thread_position_in_grid]]
      ) {
        if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
        Frame f = frameOf(u);
        constant float *v = (constant float *)(u + 3);
        float threshold = v[0];
        float2 p = pixelOf(u, gid, target.get_height());
        float3 color = tap(frame, f, p);
      \(trails)  target.write(float4(color, 1.0), gid);
      }
      """
    return (function, source)
  }
}

/// Motion only: still parts go dark and moving parts glow, from the
/// difference to the frame before. Where a part moves, its edges differ the
/// most, so they light up as outlines. Mirrors the Android
/// `MotionOnlyVideoEffect`.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// dark the still parts go, down to black, and how much the moving parts glow)
/// and `sensitivity` (0–1: how small a change counts as movement; 0.5 by
/// default, higher counts smaller ones). The frame before is kept whole, so
/// fine still detail does not count as movement. `fadeInUs`, `fadeOutUs` and
/// `durationUs` darken and light the picture from not at all at the start of
/// the effect's window and back at its end; see ``EffectFade``.
final class MotionOnlyVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.motionOnly"

  private let intensity: Double
  private let spread: Double
  private let fade: EffectFade

  override var historyOffsetsUs: [Int64] { [TimeVideoEffects.frameOffsetUs(1)] }

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    spread = Self.spread(Self.readNumber(params, "sensitivity", fallback: 0.5, in: 0...1))
    fade = EffectFade.read(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// How far the change that counts as movement is scaled at `sensitivity`:
  /// 1 at the default 0.5, smaller as it rises. Mirrors the Android
  /// `MotionOnlyVideoEffect.spreadOf`.
  static func spread(_ sensitivity: Double) -> Double {
    max(0.2, 2 - 2 * sensitivity)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let amount = intensity * fade.at(effectTimeUs)
    return amount > 0 ? [amount, spread] : nil
  }

  static let function = "divineMotionOnly"

  // A difference below 0.05 is the sensor's noise, not movement.
  static let source = """
    kernel void divineMotionOnly(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> earlier0 [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float intensity = u[3].x;
      float spread = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 now = tap(frame, f, p);
      float3 before = earlierAt(earlier0, f, p);
      float moved = smoothstep(0.05 * spread, 0.15 * spread, length(now - before));
      float3 glow = min(now * (1.0 + 0.5 * intensity) + 0.1 * intensity, float3(1.0));
      target.write(float4(mix(now * (1.0 - intensity), glow, moved), 1.0), gid);
    }
    """
}

/// Stutter: the picture holds frames, so it plays at 6 to 12 frames a second
/// instead of the clip's 30. Mirrors the Android `StutterVideoEffect`.
///
/// Each held frame is the first of its hold, at most four frames back, so the
/// effect shows one of the earlier frames whole; see ``StutterHolds``. A frame
/// the clip has not played far enough back for yet is shown as it is.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: from
/// 12 frames a second down to 6) and, for an effect on the beat, `beatsUs`:
/// the beats, in microseconds after the effect's start. On the beat it only
/// stutters for half a second after each beat, its holds starting on the beat.
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade the held frames in over the
/// playing picture at the start of the effect's window and out at its end,
/// holding at the same pace all the while; see ``EffectFade``.
final class StutterVideoEffect: CustomVideoEffectRenderer, VideoFrameEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.stutter"

  private let intensity: Double
  private let beatsUs: [Int64]?
  private let fade: EffectFade

  let historyOffsetsUs: [Int64] = (1...StutterHolds.maxBack).map {
    TimeVideoEffects.frameOffsetUs($0)
  }

  // The held frame is the picture, so it is kept whole.
  let historyScale = 1.0

  init(params: [String: Any]) {
    intensity = ShaderVideoEffect.readIntensity(params)
    beatsUs = BlurHits.beats(params)
    fade = EffectFade.read(params)
  }

  func render(_ frame: CustomVideoEffectFrame) -> CIImage {
    held(frame.image, frame.history, effectTimeUs: frame.effectTimeUs)
  }

  func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
    -> CIImage
  {
    held(image, history, effectTimeUs: effectTimeUs)
  }

  /// The held frame, shown over `image` as far as the effect has faded in;
  /// in full, the held frame as it is.
  private func held(_ image: CIImage, _ history: [CIImage?], effectTimeUs: Int64) -> CIImage {
    let back = StutterHolds.framesBack(
      intensity: intensity, beatsUs: beatsUs, effectTimeUs: effectTimeUs)
    guard back > 0, back <= history.count, let earlier = history[back - 1] else { return image }
    let hold = fade.at(effectTimeUs)
    guard hold < 1 else { return earlier }
    guard hold > 0 else { return image }
    return image.applyingFilter(
      "CIDissolveTransition",
      parameters: [kCIInputTargetImageKey: earlier, kCIInputTimeKey: hold])
  }
}

/// Which earlier frame the stutter shows at a moment. Mirrors the Android
/// `StutterHolds`.
///
/// The picture holds a frame for a period of `1 / (12 - 6 × intensity)`
/// seconds, from the start of the effect's window or, on the beat, from each
/// beat for ``BlurHits/hitUs``. Within a hold it shows the hold's first frame,
/// as many frames back as have gone by since, rounded down with a millisecond
/// to spare.
enum StutterHolds {
  /// The furthest back a hold reaches: at 6 frames a second, five frames are
  /// held.
  static let maxBack = 4

  /// How many frames back the frame shown `effectTimeUs` after the effect
  /// started lies: 0 for the current frame, up to ``maxBack``.
  static func framesBack(intensity: Double, beatsUs: [Int64]?, effectTimeUs: Int64) -> Int {
    let sinceUs: Int64
    if let beatsUs {
      guard let last = beatsUs.last(where: { $0 <= effectTimeUs }),
        effectTimeUs - last < BlurHits.hitUs
      else { return 0 }
      sinceUs = effectTimeUs - last
    } else {
      sinceUs = effectTimeUs
    }
    let periodUs = 1_000_000.0 / (12.0 - 6.0 * intensity)
    // Frame times are rounded down to the microsecond, so a frame can start a
    // hair before the hold it opens.
    let since = Double(sinceUs) + 1_000
    let intoHoldUs = since - (since / periodUs).rounded(.down) * periodUs
    let back = Int((intoHoldUs / TimeVideoEffects.frameUs).rounded(.down))
    return min(maxBack, max(0, back))
  }
}

/// Time warp: each band of the picture comes from a different moment, the
/// top from now and each band below it from two frames further back, or the
/// same from whichever edge the user picks, so moving people bend and
/// stretch, as in a slit-scan photograph. Mirrors the Android
/// `TimeWarpVideoEffect`.
///
/// Neighbouring bands blend over the middle 30% of the way from one band's
/// middle to the next, so a moving edge steps rather than tears. Up to seven
/// earlier frames are read, as many as the intensity reaches down to, as on
/// Android, where the current frame and seven earlier ones take the eight
/// texture units OpenGL ES 2.0 guarantees.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// far back the far edge of the picture reaches, up to 7 bands of two frames
/// each, 467 ms) and `direction` (which way across the picture leads further
/// back: 0 down, 1 up, 2 right, 3 left; see ``axis(_:)``). The earlier frames
/// are kept at half size, as on Android. `fadeInUs`, `fadeOutUs` and
/// `durationUs` let the far edge reach back from now to its full depth at the
/// start of the effect's window and return at its end, from the same earlier
/// frames; see ``EffectFade``.
final class TimeWarpVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.timeWarp"

  private static let maxBandsBack = 7

  private let depth: Double
  private let offsets: [Int64]
  private let axis: [Double]
  private let fade: EffectFade

  override var historyOffsetsUs: [Int64] { offsets }

  override var historyScale: Double { 0.5 }

  init(params: [String: Any]) {
    let intensity = Self.readIntensity(params)
    depth = Double(Self.maxBandsBack) * intensity
    axis = Self.axis((params["direction"] as? NSNumber)?.intValue ?? 0)
    fade = EffectFade.read(params)
    let copies = Self.copies(intensity)
    offsets = (1...copies).map { TimeVideoEffects.frameOffsetUs(2 * $0) }
    let (function, source) = Self.kernel(copies: copies)
    super.init(function: function, source: source)
  }

  /// How many earlier frames an effect at `intensity` reads: 1 to 7.
  static func copies(_ intensity: Double) -> Int {
    min(maxBandsBack, max(1, Int((Double(maxBandsBack) * intensity).rounded(.up))))
  }

  /// How far a point lies towards the past edge, from 0 at the present edge
  /// to 1, as `dot(uv, axis.xy) + axis.z` for a point uv in shares of the
  /// frame with y up: for `direction` 0 the top is now and the bottom furthest
  /// back, 1 the other way round, 2 the left now and the right furthest back,
  /// 3 the other way round. Mirrors the Android `TimeWarpVideoEffect.axisOf`.
  static func axis(_ direction: Int) -> [Double] {
    switch direction {
    case 1: return [0, 1, 0]
    case 2: return [1, 0, 0]
    case 3: return [-1, 0, 1]
    default: return [0, -1, 1]
    }
  }

  /// How many bands back the far edge of the picture lies, then which edge
  /// that is (see ``axis(_:)``).
  override func values(effectTimeUs: Int64) -> [Double]? {
    let shown = fade.at(effectTimeUs)
    guard shown > 0 else { return nil }
    return [depth * shown] + axis
  }

  /// The kernel for `copies` earlier frames, by name and source.
  static func kernel(copies: Int) -> (function: String, source: String) {
    let function = "divineTimeWarp\(copies)"
    let textures = (0..<copies).map {
      "  texture2d<float, access::sample> earlier\($0) [[texture(\($0 + 2))]],\n"
    }.joined()
    let bands = (0..<copies).map {
      "  color += earlierAt(earlier\($0), f, p) * band(t, \($0 + 1).0);\n"
    }.joined()
    let source = """
      // How much of band k a pixel t bands down shows: all of it near the band's
      // middle, none from a whole band away, and in between the weights of two
      // neighbouring bands add up to 1.
      static float band(float t, float k) {
        return 1.0 - smoothstep(0.35, 0.65, abs(t - k));
      }

      kernel void \(function)(
        texture2d<float, access::sample> frame [[texture(0)]],
        texture2d<float, access::write> target [[texture(1)]],
      \(textures)  constant float4 *u [[buffer(0)]],
        uint2 gid [[thread_position_in_grid]]
      ) {
        if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
        Frame f = frameOf(u);
        float depth = u[3].x;
        float3 axis = u[3].yzw;
        float2 p = pixelOf(u, gid, target.get_height());
        float t = (dot(p / f.size, axis.xy) + axis.z) * depth;
        float3 color = tap(frame, f, p) * band(t, 0.0);
      \(bands)  target.write(float4(color, 1.0), gid);
      }
      """
    return (function, source)
  }
}

/// Clone trail: solid copies of the moving parts follow them at fixed
/// intervals, so a person walking leaves a row of clones behind. Mirrors the
/// Android `CloneTrailVideoEffect`.
///
/// Each copy is an earlier frame, drawn only where it stands out from the
/// background: the median of the current frame and every earlier one, which a
/// passing subject covers in fewer than half of them. The newer copies cover
/// the older ones, and whatever stands out in the current frame covers them
/// all, so the subject stays in front of its clones. The copies follow the
/// subject rather than standing where it was: a renderer only gets frames a
/// fixed time back, and a frozen copy would need one more for every frame it
/// stands.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: from
/// two copies up to six; see ``copies(_:)``), `spacing` (0.4–1.8: how far
/// apart in time the copies lie, as a share of the default five frames; see
/// ``interval(_:)``) and `sensitivity` (0–1: how small a difference from the
/// background counts as a moving part; 0.5 by default, higher counts smaller
/// ones). Six copies at most nine frames apart reach 54 frames back, within
/// what the Android preview keeps at any clip speed (see
/// ``TapeRewindSweep/step(_:)``). The copies are kept at half size, as on
/// Android; the current frame
/// is softened as much before it is compared with them, so its fine detail
/// does not count as movement. `fadeInUs`, `fadeOutUs` and `durationUs` fade
/// the copies in at the start of the effect's window and out at its end; see
/// ``EffectFade``.
final class CloneTrailVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.cloneTrail"

  private let spread: Double
  private let fade: EffectFade
  private let offsets: [Int64]

  override var historyOffsetsUs: [Int64] { offsets }

  override var historyScale: Double { 0.5 }

  init(params: [String: Any]) {
    spread = MotionOnlyVideoEffect.spread(
      Self.readNumber(params, "sensitivity", fallback: 0.5, in: 0...1))
    fade = EffectFade.read(params)
    let copies = Self.copies(Self.readIntensity(params))
    let interval = Self.interval(Self.readNumber(params, "spacing", fallback: 1, in: 0.4...1.8))
    offsets = (1...copies).map { TimeVideoEffects.frameOffsetUs($0 * interval) }
    let (function, source) = Self.kernel(copies: copies)
    super.init(function: function, source: source)
  }

  /// How many copies an effect at `intensity` draws: 2 to 6. Mirrors the
  /// Android `CloneTrailVideoEffect.copiesOf`.
  static func copies(_ intensity: Double) -> Int {
    min(6, max(2, Int((2 + 4 * intensity).rounded())))
  }

  /// How many frames apart the copies lie at `spacing`: five frames times it,
  /// 2 to 9. Mirrors the Android `CloneTrailVideoEffect.intervalOf`.
  static func interval(_ spacing: Double) -> Int {
    min(9, max(2, Int((5 * spacing).rounded())))
  }

  /// Where a difference from the background starts to count as a moving
  /// part, where it counts in full, and how much of the copies shows.
  override func values(effectTimeUs: Int64) -> [Double]? {
    let shown = fade.at(effectTimeUs)
    guard shown > 0 else { return nil }
    return [0.08 * spread, 0.2 * spread, shown]
  }

  /// The kernel for `copies` earlier frames, by name and source.
  ///
  /// Each pass of the network puts the largest of the rest last, so after all
  /// of them `m0` to `m<copies>` run from darkest to brightest, each channel
  /// on its own.
  static func kernel(copies: Int) -> (function: String, source: String) {
    let function = "divineCloneTrail\(copies)"
    let samples = copies + 1
    let textures = (0..<copies).map {
      "  texture2d<float, access::sample> earlier\($0) [[texture(\($0 + 2))]],\n"
    }.joined()
    var body = (0..<copies).map { "  float3 c\($0) = earlierAt(earlier\($0), f, p);\n" }.joined()
    body += "  float3 m0 = s;\n"
    body += (0..<copies).map { "  float3 m\($0 + 1) = c\($0);\n" }.joined()
    for pass in 0..<(samples - 1) {
      for j in 0..<(samples - 1 - pass) { body += "  order(m\(j), m\(j + 1));\n" }
    }
    let middle = samples / 2
    let median =
      samples % 2 == 1 ? "m\(middle)" : "0.5 * (m\(middle - 1) + m\(middle))"
    body += "  float3 background = \(median);\n"
    body += "  float3 color = now;\n"
    body += stride(from: copies - 1, through: 0, by: -1).map {
      "  color = mix(color, c\($0), stands(c\($0), background, low, high));\n"
    }.joined()
    body += "  color = mix(color, now, stands(s, background, low, high));\n"
    let source = """
      // The frame as soft as the half-size earlier frames: the four taps between
      // its pixels weigh its 3x3 neighbourhood.
      static float3 soft(texture2d<float, access::sample> frame, Frame f, float2 p) {
        return 0.25 * (tap(frame, f, p + float2(-0.5, -0.5)) + tap(frame, f, p + float2(0.5, -0.5))
            + tap(frame, f, p + float2(-0.5, 0.5)) + tap(frame, f, p + float2(0.5, 0.5)));
      }

      static void order(thread float3 &a, thread float3 &b) {
        float3 low = min(a, b);
        b = max(a, b);
        a = low;
      }

      // How far c stands out from the background, 0 to 1.
      static float stands(float3 c, float3 background, float low, float high) {
        return smoothstep(low, high, length(c - background));
      }

      kernel void \(function)(
        texture2d<float, access::sample> frame [[texture(0)]],
        texture2d<float, access::write> target [[texture(1)]],
      \(textures)  constant float4 *u [[buffer(0)]],
        uint2 gid [[thread_position_in_grid]]
      ) {
        if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
        Frame f = frameOf(u);
        float low = u[3].x;
        float high = u[3].y;
        float shown = u[3].z;
        float2 p = pixelOf(u, gid, target.get_height());
        float3 now = tap(frame, f, p);
        float3 s = soft(frame, f, p);
      \(body)  target.write(float4(mix(now, color, shown), 1.0), gid);
      }
      """
    return (function, source)
  }
}

/// Tape rewind: the picture runs backwards fast, with the tracking lines and
/// the wobble of a tape searched backwards, in sweeps of
/// ``TapeRewindSweep/sweepFrames`` frames, each from just before the current
/// frame back as far as the effect reaches. Mirrors the Android
/// `TapeRewindVideoEffect`.
///
/// Each sweep reads ``TapeRewindSweep/earlierFrames`` earlier frames in turn,
/// each for two frames, each ``TapeRewindSweep/step(_:)`` frames further back
/// than the one before; see ``TapeRewindSweep``. An earlier frame lies a fixed
/// time behind the current one, so on the second frame of each pair the
/// picture steps one frame forward before it jumps further back, the jitter of
/// a tape searched backwards. A renderer only gets frames a fixed time back,
/// and a rewind that never turned back would need one more for every frame it
/// runs, so the sweep starts over from the present instead, with the tracking
/// bands tearing wider over the jump. An earlier frame the clip has not played
/// far enough back for yet is the current frame.
///
/// ``TapeRewindLook`` draws the earlier frame with the tape's tracking bands,
/// wobble and smear.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// fast it rewinds, from 1.5 to 3 times as fast as the video plays, so how
/// far back a sweep reaches, 35 to 56 frames). The earlier frames are kept at
/// a quarter of their size, as on Android. `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade the rewinding picture in over the playing one at the
/// start of the effect's window and out at its end; see ``EffectFade``.
final class TapeRewindVideoEffect: CustomVideoEffectRenderer, VideoFrameEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.tapeRewind"

  let historyOffsetsUs: [Int64]

  // A tape's picture is soft anyway.
  let historyScale = TapeRewindLook.scale

  private let look: TapeRewindLook

  init(params: [String: Any]) {
    let step = TapeRewindSweep.step(ShaderVideoEffect.readIntensity(params))
    historyOffsetsUs = (1...TapeRewindSweep.earlierFrames).map {
      TimeVideoEffects.frameOffsetUs($0 * step)
    }
    look = TapeRewindLook(fade: EffectFade.read(params))
  }

  func render(_ frame: CustomVideoEffectFrame) -> CIImage {
    draw(frame.image, frame.history, effectTimeUs: frame.effectTimeUs)
  }

  func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
    -> CIImage
  {
    draw(image, history, effectTimeUs: effectTimeUs)
  }

  /// `image` with the earlier frame the sweep shows drawn over it as a tape.
  private func draw(_ image: CIImage, _ history: [CIImage?], effectTimeUs: Int64) -> CIImage {
    let shown = TapeRewindSweep.shown(TapeRewindSweep.frame(effectTimeUs))
    let tape = shown <= history.count ? history[shown - 1] : nil
    return look.render(image, history: [tape], timeUs: 0, effectTimeUs: effectTimeUs)
  }
}

/// What the tape rewind draws: the earlier frame its sweep shows, its only
/// earlier frame, as a tape searched backwards plays it, over the current
/// frame as far as the effect has faded in. Mirrors the Android
/// `TapeRewindVideoEffect`'s shader.
///
/// The picture wobbles sideways, two tracking bands roll down it, tearing and
/// snowing, and the bottom rows flicker as a tape head switching does; its
/// colours smear sideways, wash out and lose their deepest blacks. The noise
/// changes with every frame, the bands and the wobble with the time since the
/// effect started, so the preview and the export look the same. Only the
/// tearing widens over the jump: the bands darken and snow at their usual
/// width, so the jump back never dims the picture.
final class TapeRewindLook: ShaderVideoEffect {
  /// The size the earlier frames are kept at.
  static let scale = 0.25

  private let fade: EffectFade

  /// One earlier frame, the one ``TapeRewindVideoEffect`` picks; this effect
  /// is never registered, so nothing reads how far back it lies.
  override var historyOffsetsUs: [Int64] { [0] }

  override var historyScale: Double { Self.scale }

  init(fade: EffectFade) {
    self.fade = fade
    super.init(function: Self.function, source: Self.source)
  }

  /// How much of the tape shows, the seconds since the effect started, the
  /// noise pattern and how much wider the bands tear over the jump back to the
  /// present.
  override func values(effectTimeUs: Int64) -> [Double]? {
    let shown = fade.at(effectTimeUs)
    guard shown > 0 else { return nil }
    let frame = TapeRewindSweep.frame(effectTimeUs)
    return [
      shown, Double(max(0, effectTimeUs)) / 1_000_000,
      Double(frame % TapeRewindSweep.noisePatterns), TapeRewindSweep.burst(frame),
    ]
  }

  static let function = "divineTapeRewind"

  // `tracking` is how much of a band covers the row, widened as a sweep
  // starts over, and `steady` how much of the band at its usual width does;
  // `head` is how close the row lies to the bottom. A band tears the row
  // sideways by its own `jitter`, and only at its usual width darkens it and
  // snows on it, so the burst moves no brightness.
  static let source = """
    static float hash(float2 q) {
      float3 r = fract(float3(q.xyx) * 0.1031);
      r += dot(r, r.yzx + 3.33);
      return fract((r.x + r.y) * r.z);
    }

    static float3 tape(texture2d<float, access::sample> earlier, Frame f, float2 q) {
      return earlierAt(earlier, f, clamp(q, float2(0.5), f.size - 0.5));
    }

    // How much of a tracking band centred at the height c, reaching h above and
    // below it, covers the height v, both shares of the frame from its bottom; a
    // band that leaves the bottom comes in again at the top.
    static float band(float v, float c, float h) {
      return 1.0 - smoothstep(0.3 * h, h, abs(fract(v - c + 0.5) - 0.5));
    }

    kernel void divineTapeRewind(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> earlier0 [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float shown = u[3].x;
      float time = u[3].y;
      float noise = u[3].z;
      float burst = u[3].w;
      float2 p = pixelOf(u, gid, target.get_height());
      float v = p.y / f.size.y;
      float row = floor(v * 240.0);
      float h = 0.03 + 0.2 * burst;
      float tracking = max(band(v, 0.3 - 0.45 * time, h), band(v, 0.8 - 0.7 * time, 0.6 * h));
      float steady = max(band(v, 0.3 - 0.45 * time, 0.03), band(v, 0.8 - 0.7 * time, 0.018));
      float head = 1.0 - smoothstep(0.0, 0.05, v);
      float jitter = hash(float2(row, noise)) - 0.5;
      float wobble = 0.004 * sin(6.2831853 * (3.0 * v + 1.3 * time))
          + 0.002 * sin(6.2831853 * (11.0 * v - 2.9 * time));
      float shift = wobble + 0.003 * jitter + tracking * (0.02 + 0.06 * jitter)
          + head * (0.02 + 0.04 * jitter);
      float x = p.x + shift * f.size.x;
      float smear = 0.0025 * f.size.x;
      float3 color = 0.25 * (tape(earlier0, f, float2(x - smear, p.y))
          + 2.0 * tape(earlier0, f, float2(x, p.y)) + tape(earlier0, f, float2(x + smear, p.y)));
      color.r = mix(color.r, tape(earlier0, f, float2(x - 3.0 * smear, p.y)).r, 0.5);
      color.b = mix(color.b, tape(earlier0, f, float2(x + 3.0 * smear, p.y)).b, 0.5);
      color = mix(color, float3(dot(color, float3(0.299, 0.587, 0.114))), 0.25);
      color = color * 0.9 + 0.05;
      color *= 1.0 - 0.3 * steady;
      float specks = step(0.8, hash(float2(floor(p.x / f.size.x * 160.0), row + 61.0 * noise)));
      color = mix(color, float3(0.95), 0.85 * specks * max(steady, 0.5 * head));
      target.write(float4(mix(tap(frame, f, p), color, shown), 1.0), gid);
    }
    """
}

/// Which earlier frame the tape rewind shows at a moment, and how much wider
/// its bands tear over the jump back to the present. Mirrors the Android
/// `TapeRewindSweep`.
///
/// A sweep lasts ``sweepFrames`` frames from the start of the effect's window
/// and reads the ``earlierFrames`` earlier frames in turn, newest first, each
/// for ``hold`` frames, so the picture runs back by `step - hold` frames every
/// ``hold`` frames, stepping one frame forward within each pair.
enum TapeRewindSweep {
  /// How many earlier frames a sweep shows.
  static let earlierFrames = 7

  /// How many frames each earlier frame shows for.
  static let hold = 2

  /// How many frames a sweep lasts.
  static let sweepFrames = earlierFrames * hold

  /// How many noise patterns the effect steps through, one a frame.
  static let noisePatterns: Int64 = 64

  /// How many frames further back each earlier frame lies than the one before
  /// at `intensity`: 5 to 8, so a sweep reaches 35 to 56 frames back. Mirrors
  /// the Android `TapeRewindSweep.stepOf`.
  ///
  /// The Android preview keeps 64 earlier frames, at least 30 ms of playback
  /// apart. Up to about 1.11x clip speed that is every frame of a 30 fps clip,
  /// 2.1 s of the clip, and the effect's reach grows with the speed: 56 frames
  /// at 1.11x still fit, 60 would not.
  static func step(_ intensity: Double) -> Int {
    Int((5 + 3 * min(1, max(0, intensity))).rounded())
  }

  /// Which frame of the effect's window lies `effectTimeUs` after its start,
  /// rounded down with a millisecond to spare, as frame times are rounded
  /// down to the microsecond.
  static func frame(_ effectTimeUs: Int64) -> Int64 {
    Int64(((Double(max(0, effectTimeUs)) + 1_000) / TimeVideoEffects.frameUs).rounded(.down))
  }

  /// Which earlier frame `frame` of the window shows: 1, the newest, to
  /// ``earlierFrames``.
  static func shown(_ frame: Int64) -> Int {
    Int(frame % Int64(sweepFrames)) / hold + 1
  }

  /// How much wider the bands tear on `frame` of the window: in full as a
  /// sweep starts, half on its next frame.
  static func burst(_ frame: Int64) -> Double {
    switch frame % Int64(sweepFrames) {
    case 0: return 1
    case 1: return 0.5
    default: return 0
    }
  }
}
