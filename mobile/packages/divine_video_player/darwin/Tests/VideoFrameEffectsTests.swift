import AVFoundation
import CoreImage
import Metal

/// Asks for one earlier frame and draws nothing, so a test can drive the
/// decode of earlier frames without depending on how an effect looks.
private final class HistoryEffect: VideoFrameEffect {
  let historyOffsetsUs: [Int64] = [100_000]
  let historyScale = 1.0

  func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
    -> CIImage
  { image }
}

/// Darkens the frame and asks for no earlier frames, so every frame it is
/// active on is drawn through the processor's context.
private final class DimEffect: VideoFrameEffect {
  let historyOffsetsUs: [Int64] = []
  let historyScale = 1.0

  func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
    -> CIImage
  { image.applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: -1]) }
}

/// Shows the effect's input wherever the effect lies left of the middle and
/// the effect elsewhere, and records the keyframe times it was asked for.
private final class LeftHalfHiddenMask: VideoFrameEffectMask {
  var keyframeTimesUs: [Int64] = []

  func blend(_ effected: CIImage, over image: CIImage, atKeyframeUs keyframeTimeUs: Int64)
    -> CIImage
  {
    keyframeTimesUs.append(keyframeTimeUs)
    let extent = image.extent
    let left = CGRect(x: extent.minX, y: extent.minY, width: extent.width / 2, height: extent.height)
    return image.cropped(to: left).composited(over: effected)
  }
}

/// Asks for the frame 100 ms back at `scale` and records what it got, so a
/// test can check how sharp each effect's earlier frames are.
private final class RecordingEffect: VideoFrameEffect {
  let historyOffsetsUs: [Int64] = [100_000]
  let historyScale: Double
  var received: [CIImage?] = []

  init(scale: Double) { historyScale = scale }

  func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
    -> CIImage
  {
    received = history
    return image
  }
}

/// Inverts the frame with Metal and records what it was handed, so a test can
/// check the size effects are drawn at and the earlier frames they read.
private final class InvertingMetalEffect: MetalVideoFrameEffect {
  let historyOffsetsUs: [Int64]
  let historyScale = 1.0
  let drawsSmaller: Bool
  /// Per frame drawn: the frame's size, the source's and the output's, and
  /// the width of each earlier frame, `nil` where none was kept yet.
  var received: [(size: CGSize, source: CGSize, target: CGSize, earlier: [Int?])] = []

  init(historyOffsetsUs: [Int64] = [], drawsSmaller: Bool = true) {
    self.historyOffsetsUs = historyOffsetsUs
    self.drawsSmaller = drawsSmaller
  }

  func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
    -> CIImage
  { image.applyingFilter("CIColorInvert") }

  func encode(_ frame: MetalVideoFrame, on commandBuffer: MTLCommandBuffer) throws -> Bool {
    received.append(
      (
        frame.size, CGSize(width: frame.source.width, height: frame.source.height),
        CGSize(width: frame.target.width, height: frame.target.height),
        frame.history.map { $0?.width }
      ))
    let library = try commandBuffer.device.makeLibrary(source: Self.kernel, options: nil)
    let pipeline = try commandBuffer.device.makeComputePipelineState(
      function: library.makeFunction(name: "invert")!)
    let encoder = commandBuffer.makeComputeCommandEncoder()!
    encoder.setComputePipelineState(pipeline)
    encoder.setTexture(frame.source, index: 0)
    encoder.setTexture(frame.target, index: 1)
    encoder.dispatchThreads(
      MTLSize(width: frame.target.width, height: frame.target.height, depth: 1),
      threadsPerThreadgroup: MTLSize(width: 8, height: 8, depth: 1))
    encoder.endEncoding()
    return true
  }

  private static let kernel = """
    #include <metal_stdlib>
    using namespace metal;
    kernel void invert(
      texture2d<float, access::sample> source [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      constexpr sampler linear(coord::normalized, filter::linear, address::clamp_to_edge);
      float2 size = float2(target.get_width(), target.get_height());
      float4 c = source.sample(linear, (float2(gid) + 0.5) / size);
      target.write(float4(1.0 - c.rgb, 1.0), gid);
    }
    """
}

/// Leaves the picture unchanged, including when it is the last effect in a
/// chain. An effect that has faded to zero does the same.
private final class UnchangedMetalEffect: MetalVideoFrameEffect {
  let historyOffsetsUs: [Int64] = []
  let historyScale = 1.0
  let drawsSmaller = true

