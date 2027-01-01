import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import Metal
import divine_video_player
import pro_video_editor

#if os(iOS)
  import Flutter
#else
  import FlutterMacOS
#endif

/// An effect Divine draws with one Metal compute shader over the current
/// frame, in the export (pro_video_editor) and in the editor preview
/// (divine_video_player) alike.
///
/// No stock Core Image filter draws these effects, and runtime-compiled Core
/// Image Metal kernels need an A13 or later, so ``ShaderVideoEffectKernel``
/// runs a plain Metal compute shader on the frame instead, as
/// `DropsVideoEffect` does. Plain Metal compiles on every device. The export
/// runs that kernel inside Core Image; the preview encodes the same kernel
/// straight into Metal through ``encode(_:on:)``, which skips the copies Core
/// Image makes around every effect (see `MetalVideoFrameEffect`).
///
/// Each subclass's kernel is the Android effect's fragment shader of the same
/// name, line for line, and the picker tile's `shaders/<name>.frag`.
///
/// A subclass that asks for earlier frames, through ``historyOffsetsUs``, gets
/// them as further textures after ``textures()``, newest first, each at
/// ``historyScale`` of the frame's size. One the clip has not played far
/// enough back for yet is the current frame, as on Android.
class ShaderVideoEffect: CustomVideoEffectRenderer, MetalVideoFrameEffect {
  /// The intensity a new effect starts at, as in the Dart editor.
  static let defaultIntensity = 0.7

  /// The earlier frames the kernel reads; none by default.
  var historyOffsetsUs: [Int64] { [] }

  /// The size the earlier frames are kept and read at, relative to the
  /// frame.
  var historyScale: Double { 1 }

  /// Whether the next newer frame stands in for one the clip has not played far
  /// enough back for yet, rather than the current frame: for an effect that
  /// looks for movement between the earlier frames, and would find some between
  /// a small copy and the sharp current frame.
  var repeatsNewer: Bool { false }

  private let function: String
  private let source: String

  /// An effect drawn by the kernel `function` in `source`.
  init(function: String, source: String) {
    self.function = function
    self.source = source
  }

  /// Reads `intensity` from `params`, clamped to 0–1.
  static func readIntensity(_ params: [String: Any]) -> Double {
    min(1, max(0, (params["intensity"] as? NSNumber)?.doubleValue ?? defaultIntensity))
  }

  /// Reads the number `key` from `params`, clamped to `range`, or `fallback`
  /// when it is missing. The Dart effect settings catalog stores each setting
  /// with the same range and default.
  static func readNumber(
    _ params: [String: Any], _ key: String, fallback: Double, in range: ClosedRange<Double>
  ) -> Double {
    guard let value = (params[key] as? NSNumber)?.doubleValue, !value.isNaN else {
      return fallback
    }
    return min(range.upperBound, max(range.lowerBound, value))
  }

  /// Where the effect sits, from `centerX` and `centerY`: shares of the
  /// frame's width from its left edge and of its height from its top edge,
  /// the middle unless the user moved it.
  static func readCenter(_ params: [String: Any]) -> [Double] {
    [
      readNumber(params, "centerX", fallback: 0.5, in: 0...1),
      readNumber(params, "centerY", fallback: 0.5, in: 0...1),
    ]
  }

  /// Reads the colour `key` from `params`, an ARGB integer, as red, green and
  /// blue from 0 to 1, or those of `fallback` when it is missing.
  static func readColor(_ params: [String: Any], _ key: String, fallback: Int64) -> [Double] {
    let argb = (params[key] as? NSNumber)?.int64Value ?? fallback
    return [16, 8, 0].map { Double((argb >> $0) & 0xFF) / 255 }
  }

  /// The cosine and sine of `degrees`.
  static func turn(degrees: Double) -> [Double] {
    let radians = degrees * .pi / 180
    return [cos(radians), sin(radians)]
  }

  /// `direction`: -1 for an effect the user turned the other way, 1
  /// otherwise.
  static func readDirection(_ params: [String: Any]) -> Double {
    ((params["direction"] as? NSNumber)?.doubleValue ?? 1) < 0 ? -1 : 1
  }

