import CoreGraphics
import Foundation
import ImageIO
import Metal

#if os(iOS)
  import Flutter
#else
  import FlutterMacOS
#endif

/// Draws loaded shader effects (#12856) on this device's GPU away from the
/// preview and any export: to try one out before the editor offers it, as a
/// shader Metal does not compile, or one that is too slow, must never reach
/// either, and for its tile in the effects picker.
///
/// `check` takes the params the effect would be drawn with and answers with
/// `compiled` and, for one that does, `frameUs`: how long the GPU takes for one
/// frame of 1080×1920 pixels, or else the `reason`. It fails with an error when
/// the effect could not be tried out at all, as while the app is in the
/// background or when its file cannot be read, which says nothing about the
/// effect.
///
/// `drawTile` takes the same params as `effect` and the path of a picture as
/// `picturePath`, and answers with the middle of the picture with the effect on
/// it: a square JPEG.
enum ShaderEffectCheckChannel {
  static let name = "divine/shader_effect_check"

  private static let queue = DispatchQueue(label: "co.openvine.shaderEffectCheck", qos: .utility)

  static func register(with messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: name, binaryMessenger: messenger).setMethodCallHandler {
      call, result in
      let arguments = call.arguments as? [String: Any] ?? [:]
      let draw: () throws -> Any
      switch call.method {
      case "check":
        draw = { try ShaderEffectCheck.run(params: arguments) }
      case "drawTile":
        draw = { FlutterStandardTypedData(bytes: try ShaderEffectTile.jpeg(arguments)) }
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      queue.async {
        let answer = Result { try draw() }
        DispatchQueue.main.async {
          switch answer {
          case .success(let answer):
            result(answer)
          case .failure(let error):
            result(
              FlutterError(
                code: "NOT_DRAWN", message: String(describing: error), details: nil))
          }
        }
      }
    }
  }
}

/// What ``ShaderEffectCheckChannel`` answers `check` with.
enum ShaderEffectCheck {
  enum Failure: Error {
    case noMetal
    case notDrawn(Error?)
  }

  private static let width = 1080
  private static let height = 1920
  private static let smaller = 8
  private static let farTooSlowUs = 30_000
  /// Five times what `ShaderEffectCheck.maxFrameTime` in Dart allows.
  private static let farTooSlowFullUs = 100_000
  /// What a frame the system stopped waiting for took at least.
  private static let hungUs = 1_000_000
  private static let draws = 3
  private static let timesUs: [Int64] = [100_000, 700_000, 1_900_000]

  static func run(params: [String: Any]) throws -> [String: Any] {
    guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue()
    else { throw Failure.noMetal }
    let text: ShaderFileText
    do {
      text = try ShaderFileVideoEffect.compile(params: params)
    } catch ShaderFileVideoEffect.Failure.doesNotCompile(let error) {
      return ["compiled": false, "reason": String(describing: error)]
    }
    let effect = ShaderFileVideoEffect(params: params)
    return ["compiled": true, "frameUs": try frameTimeUs(effect, text, device, queue)]
  }

  /// How long one full frame takes at the slowest of `timesUs`. A small one is
  /// drawn first: a shader that is far too slow already shows there, before a
  /// full frame of it could hang the GPU. The first full one that is far too slow
  /// is the last, as each keeps the GPU from drawing anything else.
  private static func frameTimeUs(
    _ effect: ShaderFileVideoEffect, _ text: ShaderFileText, _ device: MTLDevice,
    _ queue: MTLCommandQueue
  ) throws -> Int {
    do {
      let picture = try Picture(
        width: width / smaller, height: height / smaller, device: device)
      let small = try drawTimeUs(effect, text, over: picture, at: timesUs[0], on: queue)
      if small > farTooSlowUs { return small * smaller * smaller }
      let full = try Picture(width: width, height: height, device: device)
      var slowest = 0
      for timeUs in timesUs {
        var fastest = Int.max
        for _ in 0..<draws {
          let time = try drawTimeUs(effect, text, over: full, at: timeUs, on: queue)
          if time > farTooSlowFullUs { return time }
          fastest = min(fastest, time)
        }
        slowest = max(slowest, fastest)
      }
      return slowest
    } catch Failure.notDrawn(let error as MTLCommandBufferError) where error.code == .timeout {
      return hungUs
    }
  }

  private static func drawTimeUs(
    _ effect: ShaderFileVideoEffect, _ text: ShaderFileText, over picture: Picture,
    at timeUs: Int64, on queue: MTLCommandQueue
  ) throws -> Int {
    guard let values = effect.values(effectTimeUs: timeUs) else { return 0 }
    let commands = try draw(text, values, over: picture.source, into: picture.target, on: queue)
    return Int((commands.gpuEndTime - commands.gpuStartTime) * 1_000_000)
  }

