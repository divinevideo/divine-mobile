// ABOUTME: Exercises the Watch player with real AVFoundation assets and playback.
// ABOUTME: Generates anonymous color clips locally; no network or account is used.

import AVFoundation
import XCTest

@MainActor
final class DivineWatchPlayerTests: XCTestCase {
  private var files: [URL] = []

  override func tearDown() {
    for file in files { try? FileManager.default.removeItem(at: file) }
    files = []
    super.tearDown()
  }

  func testStretchedLegacyRenditionsFallBackToTheSquareOriginal() async throws {
    for size in [(854, 480), (1280, 720)] {
      let wide = try await clip(width: size.0, height: size.1)
      let square = try await clip(width: 128, height: 128)
      let player = LoopingPlayer(playbackCandidates: { _ in [wide, square] })
      defer { player.stop() }
      player.play(video())
      try await waitUntil { !player.isLoading }
      XCTAssertEqual((player.player.currentItem?.asset as? AVURLAsset)?.url, square)
      XCTAssertEqual(player.player.currentItem?.presentationSize, CGSize(width: 128, height: 128))
    }
  }

  func testPixelAspectRatioRestoringSquarePresentationIsAccepted() async throws {
    let anamorphic = try await clip(width: 854, height: 480, squarePixelAspect: false)
    let player = LoopingPlayer(playbackCandidates: { _ in [anamorphic] })
    defer { player.stop() }
    player.play(video())
    try await waitUntil { !player.isLoading }
    XCTAssertEqual((player.player.currentItem?.asset as? AVURLAsset)?.url, anamorphic)
    let size = try XCTUnwrap(player.player.currentItem?.presentationSize)
    XCTAssertEqual(size.width, size.height, accuracy: 1)
  }

  func testMissingRenditionFallsBackAndExhaustionReportsOneFailure() async throws {
    let missing = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
    let square = try await clip(width: 128, height: 128)
    let player = LoopingPlayer(playbackCandidates: { _ in [missing, square] })
    defer { player.stop() }
    player.play(video())
    try await waitUntil { !player.isLoading }
    XCTAssertEqual((player.player.currentItem?.asset as? AVURLAsset)?.url, square)

    let wide = try await clip(width: 854, height: 480)
    let exhausted = LoopingPlayer(playbackCandidates: { _ in [missing, wide] })
    defer { exhausted.stop() }
    var failures: [WatchVideo] = []
    exhausted.onFailure = { failures.append($0) }
    exhausted.play(video())
    try await waitUntil { !failures.isEmpty }
    XCTAssertEqual(failures, [video()])
    XCTAssertNil(exhausted.player.currentItem)
    XCTAssertFalse(exhausted.isLoading)
  }

  func testPlaybackLoopsAndPausesUntilResumed() async throws {
    let square = try await clip(width: 128, height: 128)
    let player = LoopingPlayer(playbackCandidates: { _ in [square] })
    defer { player.stop() }
    player.play(video())
    var previous = 0.0
    var loops = 0
    try await waitUntil {
      let time = player.player.currentTime().seconds
      if previous > 0.3 && time < 0.15 { loops += 1 }
      previous = time
      return loops >= 2
    }
    player.togglePause()
    let time = player.player.currentTime().seconds
    try await Task.sleep(nanoseconds: 250_000_000)
    XCTAssertTrue(player.isPaused)
    XCTAssertEqual(player.player.rate, 0)
    XCTAssertEqual(player.player.currentTime().seconds, time, accuracy: 0.05)
    player.togglePause()
    try await waitUntil { player.player.rate > 0 && player.player.currentTime().seconds > time + 0.1 }
  }

  func testPauseDuringLoadingDoesNotAutoplayWhenReady() async throws {
    let square = try await clip(width: 128, height: 128)
    let player = LoopingPlayer(playbackCandidates: { _ in [square] })
    defer { player.stop() }
    player.play(video())
    player.togglePause()
    try await waitUntil { !player.isLoading }
    XCTAssertTrue(player.isPaused)
    XCTAssertEqual(player.player.rate, 0)
  }

  func testStopCancelsLoadingAndReleasesTheItem() async throws {
    let square = try await clip(width: 128, height: 128)
    let player = LoopingPlayer(playbackCandidates: { _ in [square] })
    var failed = false
    player.onFailure = { _ in failed = true }
    player.play(video())
    player.stop()
    try await Task.sleep(nanoseconds: 250_000_000)
    XCTAssertNil(player.player.currentItem)
    XCTAssertEqual(player.player.rate, 0)
    XCTAssertFalse(player.isLoading)
    XCTAssertFalse(failed)

    player.play(video())
    try await waitUntil { !player.isLoading }
    player.stop()
    XCTAssertNil(player.player.currentItem)
    XCTAssertEqual(player.player.rate, 0)
  }

  func testReplacingALoadCannotRestoreThePreviousItem() async throws {
    let first = try await clip(width: 128, height: 128)
    let second = try await clip(width: 160, height: 160)
    let player = LoopingPlayer(playbackCandidates: { $0.id == String(repeating: "1", count: 64) ? [first] : [second] })
    defer { player.stop() }
    player.play(video(id: String(repeating: "1", count: 64)))
    player.play(video(id: String(repeating: "2", count: 64)))
    try await waitUntil { !player.isLoading }
    XCTAssertEqual((player.player.currentItem?.asset as? AVURLAsset)?.url, second)
  }

  private func video(id: String = String(repeating: "1", count: 64)) -> WatchVideo {
    WatchVideo(
      id: id, authorID: String(repeating: "a", count: 64), authorName: nil, title: "",
      mediaURL: URL(string: "https://media.divine.video/" + String(repeating: "b", count: 64))!,
      contentHash: nil, deduplicationKey: id, loopCount: nil)
  }

  private func waitUntil(
    file: StaticString = #filePath, line: UInt = #line,
    _ condition: () -> Bool
  ) async throws {
    let deadline = Date().addingTimeInterval(8)
    while !condition() {
      if Date() >= deadline {
        XCTFail("Playback condition timed out", file: file, line: line)
        throw NSError(domain: "WatchPlayerTest", code: 1)
      }
      try await Task.sleep(nanoseconds: 10_000_000)
    }
  }

  private func clip(width: Int, height: Int, squarePixelAspect: Bool = true) async throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
    files.append(url)
    return try await WatchPlayerClipWriter(
      url: url, width: width, height: height, squarePixelAspect: squarePixelAspect).write()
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

  /// A write still unfinished this long after it started fails with its
  /// diagnostic instead of holding the test run until the CI job's own limit.
  /// Far above any encoder backpressure seen so far, so it does not grade
  /// encoder speed.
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