  /// The Flutter asset `asset`, such as a glyph atlas, read into an image of
  /// exactly the values its PNG holds, or `nil` when the app does not carry
  /// it.
  static func assetImage(_ asset: String) -> CIImage? {
    let key = FlutterDartProject.lookupKey(forAsset: asset)
    guard
      let url = [Bundle.main, Bundle(identifier: "io.flutter.flutter.app")]
        .lazy
        .compactMap({ $0?.url(forResource: key, withExtension: nil) })
        .first
    else { return nil }
    return exactImage(at: url)
  }

  /// Reads a PNG without a colour profile into an image of exactly the values
  /// it holds.
  ///
  /// It is drawn into a bitmap of its own colour space, so Core Graphics
  /// converts nothing, and the image is made without a colour space, so Core
  /// Image converts nothing either.
  static func exactImage(at url: URL) -> CIImage? {
    CGImageSourceCreateWithURL(url as CFURL, nil).flatMap(exactImage)
  }

  /// Reads the PNG `data` into an image of exactly the values it holds, as
  /// ``exactImage(at:)`` reads a file.
  static func exactImage(data: Data) -> CIImage? {
    CGImageSourceCreateWithData(data as CFData, nil).flatMap(exactImage)
  }

  private static func exactImage(_ source: CGImageSource) -> CIImage? {
    guard let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
      let space = image.colorSpace,
      let context = CGContext(
        data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
        bytesPerRow: image.width * 4, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
      let pixels = context.data
    else { return nil }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return CIImage(
      bitmapData: Data(bytes: pixels, count: image.width * image.height * 4),
      bytesPerRow: image.width * 4,
      size: CGSize(width: image.width, height: image.height),
      format: .RGBA8,
      colorSpace: nil)
  }

  /// The values the kernel reads after the frame's layout, for a frame
  /// `effectTimeUs` after the effect started, or `nil` to leave the frame as
  /// it is.
  func values(effectTimeUs: Int64) -> [Double]? { nil }

  /// Images the kernel reads besides the frame, each whole, bound as its
  /// textures 2 and up; none by default.
  func textures() -> [CIImage] { [] }

  /// Passes the kernel runs before its own, each into a texture of its own,
  /// for a frame of `width` by `height` pixels; none by default. See
  /// ``ShaderVideoEffectKernel/Pass``.
  func passes(width: Int, height: Int) -> [ShaderVideoEffectKernel.Pass] { [] }

  func render(_ frame: CustomVideoEffectFrame) -> CIImage {
    draw(frame.image, history: frame.history, effectTimeUs: frame.effectTimeUs)
  }

  func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
    -> CIImage
  {
    draw(image, history: history, effectTimeUs: effectTimeUs)
  }

  /// The textures the passes write, kept between frames for the preview.
  private var passTextures: [MTLTexture] = []

  /// Every kernel measures in the frame's pixels through `pixelOf`, `tap`
  /// and `earlierAt`, so the preview may draw it at the size the video shows
  /// at. An effect whose detail is finer than a pixel of that smaller
  /// picture says otherwise; `MetalPreviewEffectTests` compares each one.
  var drawsSmaller: Bool { true }

  /// Encodes the kernel and its passes for the editor preview, binding the
  /// same textures and values ``render(_:history:timeUs:effectTimeUs:)``
  /// hands it through Core Image. Throws when an image it reads, a pass
  /// texture or a kernel cannot be set up.
  func encode(_ frame: MetalVideoFrame, on commandBuffer: MTLCommandBuffer) throws -> Bool {
    guard let values = values(effectTimeUs: frame.effectTimeUs) else { return false }
    var extras: [MTLTexture] = []
    for image in textures() {
      guard let texture = frame.texture(image) else {
        throw ShaderVideoEffectKernel.Failure.noTexture
      }
      extras.append(texture)
    }
    extras += Self.boundHistory(
      frame.history, count: historyOffsetsUs.count, current: frame.source,
      repeatsNewer: repeatsNewer)
    // The kernel draws in the frame's pixels however small the textures are,
    // as the export does, so it looks the same at the preview's size.
    let width = Int(frame.size.width)
    let height = Int(frame.size.height)
    let extent = CGRect(x: 0, y: 0, width: width, height: height)
    try ShaderVideoEffectKernel.encode(
      function: function, code: source, settings: values,
      extent: extent, outputOrigin: .zero, inputRegion: extent,
      pixelScale: ShaderVideoEffectKernel.pixelScale(of: frame),
      source: frame.source, target: frame.target, extras: extras,
      passes: passes(width: width, height: height),
      passTexture: { [self] index, pass in
        try passTexture(index, pass, device: commandBuffer.device)
      },
      on: commandBuffer)
    return true
  }

  private func passTexture(
    _ index: Int, _ pass: ShaderVideoEffectKernel.Pass, device: MTLDevice
  ) throws -> MTLTexture {
    if index < passTextures.count, passTextures[index].width == pass.width,
      passTextures[index].height == pass.height
    {
      return passTextures[index]
    }
    let texture = try ShaderVideoEffectKernel.makePassTexture(pass, device: device)
    if index < passTextures.count {
      passTextures[index] = texture
    } else {
      passTextures.append(texture)
    }
    return texture
  }

  private func draw(_ image: CIImage, history: [CIImage?], effectTimeUs: Int64) -> CIImage {
    let extent = image.extent
    guard !extent.isEmpty, !extent.isInfinite, let values = values(effectTimeUs: effectTimeUs)
    else { return image }
    let textures = textures() + earlier(image, history)
    let passes = passes(width: Int(extent.width), height: Int(extent.height))
    do {
      return try ShaderVideoEffectKernel.apply(
        withExtent: extent,
        inputs: [image] + textures,
        arguments: [
          ShaderVideoEffectKernel.extentKey: CIVector(cgRect: extent),
          ShaderVideoEffectKernel.functionKey: function,
          ShaderVideoEffectKernel.sourceKey: source,
          ShaderVideoEffectKernel.valuesKey: values,
          ShaderVideoEffectKernel.texturesKey: textures.map { CIVector(cgRect: $0.extent) },
          ShaderVideoEffectKernel.passesKey: passes.map(\.function),
          ShaderVideoEffectKernel.passSizesKey: passes.map {
            CIVector(x: CGFloat($0.width), y: CGFloat($0.height))
          },
        ])
    } catch {
      // Only malformed arguments throw here, and these are always complete.
      return image
    }
  }

  /// One image per ``historyOffsetsUs``, newest first, scaled down to
  /// ``historyScale``: the earlier frame, or `image` where there is none.
  ///
  /// The earlier frames arrive scaled back up to the frame's extent; scaling
  /// them down again hands the kernel the small copy instead of a full-size
  /// one rendered from it.
  private func earlier(_ image: CIImage, _ history: [CIImage?]) -> [CIImage] {
    let scale = CGFloat(min(1, max(0.05, historyScale)))
    return Self.boundHistory(
      history, count: historyOffsetsUs.count, current: image, repeatsNewer: repeatsNewer
    ).map { frame in
      scale < 1 ? frame.transformed(by: CGAffineTransform(scaleX: scale, y: scale)) : frame
    }
  }

  /// What the kernel reads for `count` earlier frames, newest first: the
  /// `current` frame stands in for a missing one in `history`, or with
  /// `repeatsNewer` the next newer one there is.
  static func boundHistory<T>(
    _ history: [T?], count: Int, current: T, repeatsNewer: Bool
  ) -> [T] {
    var standIn = current
    return (0..<count).map { k in
      let frame = (k < history.count ? history[k] : nil) ?? standIn
      if repeatsNewer { standIn = frame }
      return frame
    }
  }
}

/// How far an effect has faded in or out at a moment of its window, from 0
/// (none of it) to 1 (all of it), read from the `fadeInUs`, `fadeOutUs` and
/// `durationUs` params the Dart editor adds to an effect that fades (#11690),
/// times how loud the sound it follows is (#11693).
///
/// The effect's strength rises along an ease-in-out curve over the first
/// `fadeInUs` of its window and falls back over the last `fadeOutUs` of its
/// `durationUs`; fades that together outlast the window shrink in proportion
/// until they meet. Without a window length a fade out is dropped, and
/// without any fade it stays at 1. The Android `EffectFade` and
/// pro_video_editor's built-in effects ramp along the same curve.
///
/// An effect that follows the sound also gets `soundLevels`, the share of its
/// strength the sound leaves it from 0 to 1, one every `soundLevelStepUs` of
/// its window from its start, and is scaled by them on a straight line
/// between two; past the last one it keeps the last.
struct EffectFade {
  static let fadeInParam = "fadeInUs"
  static let fadeOutParam = "fadeOutUs"
  static let durationParam = "durationUs"
  static let soundLevelsParam = "soundLevels"
  static let soundLevelStepParam = "soundLevelStepUs"