  func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
    -> CIImage
  { image }

  func encode(_ frame: MetalVideoFrame, on commandBuffer: MTLCommandBuffer) throws -> Bool {
    false
  }
}

@main
enum VideoFrameEffectsTests {
  static func main() {
    precondition(CMTime.invalid.microseconds == nil)
    precondition(CMTime.indefinite.microseconds == nil)
    precondition(CMTime.positiveInfinity.microseconds == nil)
    precondition(CMTime(value: 3, timescale: 2).microseconds == 1_500_000)

    decodingFromAnAssetThatFailsCompletesTheFill()
    aPlayerWithoutEffectsNeverCreatesARenderContext()
    theRenderContextIsCreatedOnceWhenAnEffectIsFirstDrawn()
    heldFramesAreDrawnAtTheClocksTime()
    heldFramesAreRedrawnOnlyOnceHeldAndDue()
    redrawsOverAHeldFrameKeepASteadyThirtyFramesASecond()
    eachEffectGetsEarlierFramesAtTheSizeItAsksFor()
    aMaskedEffectShowsWhereItsMaskLetsItThrough()
    aMaskPieceHoldsUntilTheNextOne()
    theDrawSizeJustCoversTheShownSizeInSixteenths()
    metalEffectsAreDrawnAtTheShownSize()
    theFirstEffectReadsTheWholeFrame()
    intermediateEffectsKeepTheFramesSize()
    anUnchangedLastEffectKeepsTheEarlierEffects()
    earlierFramesKeepTheFramesSize()
    coreImageEffectsKeepTheFramesSize()
    anEffectThatCannotBeDrawnSmallerKeepsTheFramesSize()
    print("VideoFrameEffectsTests passed")
  }

  private static func size(_ width: CGFloat, _ height: CGFloat) -> CGSize {
    CGSize(width: width, height: height)
  }

  /// The scale moves in sixteenths of the frame, rounded up so the frame
  /// still covers what the screen shows, and never past the frame's own
  /// size.
  private static func theDrawSizeJustCoversTheShownSizeInSixteenths() {
    let frame = size(1080, 1920)
    func drawn(_ shown: CGSize?) -> CGSize {
      VideoFrameEffectProcessor.drawSize(for: frame, shownAt: shown)
    }
    precondition(drawn(nil) == frame)
    precondition(drawn(size(540, 960)) == size(540, 960))
    // 0.4688 of the frame is needed, which rounds up to half.
    precondition(drawn(size(500, 900)) == size(540, 960))
    // A hair over half takes the next sixteenth.
    precondition(drawn(size(545, 960)) == size(608, 1080), "\(drawn(size(545, 960)))")
    // The frame covers a box of another shape along its larger side.
    precondition(drawn(size(540, 600)) == size(540, 960))
    precondition(drawn(size(1200, 2100)) == frame)
    precondition(drawn(size(1080, 1920)) == frame)
    // Nothing shown still draws something.
    precondition(drawn(size(0, 0)) == size(68, 120), "\(drawn(size(0, 0)))")
    precondition(drawn(size(.infinity, 10)) == frame)
    precondition(VideoFrameEffectProcessor.drawSize(for: .zero, shownAt: size(10, 10)) == .zero)
  }

  /// A Metal effect over frames shown at half their size is drawn at that
  /// size, measuring in the frame's own pixels.
  private static func metalEffectsAreDrawnAtTheShownSize() {
    let effect = InvertingMetalEffect()
    VideoFrameEffects.register("test.invert") { _ in effect }
    let processor = VideoFrameEffectProcessor()
    processor.setEffects([["id": "test.invert", "params": [String: Any]()]])
    precondition(!processor.setShownSize(size(32, 32)), "redrawn before any frame")

    let frame = makeFrame { _, _ in 40 }
    let small = processor.process(frame, timeUs: 0)
    precondition(dimensions(of: small) == size(32, 32), "drawn at \(dimensions(of: small))")
    precondition(abs(Int(shade(of: small, x: 5, y: 5)) - 215) <= 1, "the effect was not drawn")
    precondition(effect.received.last?.size == size(64, 64))
    precondition(effect.received.last?.target == size(32, 32))

    // A change within the same sixteenth keeps the size.
    precondition(!processor.setShownSize(size(31, 31)))
    precondition(processor.setShownSize(nil), "a whole frame was not redrawn")
    let whole = processor.process(frame, timeUs: 33_333)
    precondition(dimensions(of: whole) == size(64, 64), "drawn at \(dimensions(of: whole))")
    precondition(abs(Int(shade(of: whole, x: 5, y: 5)) - 215) <= 1)
    precondition(effect.received.last?.target == size(64, 64))
    processor.dispose()
  }

