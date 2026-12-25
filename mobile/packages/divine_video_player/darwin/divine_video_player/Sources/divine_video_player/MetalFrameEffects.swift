import CoreImage
import CoreVideo
import Foundation
import Metal

/// A frame effect that can also draw itself straight into Metal textures.
///
/// While every active effect on a frame is one and none is limited to a
/// shape, the preview draws them all in one Metal command buffer instead of
/// through Core Image. Core Image copies the frame into an intermediate
/// texture of its own around every effect and allocates those textures anew
/// for each frame, on the main thread; with a few effects that work kept the
/// preview well below the video's frame rate and doubled the editor's power
/// draw. The export still draws through Core Image.
public protocol MetalVideoFrameEffect: VideoFrameEffect {
  /// Encodes the effect over `frame.source` into `frame.target` on
  /// `commandBuffer`. Returns `false`, having encoded nothing, to leave the
  /// frame as it is, as ``VideoFrameEffect/render(_:history:timeUs:effectTimeUs:)``
  /// returns its image unchanged.
  ///
  /// Throws when Metal cannot draw the effect, such as a texture or kernel
  /// it could not set up; the frame is then drawn through Core Image.
  func encode(_ frame: MetalVideoFrame, on commandBuffer: MTLCommandBuffer) throws -> Bool

  /// Whether the preview may draw the effect smaller than the frame, at the
  /// size the video shows at (see ``MetalVideoFrame/size``).
  ///
  /// That spares the GPU the pixels the screen would not show, but each
  /// point of the smaller picture takes the colour the full-size picture has
  /// there. An effect whose detail is finer than a point of the smaller
  /// picture, such as a thin line or a glyph, then shows a different
  /// picture, and draws at the frame's size instead. `false` unless an
  /// effect says otherwise.
  var drawsSmaller: Bool { get }
}

extension MetalVideoFrameEffect {
  public var drawsSmaller: Bool { false }
}

/// What a ``MetalVideoFrameEffect`` draws from and into.
///
/// Every texture holds its picture top row first, the whole frame from its
/// origin, as a Core Image processor kernel receives it.
///
/// The textures can be smaller than the frame: the preview draws effects at
/// the size it shows the video at (see ``size``).
public struct MetalVideoFrame {
  /// The frame so far, with the effects before this one drawn on it: the
  /// video frame itself for the first effect. It keeps the video's size so
  /// later spatial effects can sample every point of the picture. Read it
  /// at points, not by texel.
  public let source: MTLTexture
  /// Where the effect writes.
  public let target: MTLTexture
  /// The video frame's size in pixels, which the effect draws as, the way
  /// the export draws it: every length the effect measures in pixels is a
  /// pixel of this size. `target` is this size or smaller; a smaller one
  /// gets the same picture at fewer points, each the colour the full-size
  /// picture has there.
  public let size: CGSize
  /// One texture per ``VideoFrameEffect/historyOffsetsUs``, `nil` where the
  /// clip has not played that far back yet. Each is the earlier frame as it
  /// was kept, at the size ``VideoFrameEffect/historyScale`` asks for.
  public let history: [MTLTexture?]
  public let timeUs: Int64
  public let effectTimeUs: Int64
  /// A texture holding `image`, such as a glyph atlas the effect reads, or
  /// `nil` when it cannot be drawn. Drawn on first use and kept while the
  /// effects keep asking for it.
  public let texture: (CIImage) -> MTLTexture?
}

/// Draws a chain of ``MetalVideoFrameEffect``s over a video frame in one
/// command buffer, through textures it keeps between frames.
final class MetalFrameEffectRenderer {
  enum Outcome {
    /// The effects are drawn into the output buffer.
    case drawn
    /// No effect changed the frame; the output buffer holds nothing.
    case unchanged
    /// Metal could not draw the frame; Core Image has to.
    case failed
  }

  struct Step {
    let effect: MetalVideoFrameEffect
    let history: [CVPixelBuffer?]
    let timeUs: Int64
    let effectTimeUs: Int64
  }