  private let inUs: Double
  private let outUs: Double
  private let durationUs: Double
  private let levels: [Double]?
  private let levelStepUs: Double

  init(
    fadeInUs: Double, fadeOutUs: Double, durationUs: Double,
    soundLevels: [Double]? = nil, soundLevelStepUs: Double = 0
  ) {
    var fadeIn = fadeInUs.isFinite ? max(0, fadeInUs) : 0
    var fadeOut = fadeOutUs.isFinite ? max(0, fadeOutUs) : 0
    let duration = durationUs.isFinite ? max(0, durationUs) : 0
    // A fade out needs to know where the window ends.
    if duration <= 0 { fadeOut = 0 }
    let total = fadeIn + fadeOut
    if duration > 0, total > duration {
      fadeIn *= duration / total
      fadeOut *= duration / total
    }
    inUs = fadeIn
    outUs = fadeOut
    self.durationUs = duration
    let hasLevels =
      soundLevels.map { !$0.isEmpty } == true && soundLevelStepUs.isFinite && soundLevelStepUs > 0
    levels = hasLevels ? soundLevels : nil
    levelStepUs = soundLevelStepUs
  }

  /// The fade in `params`; one that ``isNone`` when they hold none.
  static func read(_ params: [String: Any]) -> EffectFade {
    func number(_ key: String) -> Double { (params[key] as? NSNumber)?.doubleValue ?? 0 }
    return EffectFade(
      fadeInUs: number(fadeInParam),
      fadeOutUs: number(fadeOutParam),
      durationUs: number(durationParam),
      soundLevels: levels(params[soundLevelsParam]),
      soundLevelStepUs: number(soundLevelStepParam))
  }