  /// The first effect reads the frame itself, as sharp as the export does,
  /// and only writes fewer points.
  private static func theFirstEffectReadsTheWholeFrame() {
    let effect = InvertingMetalEffect()
    VideoFrameEffects.register("test.invert") { _ in effect }
    let processor = VideoFrameEffectProcessor()
    processor.setEffects([["id": "test.invert", "params": [String: Any]()]])
    processor.setShownSize(size(32, 32))
    _ = processor.process(makeFrame { _, _ in 40 }, timeUs: 0)
    precondition(effect.received.last?.source == size(64, 64))
    precondition(effect.received.last?.target == size(32, 32))
    processor.dispose()
  }

  /// Only the final output may be smaller: a later spatial effect can read
  /// any point of the intermediate picture, including detail between the
  /// points the smaller output would retain.
  private static func intermediateEffectsKeepTheFramesSize() {
    let first = InvertingMetalEffect()
    let last = InvertingMetalEffect()
    VideoFrameEffects.register("test.invert.first") { _ in first }
    VideoFrameEffects.register("test.invert.last") { _ in last }
    let processor = VideoFrameEffectProcessor()
    processor.setEffects([
      ["id": "test.invert.first", "params": [String: Any]()],
      ["id": "test.invert.last", "params": [String: Any]()],
    ])
    processor.setShownSize(size(32, 32))
    let drawn = processor.process(makeFrame { _, _ in 40 }, timeUs: 0)
    precondition(dimensions(of: drawn) == size(32, 32))
    precondition(abs(Int(shade(of: drawn, x: 5, y: 5)) - 40) <= 1)
    precondition(first.received.last?.target == size(64, 64), "reduced an intermediate")
    precondition(last.received.last?.source == size(64, 64), "lost the intermediate's detail")
    precondition(last.received.last?.target == size(32, 32))
    processor.dispose()
  }

  /// A final effect can decline to draw, such as at the end of its fade. The
  /// earlier effects still have to reach the smaller output.
  private static func anUnchangedLastEffectKeepsTheEarlierEffects() {
    VideoFrameEffects.register("test.invert") { _ in InvertingMetalEffect() }
    VideoFrameEffects.register("test.unchanged") { _ in UnchangedMetalEffect() }
    let processor = VideoFrameEffectProcessor()
    processor.setEffects([
      ["id": "test.invert", "params": [String: Any]()],
      ["id": "test.unchanged", "params": [String: Any]()],
    ])
    processor.setShownSize(size(32, 32))
    let drawn = processor.process(makeFrame { x, _ in UInt8(40 + x * 2) }, timeUs: 0)
    precondition(dimensions(of: drawn) == size(32, 32))
    // The smaller output samples the full-size gradient, rather than
    // copying just its top-left quarter or losing the earlier inversion.
    precondition(abs(Int(shade(of: drawn, x: 5, y: 5)) - 194) <= 1)
    precondition(abs(Int(shade(of: drawn, x: 25, y: 5)) - 114) <= 1)
    processor.dispose()
  }

  /// Earlier frames are kept at the frame's size, whatever size effects are
  /// drawn at, so an effect comparing the frame with them sees the same
  /// detail in both, and a new shown size keeps them.
  private static func earlierFramesKeepTheFramesSize() {
    let effect = InvertingMetalEffect(historyOffsetsUs: [33_333])
    VideoFrameEffects.register("test.invert.history") { _ in effect }
    let processor = VideoFrameEffectProcessor()
    processor.setEffects([["id": "test.invert.history", "params": [String: Any]()]])
    processor.setShownSize(size(32, 32))
    let frame = makeFrame { _, _ in 40 }
    _ = processor.process(frame, timeUs: 0)
    _ = processor.process(frame, timeUs: 33_333)
    precondition(
      effect.received.last?.earlier == [64], "\(String(describing: effect.received.last))")
    precondition(effect.received.last?.target == size(32, 32))

    processor.setShownSize(size(48, 48))
    _ = processor.process(frame, timeUs: 66_667)
    precondition(effect.received.last?.earlier == [64], "dropped the earlier frames")
    precondition(effect.received.last?.target == size(48, 48))
    processor.dispose()
  }

