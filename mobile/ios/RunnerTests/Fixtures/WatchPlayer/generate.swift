// Regenerates anonymous black H.264 test fixtures offline, outside XCTest.
// Run with the command in README.md; this file is not a test target source.
import AVFoundation
import Foundation

@main
private struct GenerateWatchPlayerFixtures {
  static func main() async throws {
    guard CommandLine.arguments.count == 2 else {
      throw NSError(domain: "WatchPlayerFixtures", code: 1, userInfo: [
        NSLocalizedDescriptionKey: "Pass the WatchPlayer fixture output directory",
      ])
    }
    let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    for (width, height, square) in [(128, 128, true), (160, 160, true), (854, 480, true),
                                  (1280, 720, true), (854, 480, false)] {
      let suffix = square ? "" : "-square-sar"
      let url = directory.appendingPathComponent("watch-player-\(width)x\(height)\(suffix).mp4")
      if FileManager.default.fileExists(atPath: url.path) {
        try FileManager.default.removeItem(at: url)
      }
      _ = try await WatchPlayerClipWriter(
        url: url, width: width, height: height, squarePixelAspect: square).write()
    }
  }
}

/// Serializes the pull-style source with the writer's readiness callbacks.
/// A slow encoder may exert backpressure without having failed. All mutable
/// state is confined to `queue`; initialization finishes before it is shared.
private final class WatchPlayerClipWriter: @unchecked Sendable {
  private let writer: AVAssetWriter
  private let input: AVAssetWriterInput
  private let adaptor: AVAssetWriterInputPixelBufferAdaptor
  private let queue = DispatchQueue(label: "WatchPlayerClipWriter")
  private var statusObservation: NSKeyValueObservation?
  private var continuation: CheckedContinuation<URL, Error>?
  private var isFinishing = false
  private var frame = 0
  private let frameCount = 15

  /// Bounds unfinished offline generation while the serial queue can run.
  /// Does not preempt a synchronous native call or a blocked serial queue.
  private static let stallLimit: DispatchTimeInterval = .seconds(120)

  init(url: URL, width: Int, height: Int, squarePixelAspect: Bool) throws {
    writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    var settings: [String: Any] = [
      AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
    ]
    if !squarePixelAspect {
      settings[AVVideoPixelAspectRatioKey] = [
        AVVideoPixelAspectRatioHorizontalSpacingKey: height,
        AVVideoPixelAspectRatioVerticalSpacingKey: width,
      ]
    }
    guard writer.canApply(outputSettings: settings, forMediaType: .video) else {
      throw NSError(domain: "WatchPlayerClipWriter", code: 1, userInfo: [
        NSLocalizedDescriptionKey: "Unsupported H.264 fixture settings: \(width)x\(height)",
      ])
    }
    input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
    adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
      ])
    guard writer.canAdd(input) else {
      throw NSError(domain: "WatchPlayerClipWriter", code: 2, userInfo: [
        NSLocalizedDescriptionKey: "Cannot add H.264 fixture input: \(width)x\(height)",
      ])
    }
    writer.add(input)
  }

  func write() async throws -> URL {
    try await withCheckedThrowingContinuation { continuation in
      queue.async {
        self.continuation = continuation
        self.statusObservation = self.writer.observe(\.status, options: [.new]) { [weak self] writer, _ in
          let status = writer.status
          guard status == .failed || status == .cancelled else { return }
          guard let self else { return }
          self.queue.async { self.fail("Writer became \(status.rawValue)") }
        }
        guard self.writer.startWriting() else {
          self.fail("Could not start writing")
          return
        }
        self.writer.startSession(atSourceTime: .zero)
        self.queue.asyncAfter(deadline: .now() + Self.stallLimit) { [weak self] in
          self?.fail("Writer did not finish before the watchdog")
        }
        self.input.requestMediaDataWhenReady(on: self.queue) { [weak self] in self?.appendReadyFrames() }
      }
    }
  }

  private func appendReadyFrames() {
    dispatchPrecondition(condition: .onQueue(queue))
    guard continuation != nil, !isFinishing else { return }
    while input.isReadyForMoreMediaData, frame < frameCount {
      guard writer.status == .writing else {
        fail("Writer stopped accepting frames")
        return
      }
      var buffer: CVPixelBuffer?
      guard let pool = adaptor.pixelBufferPool else {
        fail("Pixel buffer pool unavailable")
        return
      }
      let status = CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
      guard status == kCVReturnSuccess, let pixels = buffer else {
        fail("Pixel buffer allocation failed: \(status)")
        return
      }
      CVPixelBufferLockBaseAddress(pixels, [])
      guard let bytes = CVPixelBufferGetBaseAddress(pixels) else {
        CVPixelBufferUnlockBaseAddress(pixels, [])
        fail("Pixel buffer has no writable bytes")
        return
      }
      memset(bytes, 0, CVPixelBufferGetDataSize(pixels))
      CVPixelBufferUnlockBaseAddress(pixels, [])
      guard adaptor.append(pixels, withPresentationTime: CMTime(value: Int64(frame), timescale: 30)) else {
        fail("Could not append frame")
        return
      }
      frame += 1
    }
    guard frame == frameCount else { return }
    isFinishing = true
    input.markAsFinished()
    writer.finishWriting {
      self.queue.async {
        guard self.writer.status == .completed else {
          self.fail("Could not finish writing")
          return
        }
        let continuation = self.continuation
        self.continuation = nil
        self.statusObservation = nil
        continuation?.resume(returning: self.writer.outputURL)
      }
    }
  }

  private func fail(_ stage: String) {
    dispatchPrecondition(condition: .onQueue(queue))
    guard let continuation else { return }
    self.continuation = nil
    statusObservation = nil
    var details: [String: Any] = [
      NSLocalizedDescriptionKey: "\(stage); frame=\(frame)/\(frameCount), writerStatus=\(writer.status.rawValue)",
    ]
    if let error = writer.error { details[NSUnderlyingErrorKey] = error }
    if writer.status == .writing { writer.cancelWriting() }
    continuation.resume(throwing: NSError(domain: "WatchPlayerClipWriter", code: 3, userInfo: details))
  }
}
