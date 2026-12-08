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

  /// Polls `condition` until it holds. The deadline is generous because a
  /// busy CI simulator can stall encoding and asset loads for tens of
  /// seconds; a passing condition returns as soon as it holds.
  private func waitUntil(
    file: StaticString = #filePath, line: UInt = #line,
    _ condition: () -> Bool
  ) async throws {
    let deadline = Date().addingTimeInterval(60)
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
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    var settings: [String: Any] = [
      AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
    ]
    if !squarePixelAspect {
      settings[AVVideoPixelAspectRatioKey] = [
        AVVideoPixelAspectRatioHorizontalSpacingKey: height,
        AVVideoPixelAspectRatioVerticalSpacingKey: width,
      ]
    }
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
      ])
    writer.add(input)
    XCTAssertTrue(writer.startWriting())
    writer.startSession(atSourceTime: .zero)
    for frame in 0..<15 {
      try await waitUntil { input.isReadyForMoreMediaData }
      var buffer: CVPixelBuffer?
      XCTAssertEqual(CVPixelBufferPoolCreatePixelBuffer(nil, try XCTUnwrap(adaptor.pixelBufferPool), &buffer), kCVReturnSuccess)
      let pixels = try XCTUnwrap(buffer)
      CVPixelBufferLockBaseAddress(pixels, [])
      memset(try XCTUnwrap(CVPixelBufferGetBaseAddress(pixels)), 0, CVPixelBufferGetDataSize(pixels))
      CVPixelBufferUnlockBaseAddress(pixels, [])
      XCTAssertTrue(adaptor.append(pixels, withPresentationTime: CMTime(value: Int64(frame), timescale: 30)))
    }
    input.markAsFinished()
    await writer.finishWriting()
    XCTAssertEqual(writer.status, .completed, "\(String(describing: writer.error))")
    return url
  }
}