  /// Core Image draws the effects Metal cannot at the frame's size, as the
  /// export does.
  private static func coreImageEffectsKeepTheFramesSize() {
    VideoFrameEffects.register("test.dim") { _ in DimEffect() }
    let processor = VideoFrameEffectProcessor()
    processor.setEffects([["id": "test.dim", "params": [String: Any]()]])
    processor.setShownSize(size(16, 16))
    let drawn = processor.process(makeFrame { _, _ in 200 }, timeUs: 0)
    precondition(dimensions(of: drawn) == size(64, 64), "drawn at \(dimensions(of: drawn))")
    precondition(shade(of: drawn, x: 5, y: 5) < 150, "the effect was not drawn")
    processor.dispose()
  }

  /// One effect whose detail would not survive the smaller size keeps every
  /// effect drawn with it at the frame's size.
  private static func anEffectThatCannotBeDrawnSmallerKeepsTheFramesSize() {
    let fine = InvertingMetalEffect(drawsSmaller: false)
    VideoFrameEffects.register("test.invert.fine") { _ in fine }
    VideoFrameEffects.register("test.invert") { _ in InvertingMetalEffect() }
    let processor = VideoFrameEffectProcessor()
    processor.setEffects([
      ["id": "test.invert", "params": [String: Any]()],
      ["id": "test.invert.fine", "params": [String: Any](), "startUs": 100_000],
    ])
    processor.setShownSize(size(32, 32))
    let frame = makeFrame { _, _ in 40 }
    let alone = processor.process(frame, timeUs: 0)
    precondition(dimensions(of: alone) == size(32, 32), "drawn at \(dimensions(of: alone))")
    let together = processor.process(frame, timeUs: 133_333)
    precondition(
      dimensions(of: together) == size(64, 64), "drawn at \(dimensions(of: together))")
    // Inverted twice.
    precondition(abs(Int(shade(of: together, x: 5, y: 5)) - 40) <= 1)
    precondition(fine.received.last?.target == size(64, 64))
    processor.dispose()
  }

  private static func dimensions(of buffer: CVPixelBuffer) -> CGSize {
    size(CGFloat(CVPixelBufferGetWidth(buffer)), CGFloat(CVPixelBufferGetHeight(buffer)))
  }

  /// Display ticks arrive a little early or late. A spacing equal to a whole
  /// number of display periods lets that decide whether a redraw lands on a
  /// tick or the one after, which measured 23 to 26 redraws a second rather
  /// than 30.
  private static func redrawsOverAHeldFrameKeepASteadyThirtyFramesASecond() {
    for displayHz in [60.0, 90.0, 120.0] {
      let perSecond = redrawsPerSecond(displayHz: displayHz, jitterUs: 1_000)
      precondition(
        abs(perSecond - 30) <= 1, "\(perSecond) redraws a second at \(displayHz) Hz")
    }
  }

  /// Redraws a second over a frame held for ten seconds, with every display
  /// tick off by up to `jitterUs` either way.
  private static func redrawsPerSecond(displayHz: Double, jitterUs: Int64) -> Double {
    let seconds: Int64 = 10
    var seed: UInt64 = 42
    func jitter() -> Int64 {
      seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return Int64(seed >> 33) % (2 * jitterUs + 1) - jitterUs
    }
    var drawnUs: Int64 = 0
    var redraws = 0
    var tick = 1.0
    while true {
      let nowUs = Int64((tick * 1_000_000 / displayHz).rounded()) + jitter()
      if nowUs > seconds * 1_000_000 { break }
      if let redrawUs = HeldFrameEffects.redrawTimeUs(heldUs: 0, drawnUs: drawnUs, nowUs: nowUs) {
        drawnUs = redrawUs
        redraws += 1
      }
      tick += 1
    }
    return Double(redraws) / Double(seconds)
  }