  /// The levels a channel sends, a list of numbers.
  private static func levels(_ value: Any?) -> [Double]? {
    (value as? [Any])?.map { ($0 as? NSNumber)?.doubleValue ?? 0 }
  }

  /// Whether the effect always shows at full strength.
  var isNone: Bool { inUs <= 0 && outUs <= 0 && levels == nil }

  /// The share of the effect's strength `effectTimeUs` after its window
  /// started.
  func at(_ effectTimeUs: Int64) -> Double {
    if isNone { return 1 }
    let t = Double(effectTimeUs)
    var x = 1.0
    if inUs > 0 { x = min(x, t / inUs) }
    if outUs > 0 { x = min(x, (durationUs - t) / outUs) }
    x = min(1, max(0, x))
    return x * x * (3 - 2 * x) * level(at: t)
  }

  /// How loud the sound the effect follows is `t` µs into its window; 1
  /// without one.
  private func level(at t: Double) -> Double {
    guard let levels else { return 1 }
    let position = min(Double(levels.count - 1), max(0, t / levelStepUs))
    let index = Int(position)
    let next = min(index + 1, levels.count - 1)
    let level = levels[index] + (levels[next] - levels[index]) * (position - Double(index))
    return min(1, max(0, level))
  }
}

/// Where an effect's centre is at each moment of its window, in shares of the
/// frame's width from its left edge and of its height from its top edge.
///
/// It sits where `centerX` and `centerY` put it, unless its centre follows an
/// object tracked in the video (#11691): then the Dart editor adds
/// `centerPath`, the centre's two shares one place after the other, one place
/// every `centerPathStepUs` of the window from its start, and the centre moves
/// between two on a straight line; past the last one it keeps the last, as
/// ``EffectFade`` does with the sound's levels. Mirrors the Kotlin
/// `EffectCenter`.
struct EffectCenter {
  static let pathParam = "centerPath"
  static let pathStepParam = "centerPathStepUs"

  private let fixed: [Double]
  private let path: [Double]?
  private let stepUs: Double

  init(fixed: [Double], path: [Double]? = nil, stepUs: Double = 0) {
    self.fixed = fixed
    let readable =
      path.map { $0.count >= 2 && $0.count % 2 == 0 } == true && stepUs.isFinite && stepUs > 0
    self.path = readable ? path : nil
    self.stepUs = stepUs
  }

  /// The centre in `params`: on its `centerPath` when it follows an object,
  /// and otherwise at `fixed`, `centerX` and `centerY` by default.
  static func read(_ params: [String: Any], fixed: [Double]? = nil) -> EffectCenter {
    EffectCenter(
      fixed: fixed ?? ShaderVideoEffect.readCenter(params),
      path: (params[pathParam] as? [Any])?.map { ($0 as? NSNumber)?.doubleValue ?? 0.5 },
      stepUs: (params[pathStepParam] as? NSNumber)?.doubleValue ?? 0)
  }

