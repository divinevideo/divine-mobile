// ABOUTME: Exercises the Watch player with real AVFoundation assets and playback.
// ABOUTME: Copies bundled anonymous black clips; no encoder, network or account is used.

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
    let suffix = squarePixelAspect ? "" : "-square-sar"
    let name = "watch-player-\(width)x\(height)\(suffix)"
    let source = try XCTUnwrap(Bundle(for: DivineWatchPlayerTests.self).url(
      forResource: name, withExtension: "mp4"), "Missing synthetic player fixture: \(name)")
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
    files.append(url)
    try FileManager.default.copyItem(at: source, to: url)
    return url
  }

  func testBundledClipsPreserveRasterPresentationAndFrameTiming() async throws {
    for (width, height, square) in [(128, 128, true), (160, 160, true), (854, 480, true),
                                    (1280, 720, true), (854, 480, false)] {
      let asset = AVURLAsset(url: try await clip(width: width, height: height, squarePixelAspect: square))
      let tracks = try await asset.loadTracks(withMediaType: .video)
      let track = try XCTUnwrap(tracks.first)
      let formats = try await track.load(.formatDescriptions)
      let format = try XCTUnwrap(formats.first)
      let raster = CMVideoFormatDescriptionGetDimensions(format)
      XCTAssertEqual(raster.width, Int32(width))
      XCTAssertEqual(raster.height, Int32(height))
      let presentation = CMVideoFormatDescriptionGetPresentationDimensions(
        format, usePixelAspectRatio: true, useCleanAperture: true)
      XCTAssertEqual(presentation.width, square ? Double(width) : Double(height), accuracy: 0.01)
      XCTAssertEqual(presentation.height, Double(height), accuracy: 0.01)
      let rate = try await track.load(.nominalFrameRate)
      let duration = try await asset.load(.duration)
      XCTAssertEqual(rate, 30)
      XCTAssertEqual(duration.seconds, 0.5, accuracy: 0.000001)

      let reader = try AVAssetReader(asset: asset)
      // Decoded presentation frames exclude H.264 preroll and end markers.
      let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      ])
      XCTAssertTrue(reader.canAdd(output))
      reader.add(output)
      XCTAssertTrue(reader.startReading())
      var timestamps: [Double] = []
      while let sample = output.copyNextSampleBuffer() {
        XCTAssertNotNil(CMSampleBufferGetImageBuffer(sample))
        timestamps.append(CMSampleBufferGetPresentationTimeStamp(sample).seconds)
      }
      XCTAssertEqual(reader.status, .completed)
      XCTAssertEqual(timestamps.count, 15)
      for (frame, time) in timestamps.enumerated() {
        XCTAssertEqual(time, Double(frame) / 30, accuracy: 0.000001)
      }
    }
  }
}