  private let device: MTLDevice
  private let queue: MTLCommandQueue
  private let cache: CVMetalTextureCache
  /// Draws an image into a buffer, as the Core Image path draws frames.
  private let render: (CIImage, CVPixelBuffer) -> Void
  /// The two full-size textures intermediate effects take turns using.
  private var scratch: [MTLTexture] = []
  /// Only the final effect writes fewer points; later effects must not read
  /// a picture whose detail has already been discarded.
  private var smallerOutput: MTLTexture?
  /// A final effect may leave the picture unchanged, such as during a fade.
  /// In that case the earlier effects' full-size result still needs to fit
  /// the output buffer.
  private lazy var resizePipeline: MTLComputePipelineState? = {
    let source = """
      #include <metal_stdlib>
      using namespace metal;
      kernel void resizeFrame(
        texture2d<float, access::sample> source [[texture(0)]],
        texture2d<float, access::write> target [[texture(1)]],
        uint2 p [[thread_position_in_grid]]) {
        if (p.x >= target.get_width() || p.y >= target.get_height()) return;
        constexpr sampler linear(coord::normalized, address::clamp_to_edge, filter::linear);
        float2 uv = (float2(p) + 0.5) / float2(target.get_width(), target.get_height());
        target.write(source.sample(linear, uv), p);
      }
      """
    guard let library = try? device.makeLibrary(source: source, options: nil),
      let function = library.makeFunction(name: "resizeFrame")
    else { return nil }
    return try? device.makeComputePipelineState(function: function)
  }()
  /// The images effects asked to read, drawn into buffers, by identity.
  private var images: [ObjectIdentifier: (image: CIImage, buffer: CVPixelBuffer)] = [:]

  init?(device: MTLDevice, render: @escaping (CIImage, CVPixelBuffer) -> Void) {
    guard let queue = device.makeCommandQueue() else { return nil }
    var cache: CVMetalTextureCache?
    CVMetalTextureCacheCreate(nil, nil, device, nil, &cache)
    guard let cache else { return nil }
    self.device = device
    self.queue = queue
    self.cache = cache
    self.render = render
  }

  /// Draws `steps` over `buffer`, both BGRA, into `output`, and waits until
  /// the GPU is done, as Core Image's render does.
  ///
  /// An `output` smaller than `buffer` gets the picture the effects draw over
  /// `buffer`, at fewer points (see ``MetalVideoFrame/size``). Intermediate
  /// results keep the frame's size: only the final effect writes fewer
  /// points. Each effect can therefore sample the whole picture so far,
  /// and its earlier frames as they were kept, as sharp as the export does.
  func draw(_ steps: [Step], over buffer: CVPixelBuffer, into output: CVPixelBuffer) -> Outcome {
    // The Metal textures read the buffers only while these live.
    var wrapped: [CVMetalTexture] = []
    var usedImages = Set<ObjectIdentifier>()
    defer {
      images = images.filter { usedImages.contains($0.key) }
      CVMetalTextureCacheFlush(cache, 0)
    }
    func texture(_ buffer: CVPixelBuffer) -> MTLTexture? {
      var made: CVMetalTexture?
      CVMetalTextureCacheCreateTextureFromImage(
        nil, cache, buffer, nil, .bgra8Unorm,
        CVPixelBufferGetWidth(buffer), CVPixelBufferGetHeight(buffer), 0, &made)
      guard let made, let texture = CVMetalTextureGetTexture(made) else { return nil }
      wrapped.append(made)
      return texture
    }
    func imageTexture(_ image: CIImage) -> MTLTexture? {
      usedImages.insert(ObjectIdentifier(image))
      return self.buffer(holding: image).flatMap(texture)
    }

    guard let full = texture(buffer), let target = texture(output),
      let commandBuffer = queue.makeCommandBuffer()
    else { return .failed }
    let size = CGSize(width: full.width, height: full.height)
    let smaller = target.width != full.width || target.height != full.height
    if steps.count > 1 || !smaller {
      guard prepareScratch(width: full.width, height: full.height) else { return .failed }
    }
    if smaller {
      guard prepareSmallerOutput(width: target.width, height: target.height) else { return .failed }
    }

    // Nothing encoded so far is committed when a step fails.
    var current = full
    for (index, step) in steps.enumerated() {
      let into: MTLTexture
      if smaller, index == steps.count - 1, let smallerOutput {
        into = smallerOutput
      } else {
        into = scratch[0] === current ? scratch[1] : scratch[0]
      }
      var history: [MTLTexture?] = []
      for kept in step.history {
        guard let kept else {
          history.append(nil)
          continue
        }
        guard let wrapped = texture(kept) else { return .failed }
        history.append(wrapped)
      }
      let frame = MetalVideoFrame(
        source: current,
        target: into,
        size: size,
        history: history,
        timeUs: step.timeUs,
        effectTimeUs: step.effectTimeUs,
        texture: imageTexture)
      do {
        if try step.effect.encode(frame, on: commandBuffer) {
          current = into
        }
      } catch {
        return .failed
      }
    }
    guard current !== full else { return .unchanged }
    if smaller, let smallerOutput, current !== smallerOutput {
      guard resize(current, into: smallerOutput, on: commandBuffer) else { return .failed }
      current = smallerOutput
    }
    guard let blit = commandBuffer.makeBlitCommandEncoder() else { return .failed }
    blit.copy(from: current, to: target)
    blit.endEncoding()
    commandBuffer.commit()
    commandBuffer.waitUntilCompleted()
    return commandBuffer.status == .completed ? .drawn : .failed
  }