  /// Whether the centre moves over the window.
  var moves: Bool { path != nil }

  /// Where the centre is `effectTimeUs` after the effect's window started.
  func at(_ effectTimeUs: Int64) -> [Double] {
    guard let path else { return fixed }
    let last = path.count / 2 - 1
    let position = min(Double(last), max(0, Double(effectTimeUs) / stepUs))
    let index = Int(position)
    let next = min(index + 1, last)
    let t = position - Double(index)
    return [0, 1].map { axis in
      let from = path[2 * index + axis]
      return min(1, max(0, from + (path[2 * next + axis] - from) * t))
    }
  }
}

/// Runs one of Divine's effect shaders on the frame's Metal texture, as a node
/// of the Core Image graph the preview and the export already render.
///
/// The shader's buffer holds the frame's layout in its first three `float4`s,
/// which ``prelude``'s `frameOf` and `pixelOf` read, and the effect's own
/// values from the fourth on. The frame is texture 0 and the output texture
/// 1; any further inputs, such as a glyph atlas or earlier frames, follow
/// from texture 2, each whole and with its first row at the top, and after
/// them the textures of the effect's passes.
final class ShaderVideoEffectKernel: CIImageProcessorKernel {
  /// A kernel function run before the effect's own, over a texture of its
  /// own of `width` by `height` pixels with 8-bit channels, which the passes
  /// after it and the effect's kernel then read.
  ///
  /// It reads the frame as texture 0, as the effect's kernel does, writes
  /// its texture as texture 1, reads the effect's further inputs, such as
  /// earlier frames, from texture 2 on, as the effect's kernel does, and the
  /// earlier passes' textures after them, with the same buffer of values.
  /// Every run of the effect's kernel runs its passes first, in the same
  /// command buffer.
  struct Pass {
    let function: String
    let width: Int
    let height: Int
  }

  static let extentKey = "extent"
  /// The name of the kernel function to run.
  static let functionKey = "function"
  /// The Metal source the function is in, without ``prelude``.
  static let sourceKey = "source"
  /// The effect's own values.
  static let valuesKey = "values"
  /// The extents of the inputs after the frame, as `CIVector`s.
  static let texturesKey = "textures"
  /// The functions of the effect's passes, in order; see ``Pass``.
  static let passesKey = "passes"
  /// The sizes of the passes' textures, as `CIVector`s of a width and a
  /// height.
  static let passSizesKey = "passSizes"

  enum Failure: Error {
    /// The context rendering the frame does not run on Metal.
    case noMetal
    case missingFunction
    /// A pass's texture, or an image the kernel reads, could not be created.
    case noTexture
    /// The command buffer would not make a compute encoder.
    case noEncoder
  }

  private struct PipelineKey: Hashable {
    let device: ObjectIdentifier
    let function: String
  }

  /// Guards ``pipelines``, and is never held while a kernel compiles: every
  /// frame of every effect takes it.
  private static let lock = NSLock()
  private static var pipelines: [PipelineKey: MTLComputePipelineState] = [:]

  /// Lets one kernel compile at a time, so none compiles twice.
  private static let compileLock = NSLock()

  /// Compiles the prepared kernels one after another, as ``compileLock`` allows
  /// no more anyway. On a global queue every waiting kernel held a thread, and the
  /// hundred or so prepared at launch used up all the system allows, so
  /// unrelated background work stood still until enough were compiled.
  private static let prepareQueue = DispatchQueue(
    label: "co.openvine.shaderVideoEffect.prepare", qos: .utility)

  /// Compiles `function` for the default device in the background, so the
  /// first frame does not wait for it.
  static func prepare(function: String, source: String) {
    prepareQueue.async {
      guard let device = MTLCreateSystemDefaultDevice() else { return }
      _ = try? pipeline(for: device, function: function, source: source)
    }
  }

  // Half floats keep the frame's precision, and every Apple GPU filters them;
  // 32-bit float textures are not filterable on all of them.
  override class func formatForInput(at input: Int32) -> CIFormat { .RGBAh }

  override class var outputFormat: CIFormat { .RGBAh }