  /// Draws `text` with the effect's `values` over `source` into `target`, of
  /// the same size, and waits until the GPU is done.
  @discardableResult
  static func draw(
    _ text: ShaderFileText, _ values: [Double], over source: MTLTexture,
    into target: MTLTexture, on queue: MTLCommandQueue
  ) throws -> MTLCommandBuffer {
    guard let commands = queue.makeCommandBuffer() else { throw Failure.noMetal }
    let extent = CGRect(x: 0, y: 0, width: source.width, height: source.height)
    try ShaderVideoEffectKernel.encode(
      function: text.function, code: text.source, settings: values,
      extent: extent, outputOrigin: .zero, inputRegion: extent,
      source: source, target: target, extras: [], passes: [],
      passTexture: { _, _ in throw Failure.noMetal },
      on: commands)
    #if os(macOS)
      // On an Intel Mac the GPU keeps a copy of its own.
      if target.storageMode == .managed, let blit = commands.makeBlitCommandEncoder() {
        blit.synchronize(resource: target)
        blit.endEncoding()
      }
    #endif
    commands.commit()
    commands.waitUntilCompleted()
    guard commands.status == .completed else { throw Failure.notDrawn(commands.error) }
    return commands
  }

  /// A frame of `width` by `height` pixels for the kernel to read or write.
  static func frame(width: Int, height: Int, on device: MTLDevice) throws -> MTLTexture {
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false)
    descriptor.usage = [.shaderRead, .shaderWrite]
    guard let texture = device.makeTexture(descriptor: descriptor) else { throw Failure.noMetal }
    return texture
  }

  /// A frame to draw over, whose colours change from pixel to pixel, so no step
  /// of a shader is skipped for want of any, and one to draw into.
  private struct Picture {
    let source: MTLTexture
    let target: MTLTexture

    init(width: Int, height: Int, device: MTLDevice) throws {
      source = try frame(width: width, height: height, on: device)
      target = try frame(width: width, height: height, on: device)
      var bytes = [UInt8](repeating: 255, count: width * height * 4)
      for y in 0..<height {
        for x in 0..<width {
          let i = (y * width + x) * 4
          bytes[i] = UInt8(x * 255 / width)
          bytes[i + 1] = UInt8(y * 255 / height)
          bytes[i + 2] = UInt8(truncatingIfNeeded: (x * 7) ^ (y * 13))
        }
      }
      source.replace(
        region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: bytes,
        bytesPerRow: width * 4)
    }
  }
}

/// What ``ShaderEffectCheckChannel`` answers `drawTile` with.
enum ShaderEffectTile {
  enum Failure: Error {
    case noPicture
    case doesNotCompile
    case notWritten
  }

  /// Pixels a side: a tile is 48 points large.
  static let size = 192
  private static let quality = 0.9
  /// Late enough for an effect that builds up to be there.
  private static let timeUs: Int64 = 1_000_000

  static func jpeg(_ arguments: [String: Any]) throws -> Data {
    guard let path = arguments["picturePath"] as? String,
      let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
      let picture = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { throw Failure.noPicture }
    guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue()
    else { throw ShaderEffectCheck.Failure.noMetal }
    let effect = ShaderFileVideoEffect(params: arguments["effect"] as? [String: Any] ?? [:])
    guard let text = effect.text, let values = effect.values(effectTimeUs: timeUs)
    else { throw Failure.doesNotCompile }

    // Its first row is the top one, as the kernel reads its textures.
    guard
      let canvas = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue),
      let pixels = canvas.data
    else { throw Failure.notWritten }
    canvas.interpolationQuality = .high
    let side = Double(size)
    let scale = side / Double(min(picture.width, picture.height))
    let width = Double(picture.width) * scale
    let height = Double(picture.height) * scale
    canvas.draw(
      picture,
      in: CGRect(x: (side - width) / 2, y: (side - height) / 2, width: width, height: height))

    let frame = try ShaderEffectCheck.frame(width: size, height: size, on: device)
    let drawn = try ShaderEffectCheck.frame(width: size, height: size, on: device)
    let region = MTLRegionMake2D(0, 0, size, size)
    frame.replace(region: region, mipmapLevel: 0, withBytes: pixels, bytesPerRow: size * 4)
    try ShaderEffectCheck.draw(text, values, over: frame, into: drawn, on: queue)
    drawn.getBytes(pixels, bytesPerRow: size * 4, from: region, mipmapLevel: 0)

    let data = NSMutableData()
    guard let tile = canvas.makeImage(),
      let destination = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil)
    else { throw Failure.notWritten }
    CGImageDestinationAddImage(
      destination, tile, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
    guard CGImageDestinationFinalize(destination) else { throw Failure.notWritten }
    return data as Data
  }
}