  /// With nothing new from the output, effects are drawn again over the frame
  /// on screen, but not before it counts as held and not on every tick.
  private static func heldFramesAreRedrawnOnlyOnceHeldAndDue() {
    let heldUs: Int64 = 1_000_000
    let after = HeldFrameEffects.afterUs
    let interval = HeldFrameEffects.intervalUs

    // A frame still inside the time any ordinary frame stands is not held.
    precondition(
      HeldFrameEffects.redrawTimeUs(
        heldUs: heldUs, drawnUs: heldUs, nowUs: heldUs + after - 1) == nil)
    // The moment it is, effects are drawn at the clock's time.
    precondition(
      HeldFrameEffects.redrawTimeUs(
        heldUs: heldUs, drawnUs: heldUs, nowUs: heldUs + after) == heldUs + after)

    // Drawn a moment ago over a held frame: wait out the spacing.
    let drawnUs = heldUs + 3 * after
    precondition(
      HeldFrameEffects.redrawTimeUs(
        heldUs: heldUs, drawnUs: drawnUs, nowUs: drawnUs + interval - 1) == nil)
    precondition(
      HeldFrameEffects.redrawTimeUs(
        heldUs: heldUs, drawnUs: drawnUs, nowUs: drawnUs + interval) == drawnUs + interval)
  }

  /// A still is one sample lasting its whole length. Drawn at its own time,
  /// effects over it stood still for that length, while the export kept
  /// them moving.
  private static func heldFramesAreDrawnAtTheClocksTime() {
    // A 30 fps frame shown a display tick late keeps its own time.
    precondition(
      HeldFrameEffects.timeUs(frameUs: 1_000_000, itemUs: 1_016_000, drawnUs: 966_667)
        == 1_000_000)
    // Half a second into a still, as after a paused seek into it.
    precondition(
      HeldFrameEffects.timeUs(frameUs: 2_000_000, itemUs: 2_500_000, drawnUs: nil)
        == 2_500_000)
    // The frame after a hold, decoded late: behind the last redraw over the
    // still, so its own time would make the effects start over.
    precondition(
      HeldFrameEffects.timeUs(frameUs: 3_000_000, itemUs: 3_040_000, drawnUs: 3_020_000)
        == 3_040_000)
    // After a flush nothing was drawn yet, and an earlier frame is a real
    // jump back.
    precondition(
      HeldFrameEffects.timeUs(frameUs: 1_000_000, itemUs: 1_010_000, drawnUs: nil)
        == 1_000_000)
    // So is one behind what was drawn while the clock is behind it too, a
    // seek back: the effects have to start over, not carry on from the clock.
    precondition(
      HeldFrameEffects.timeUs(frameUs: 1_000_000, itemUs: 1_010_000, drawnUs: 5_000_000)
        == 1_000_000)

    // A frame is held from the moment it is `afterUs` late, not a microsecond
    // before.
    let after = HeldFrameEffects.afterUs
    precondition(
      HeldFrameEffects.timeUs(frameUs: 1_000_000, itemUs: 1_000_000 + after - 1, drawnUs: nil)
        == 1_000_000)
    precondition(
      HeldFrameEffects.timeUs(frameUs: 1_000_000, itemUs: 1_000_000 + after, drawnUs: nil)
        == 1_000_000 + after)

    // Behind the last draw, the clock takes over once it has caught up with
    // that draw, not before.
    precondition(
      HeldFrameEffects.timeUs(frameUs: 3_000_000, itemUs: 3_020_000, drawnUs: 3_020_000)
        == 3_020_000)
    precondition(
      HeldFrameEffects.timeUs(frameUs: 3_000_000, itemUs: 3_019_999, drawnUs: 3_020_000)
        == 3_000_000)
    // A frame at exactly the last draw is not behind it.
    precondition(
      HeldFrameEffects.timeUs(frameUs: 3_000_000, itemUs: 3_030_000, drawnUs: 3_000_000)
        == 3_000_000)
  }

  /// A decode that fails reports an invalid time for the frame it could not
  /// make. Converting its NaN seconds to an integer used to end the process.
  private static func decodingFromAnAssetThatFailsCompletesTheFill() {
    VideoFrameEffects.register("test.history") { _ in HistoryEffect() }
    let processor = VideoFrameEffectProcessor()
    // The processor holds the item weakly, so the test keeps it alive.
    let item = AVPlayerItem(
      url: URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("missing_\(UUID().uuidString).mp4"))
    processor.playerItem = item
    var filled = false
    processor.onHistoryFilled = { filled = true }
    processor.setEffects([["id": "test.history", "params": [String: Any]()]])

    var buffer: CVPixelBuffer?
    CVPixelBufferCreate(nil, 64, 64, kCVPixelFormatType_32BGRA, nil, &buffer)
    _ = processor.process(buffer!, timeUs: 1_000_000)

    let deadline = Date().addingTimeInterval(10)
    while !filled, Date() < deadline {
      RunLoop.main.run(until: Date().addingTimeInterval(0.05))
    }
    precondition(filled, "the failed decode never completed its fill")
    processor.dispose()
    withExtendedLifetime(item) {}
  }