  /// The whole frame, as the effects sample the picture around each pixel,
  /// and the whole of each further input.
  override class func roi(forInput input: Int32, arguments: [String: Any]?, outputRect: CGRect)
    -> CGRect
  {
    if input > 0, let textures = arguments?[texturesKey] as? [CIVector],
      Int(input) <= textures.count
    {
      return textures[Int(input) - 1].cgRectValue
    }
    return (arguments?[extentKey] as? CIVector)?.cgRectValue ?? outputRect
  }

  override class func process(
    with inputs: [CIImageProcessorInput]?, arguments: [String: Any]?,
    output: CIImageProcessorOutput
  ) throws {
    guard let inputs, let input = inputs.first,
      let source = input.metalTexture,
      let target = output.metalTexture,
      let commandBuffer = output.metalCommandBuffer
    else { throw Failure.noMetal }
    guard let function = arguments?[functionKey] as? String,
      let code = arguments?[sourceKey] as? String,
      let settings = arguments?[valuesKey] as? [Double]
    else { return }
    let extent = (arguments?[extentKey] as? CIVector)?.cgRectValue ?? input.region
    let extras: [MTLTexture] = try inputs.dropFirst().map { extra in
      guard let texture = extra.metalTexture else { throw Failure.noMetal }
      return texture
    }
    let functions = arguments?[passesKey] as? [String] ?? []
    let sizes = arguments?[passSizesKey] as? [CIVector] ?? []
    let passes = zip(functions, sizes).map {
      Pass(function: $0, width: Int($1.x), height: Int($1.y))
    }
    try encode(
      function: function, code: code, settings: settings,
      extent: extent, outputOrigin: output.region.origin, inputRegion: input.region,
      source: source, target: target, extras: extras, passes: passes,
      passTexture: { _, pass in try makePassTexture(pass, device: commandBuffer.device) },
      on: commandBuffer)
  }

  /// A texture for `pass` to write and the kernels after it to read.
  static func makePassTexture(_ pass: Pass, device: MTLDevice) throws -> MTLTexture {
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .rgba8Unorm, width: pass.width, height: pass.height, mipmapped: false)
    descriptor.usage = [.shaderRead, .shaderWrite]
    descriptor.storageMode = .private
    guard let texture = device.makeTexture(descriptor: descriptor) else {
      throw Failure.noTexture
    }
    return texture
  }

  /// How many of the frame's pixels one pixel of `frame.target` spans
  /// across and up: 1 at the frame's size, more when the preview draws it
  /// smaller.
  static func pixelScale(of frame: MetalVideoFrame) -> CGSize {
    CGSize(
      width: frame.size.width / CGFloat(frame.target.width),
      height: frame.size.height / CGFloat(frame.target.height))
  }

  /// Encodes `function` from `code`, after `passes`, over `source` into
  /// `target`, with `extras` bound after them. `extent` is the frame's,
  /// `inputRegion` the part of it `source` holds and `outputOrigin` where
  /// `target` starts, all in the frame's pixels; `pixelScale` is how many of
  /// those one pixel of `target` spans (see ``pixelScale(of:)``). Encodes
  /// nothing when a kernel fails to build or a pass's texture cannot be
  /// created.
  static func encode(
    function: String, code: String, settings: [Double],
    extent: CGRect, outputOrigin: CGPoint, inputRegion: CGRect,
    pixelScale: CGSize = CGSize(width: 1, height: 1),
    source: MTLTexture, target: MTLTexture, extras: [MTLTexture], passes: [Pass],
    passTexture: (Int, Pass) throws -> MTLTexture,
    on commandBuffer: MTLCommandBuffer
  ) throws {
    var values: [Float] = [
      Float(extent.minX), Float(extent.minY), Float(extent.width), Float(extent.height),
      Float(outputOrigin.x), Float(outputOrigin.y),
      Float(inputRegion.minX), Float(inputRegion.minY),
      Float(inputRegion.width), Float(inputRegion.height),
      Float(pixelScale.width), Float(pixelScale.height),
    ]
    values += settings.map(Float.init)
    values += [Float](repeating: 0, count: (4 - values.count % 4) % 4)

    let device = commandBuffer.device
    let passPipelines = try passes.map {
      try pipeline(for: device, function: $0.function, source: code)
    }
    let main = try pipeline(for: device, function: function, source: code)
    let passTextures = try passes.enumerated().map { try passTexture($0.offset, $0.element) }
    var written: [MTLTexture] = []
    for (passPipeline, texture) in zip(passPipelines, passTextures) {
      try dispatch(
        passPipeline, on: commandBuffer,
        textures: [source, texture] + extras + written, values: &values)
      written.append(texture)
    }
    try dispatch(
      main, on: commandBuffer, textures: [source, target] + extras + written, values: &values)
  }

