// ABOUTME: Exercises the Watch player with real AVFoundation assets and playback.
// ABOUTME: Plays committed anonymous black clips; no network or account is used.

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
      let wide = try clip(width: size.0, height: size.1)
      let square = try clip(width: 128, height: 128)
      let player = LoopingPlayer(playbackCandidates: { _ in [wide, square] })
      defer { player.stop() }
      player.play(video())
      try await waitUntil { !player.isLoading }
      XCTAssertEqual((player.player.currentItem?.asset as? AVURLAsset)?.url, square)
      XCTAssertEqual(player.player.currentItem?.presentationSize, CGSize(width: 128, height: 128))
    }
  }

  func testPixelAspectRatioRestoringSquarePresentationIsAccepted() async throws {
    let anamorphic = try clip(width: 854, height: 480, squarePixelAspect: false)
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
    let square = try clip(width: 128, height: 128)
    let player = LoopingPlayer(playbackCandidates: { _ in [missing, square] })
    defer { player.stop() }
    player.play(video())
    try await waitUntil { !player.isLoading }
    XCTAssertEqual((player.player.currentItem?.asset as? AVURLAsset)?.url, square)

    let wide = try clip(width: 854, height: 480)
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
    let square = try clip(width: 128, height: 128)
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
    let square = try clip(width: 128, height: 128)
    let player = LoopingPlayer(playbackCandidates: { _ in [square] })
    defer { player.stop() }
    player.play(video())
    player.togglePause()
    try await waitUntil { !player.isLoading }
    XCTAssertTrue(player.isPaused)
    XCTAssertEqual(player.player.rate, 0)
  }

  func testStopCancelsLoadingAndReleasesTheItem() async throws {
    let square = try clip(width: 128, height: 128)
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
    let first = try clip(width: 128, height: 128)
    let second = try clip(width: 160, height: 160)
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

  private func clip(width: Int, height: Int, squarePixelAspect: Bool = true) throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mp4")
    files.append(url)
    try WatchPlayerClips.mp4(width: width, height: height, squarePixelAspect: squarePixelAspect)
      .write(to: url)
    return url
  }
}

/// Black H.264 clips in MP4, 15 frames at 30 fps, as `AVAssetWriter` encodes
/// them. The anamorphic clip's 480:854 pixel aspect ratio presents it square.
/// Committed rather than encoded per test: on the CI simulator the first
/// encoder of a run took from a second to over two minutes, and twice it
/// stalled for good, once after nine frames and once in `finishWriting`.
private enum WatchPlayerClips {
  static func mp4(width: Int, height: Int, squarePixelAspect: Bool) throws -> Data {
    let key = "\(width)x\(height)" + (squarePixelAspect ? "" : " anamorphic")
    guard let base64 = clips[key],
      let data = Data(base64Encoded: base64, options: .ignoreUnknownCharacters)
    else {
      throw NSError(domain: "WatchPlayerClips", code: 1, userInfo: [
        NSLocalizedDescriptionKey: "No committed clip for \(key)",
      ])
    }
    return data
  }

  private static let clips = [
    "128x128": square128,
    "160x160": square160,
    "854x480": wide480,
    "1280x720": wide720,
    "854x480 anamorphic": anamorphic480,
  ]

  private static let square128 = """
    AAAAHGZ0eXBtcDQyAAAAAWlzb21tcDQxbXA0MgAAAAFtZGF0AAAAAAAAAckAAAA1BgUtR1ZK3FxM
    Qz+U78URPNFDqAEAAAMAAQMAAAMAAQIAAof/CwAAAwAAAwAAv7gMA5E/AYAAAABKJbggH94I5Uz/
    gswem1DbsxXyrGbdgTz42ACo/2sMCo+CkfiHlLbBBKnT4OAPmIFIBHdwMEbsCbLE7BmpvVaQoiXT
    qis0/ziMligAAAAWIeEQX8SU5E3STmZWMRi0oen7AALbgAAAABMhqIKEv+stYmgKYhhyd6cB1kvA
    AAAAEQGowY//7JJGJ7echfHKTHXhAAAAEgGow4//9KjVwpHOQvjlJjrwgAAAABUh4yGiJf+/NZbC
    KDYhEx8dMvOYK+AAAAASIakGhL/pgRAUxDDk704DrJeAAAAAEQGpRYk/6erLV1qNSqz8akwEAAAA
    EAGpR4k/XJ7nMwxyCSegaBAAAAATIeUxoiX/AcoEENcmwbdAo4LzgAAAABAhqYqEv0lLBV6Lr3E+
    fsFkAAAAEAGpyYk/XJ7nMwxyCSegaBAAAAAQAanLiT9cnuczDHIJJ6BoEAAAABMh5zmiJf8BygQQ
    1ybBt0CjgvOAAAAAEAGqDYk/XJ7nMwxyCSegaBAAAAOMbW9vdgAAAGxtdmhkAAAAAOc/PSTnPz0k
    AAACWAAAASwAAQAAAQAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAABA
    AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgAAAxh0cmFrAAAAXHRraGQAAAAB5z89JOc/
    PSQAAAABAAAAAAAAASwAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAA
    AAAAAABAAAAAAIAAAACAAAAAAAAkZWR0cwAAABxlbHN0AAAAAAAAAAEAAAEsAAAAKAABAAAAAAKQ
    bWRpYQAAACBtZGhkAAAAAOc/PSTnPz0kAAACWAAAASxVxAAAAAAAMWhkbHIAAAAAAAAAAHZpZGUA
    AAAAAAAAAAAAAABDb3JlIE1lZGlhIFZpZGVvAAAAAjdtaW5mAAAAFHZtaGQAAAABAAAAAAAAAAAA
    AAAkZGluZgAAABxkcmVmAAAAAAAAAAEAAAAMdXJsIAAAAAEAAAH3c3RibAAAAKBzdHNkAAAAAAAA
    AAEAAACQYXZjMQAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAACAAIAASAAAAEgAAAAAAAAAAQAAAAAA
    AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABj//wAAACZhdmNDAWQAC//hAAsnZAALrFZQwR4I
    dAEABCjuPLD9+PgAAAAACmZpZWwBAAAAAApjaHJtAAAAAAAYc3R0cwAAAAAAAAABAAAADwAAABQA
    AACIY3R0cwAAAAAAAAAPAAAAAQAAACgAAAABAAAAZAAAAAEAAAAoAAAAAQAAAAAAAAABAAAAFAAA
    AAEAAABkAAAAAQAAACgAAAABAAAAAAAAAAEAAAAUAAAAAQAAAGQAAAABAAAAKAAAAAEAAAAAAAAA
    AQAAABQAAAABAAAAPAAAAAEAAAAUAAAAFHN0c3MAAAAAAAAAAQAAAAEAAAAbc2R0cAAAAAAgEBAY
    GBAQGBgQEBgYEBgAAAAcc3RzYwAAAAAAAAABAAAAAQAAAA8AAAABAAAAUHN0c3oAAAAAAAAAAAAA
    AA8AAACHAAAAGgAAABcAAAAVAAAAFgAAABkAAAAWAAAAFQAAABQAAAAXAAAAFAAAABQAAAAUAAAA
    FwAAABQAAAAUc3RjbwAAAAAAAAABAAAALA==
    """

  private static let square160 = """
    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
    """

  private static let wide480 = """
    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
    """

  private static let wide720 = """
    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
    """

  private static let anamorphic480 = """
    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
    AAAAAAAAAAEAAAAs
    """
}