  /// Creating the context sets up Metal on the main thread, so a player that
  /// never draws an effect, like every feed player, must not make one.
  private static func aPlayerWithoutEffectsNeverCreatesARenderContext() {
    var made = 0
    let processor = VideoFrameEffectProcessor(makeContext: {
      made += 1
      return VideoFrameEffectProcessor.makeRenderContext()
    })
    let frame = makeFrame()
    _ = processor.process(frame, timeUs: 0)
    processor.setEffects([])
    for timeUs in stride(from: Int64(33_333), to: 200_000, by: 33_333) {
      precondition(processor.process(frame, timeUs: timeUs) === frame)
    }
    processor.reset()
    processor.dispose()
    precondition(made == 0, "a player without effects created \(made) render contexts")
  }

  /// The first frame an effect is drawn on makes the context, and the frames
  /// after it reuse that one.
  private static func theRenderContextIsCreatedOnceWhenAnEffectIsFirstDrawn() {
    VideoFrameEffects.register("test.dim") { _ in DimEffect() }
    var made = 0
    let processor = VideoFrameEffectProcessor(makeContext: {
      made += 1
      return VideoFrameEffectProcessor.makeRenderContext()
    })
    processor.setEffects([["id": "test.dim", "params": [String: Any]()]])
    precondition(made == 0, "setting an effect created a render context before any frame")

    let frame = makeFrame()
    for timeUs in stride(from: Int64(0), to: 200_000, by: 33_333) {
      precondition(processor.process(frame, timeUs: timeUs) !== frame, "the effect was not drawn")
    }
    precondition(made == 1, "drawing six frames created \(made) render contexts")
    processor.dispose()
  }

  /// An effect that compares the frame with an earlier one needs that frame
  /// whole: a smaller copy has lost the fine detail, which then counts as
  /// change. The export keeps each effect's earlier frames at its own size,
  /// so the preview does too, even while an effect that asks for smaller
  /// ones is set for a later part of the video.
  private static func eachEffectGetsEarlierFramesAtTheSizeItAsksFor() {
    let whole = RecordingEffect(scale: 1)
    let half = RecordingEffect(scale: 0.5)
    VideoFrameEffects.register("test.whole") { _ in whole }
    VideoFrameEffects.register("test.half") { _ in half }
    let processor = VideoFrameEffectProcessor()
    processor.setEffects([
      ["id": "test.whole", "params": [String: Any](), "startUs": 0, "endUs": 1_000_000],
      ["id": "test.half", "params": [String: Any](), "startUs": 0],
    ])

    // A still picture with detail one pixel fine: black and white columns.
    let still = makeFrame { x, _ in x % 2 == 0 ? 0 : 255 }
    for timeUs in stride(from: Int64(0), through: 100_000, by: 33_333) {
      _ = processor.process(still, timeUs: timeUs)
    }

    let context = CIContext(options: [.workingColorSpace: NSNull()])
    func columns(_ image: CIImage?) -> [UInt8] {
      guard let image else { preconditionFailure("no earlier frame") }
      var pixels = [UInt8](repeating: 0, count: 64 * 64 * 4)
      context.render(
        image, toBitmap: &pixels, rowBytes: 64 * 4,
        bounds: CGRect(x: 0, y: 0, width: 64, height: 64), format: .BGRA8, colorSpace: nil)
      return (0..<64).map { pixels[(32 * 64 + $0) * 4] }
    }
    let sharp = columns(whole.received.first ?? nil)
    for x in 0..<64 {
      precondition(
        abs(Int(sharp[x]) - (x % 2 == 0 ? 0 : 255)) <= 2,
        "the whole-size effect got a blurred earlier frame: column \(x) is \(sharp[x])")
    }
    let soft = columns(half.received.first ?? nil)
    precondition(
      soft[10...50].allSatisfy { abs(Int($0) - 128) <= 40 },
      "the half-size effect did not get its smaller copy: \(soft[10...50])")
    processor.dispose()
  }