  /// Runs `pipeline` once for each pixel of `textures[1]`, its output, with
  /// `textures` bound in order and `values` as buffer 0.
  private static func dispatch(
    _ pipeline: MTLComputePipelineState, on commandBuffer: MTLCommandBuffer,
    textures: [MTLTexture], values: inout [Float]
  ) throws {
    guard let encoder = commandBuffer.makeComputeCommandEncoder() else {
      throw Failure.noEncoder
    }
    encoder.setComputePipelineState(pipeline)
    for (index, texture) in textures.enumerated() {
      encoder.setTexture(texture, index: index)
    }
    encoder.setBytes(&values, length: values.count * MemoryLayout<Float>.size, index: 0)
    let target = textures[1]
    let width = pipeline.threadExecutionWidth
    let height = max(1, pipeline.maxTotalThreadsPerThreadgroup / width)
    encoder.dispatchThreadgroups(
      MTLSize(
        width: (target.width + width - 1) / width,
        height: (target.height + height - 1) / height,
        depth: 1),
      threadsPerThreadgroup: MTLSize(width: width, height: height, depth: 1))
    encoder.endEncoding()
  }

  static func pipeline(for device: MTLDevice, function: String, source: String) throws
    -> MTLComputePipelineState
  {
    let key = PipelineKey(device: ObjectIdentifier(device), function: function)
    if let pipeline = compiled(key) { return pipeline }
    compileLock.lock()
    defer { compileLock.unlock() }
    // Another thread may have compiled it while this one waited.
    if let pipeline = compiled(key) { return pipeline }
    let library = try device.makeLibrary(source: prelude + source, options: nil)
    guard let kernel = library.makeFunction(name: function) else {
      throw Failure.missingFunction
    }
    let pipeline = try device.makeComputePipelineState(function: kernel)
    lock.lock()
    defer { lock.unlock() }
    pipelines[key] = pipeline
    return pipeline
  }

  private static func compiled(_ key: PipelineKey) -> MTLComputePipelineState? {
    lock.lock()
    defer { lock.unlock() }
    return pipelines[key]
  }

  /// What every effect shader starts with: the frame's layout, and a `tap`
  /// that reads the frame at a point in pixels with y up from the bottom
  /// left, clamped to the frame's edge pixels, as Android's does.
  ///
  /// `pixelOf` places each pixel of the output in the frame's pixels, which
  /// one output pixel spans `u[2].zw` of: 1 in the export, more when the
  /// preview draws the effect smaller than the video. A kernel that measures
  /// only through `pixelOf`, `tap` and `earlierAt` therefore draws the same
  /// picture at any output size.
  static let prelude = """
    #include <metal_stdlib>
    using namespace metal;

    struct Frame {
      float2 origin;
      float2 size;
      float2 inputOrigin;
      float2 inputSize;
    };

    constexpr sampler linearClamp(coord::normalized, address::clamp_to_edge, filter::linear);

    static Frame frameOf(constant float4 *u) {
      return { u[0].xy, u[0].zw, u[1].zw, u[2].xy };
    }

    // The textures' first row is the top of their region, while Core Image's
    // y axis points up.
    static float2 pixelOf(constant float4 *u, uint2 gid, uint height) {
      return float2(
        u[1].x + (float(gid.x) + 0.5) * u[2].z,
        u[1].y + (float(height) - float(gid.y) - 0.5) * u[2].w) - u[0].xy;
    }

    static float3 tap(texture2d<float, access::sample> frame, Frame f, float2 q) {
      q = clamp(q, float2(0.5), f.size - 0.5);
      float2 uv = (q + f.origin - f.inputOrigin) / f.inputSize;
      return frame.sample(linearClamp, float2(uv.x, 1.0 - uv.y)).rgb;
    }

    // An earlier frame, a whole texture of any size, at the point p of the
    // frame, as Android's texture2D(uEarlier, vTexCoord) reads it.
    static float3 earlierAt(texture2d<float, access::sample> earlier, Frame f, float2 p) {
      float2 uv = p / f.size;
      return earlier.sample(linearClamp, float2(uv.x, 1.0 - uv.y)).rgb;
    }

    """
}