  private func prepareSmallerOutput(width: Int, height: Int) -> Bool {
    if let smallerOutput, smallerOutput.width == width, smallerOutput.height == height { return true }
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
    descriptor.usage = [.shaderRead, .shaderWrite]
    descriptor.storageMode = .private
    smallerOutput = device.makeTexture(descriptor: descriptor)
    return smallerOutput != nil
  }

  private func resize(_ source: MTLTexture, into target: MTLTexture, on buffer: MTLCommandBuffer) -> Bool {
    guard let pipeline = resizePipeline, let encoder = buffer.makeComputeCommandEncoder()
    else { return false }
    encoder.setComputePipelineState(pipeline)
    encoder.setTexture(source, index: 0)
    encoder.setTexture(target, index: 1)
    let width = pipeline.threadExecutionWidth
    let height = max(1, pipeline.maxTotalThreadsPerThreadgroup / width)
    encoder.dispatchThreads(
      MTLSize(width: target.width, height: target.height, depth: 1),
      threadsPerThreadgroup: MTLSize(width: width, height: height, depth: 1))
    encoder.endEncoding()
    return true
  }

  private func prepareScratch(width: Int, height: Int) -> Bool {
    if let first = scratch.first, first.width == width, first.height == height { return true }
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
    descriptor.usage = [.shaderRead, .shaderWrite]
    descriptor.storageMode = .private
    guard let first = device.makeTexture(descriptor: descriptor),
      let second = device.makeTexture(descriptor: descriptor)
    else { return false }
    scratch = [first, second]
    return true
  }

  /// A BGRA buffer holding `image` from its origin, drawn the first time it
  /// is asked for.
  private func buffer(holding image: CIImage) -> CVPixelBuffer? {
    let key = ObjectIdentifier(image)
    if let kept = images[key], kept.image === image { return kept.buffer }
    let extent = image.extent
    guard !extent.isEmpty, !extent.isInfinite else { return nil }
    let attributes: [String: Any] = [
      kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any],
      kCVPixelBufferMetalCompatibilityKey as String: true,
    ]
    var buffer: CVPixelBuffer?
    guard
      CVPixelBufferCreate(
        nil, Int(extent.width), Int(extent.height), kCVPixelFormatType_32BGRA,
        attributes as CFDictionary, &buffer) == kCVReturnSuccess,
      let buffer
    else { return nil }
    render(
      image.transformed(by: CGAffineTransform(translationX: -extent.minX, y: -extent.minY)),
      buffer)
    images[key] = (image, buffer)
    return buffer
  }
}