  /// An effect with `shapeMasks` is drawn through the mask the app
  /// registered, timed from the effect's start; without one it covers the
  /// whole frame.
  private static func aMaskedEffectShowsWhereItsMaskLetsItThrough() {
    VideoFrameEffects.register("test.dim") { _ in DimEffect() }
    let masked: [[String: Any]] = [
      [
        "id": "test.dim", "startUs": 100_000,
        "shapeMasks": [["fromUs": 100_000, "shapeMask": ["shape": "ellipse"]]],
      ]
    ]
    let frame = makeFrame { _, _ in 200 }

    let unregistered = VideoFrameEffectProcessor()
    unregistered.setEffects(masked)
    let whole = unregistered.process(frame, timeUs: 150_000)
    precondition(shade(of: whole, x: 10, y: 32) < 150, "without a mask the effect was not drawn")
    unregistered.dispose()

    let mask = LeftHalfHiddenMask()
    VideoFrameEffects.registerMasks { _ in mask }
    let processor = VideoFrameEffectProcessor()
    processor.setEffects(masked)
    let output = processor.process(frame, timeUs: 150_000)
    precondition(shade(of: output, x: 10, y: 32) == 200, "the mask did not hide the effect")
    precondition(shade(of: output, x: 54, y: 32) < 150, "the mask hid the effect everywhere")
    precondition(mask.keyframeTimesUs == [50_000], "keyframes at \(mask.keyframeTimesUs)")
    processor.dispose()
  }

  /// Each piece of an effect's mask holds from its `fromUs` until the next
  /// one, and the first one also before it starts.
  private static func aMaskPieceHoldsUntilTheNextOne() {
    let pieces: [Int64?] = [nil, 1_000_000, 2_500_000]
    precondition(VideoFrameEffectProcessor.maskPiece(in: pieces, atUs: 0) == 0)
    precondition(VideoFrameEffectProcessor.maskPiece(in: pieces, atUs: 999_999) == 0)
    precondition(VideoFrameEffectProcessor.maskPiece(in: pieces, atUs: 1_000_000) == 1)
    precondition(VideoFrameEffectProcessor.maskPiece(in: pieces, atUs: 2_499_999) == 1)
    precondition(VideoFrameEffectProcessor.maskPiece(in: pieces, atUs: 9_000_000) == 2)
    precondition(VideoFrameEffectProcessor.maskPiece(in: [1_000_000], atUs: 900_000) == 0)
    precondition(VideoFrameEffectProcessor.maskPiece(in: [], atUs: 900_000) == nil)
  }

  /// The blue channel of the pixel at `x`, `y` of a BGRA `buffer`.
  private static func shade(of buffer: CVPixelBuffer, x: Int, y: Int) -> UInt8 {
    CVPixelBufferLockBaseAddress(buffer, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
    let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
    return base[y * CVPixelBufferGetBytesPerRow(buffer) + x * 4]
  }

  /// A 64×64 frame whose blue, green and red are `shade(x, y)`, first row at
  /// the top.
  private static func makeFrame(_ shade: (Int, Int) -> UInt8) -> CVPixelBuffer {
    let buffer = makeFrame()
    CVPixelBufferLockBaseAddress(buffer, [])
    let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
    let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
    for y in 0..<64 {
      for x in 0..<64 {
        let value = shade(x, y)
        let pixel = base + y * rowBytes + x * 4
        pixel[0] = value
        pixel[1] = value
        pixel[2] = value
        pixel[3] = 255
      }
    }
    CVPixelBufferUnlockBaseAddress(buffer, [])
    return buffer
  }

  /// A 64×64 BGRA frame backed by an IOSurface, as the player's are, so Metal
  /// can read it.
  private static func makeFrame() -> CVPixelBuffer {
    var buffer: CVPixelBuffer?
    let attributes: [String: Any] = [
      kCVPixelBufferIOSurfacePropertiesKey as String: [:],
      kCVPixelBufferMetalCompatibilityKey as String: true,
    ]
    CVPixelBufferCreate(
      nil, 64, 64, kCVPixelFormatType_32BGRA, attributes as CFDictionary, &buffer)
    return buffer!
  }
}
