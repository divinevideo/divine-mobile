// ABOUTME: Tests for the Watch's video feed and its safety checks.
// ABOUTME: The Watch sources under test are compiled into this target; there is no watchOS test target.

import XCTest

private let videoAuthor = String(repeating: "a", count: 64)
private let videoHash = String(repeating: "c", count: 64)

/// A feed row as `api.divine.video/api/videos` returns it, with synthetic
/// values. `overrides` replaces or adds top-level fields; `NSNull` removes one.
private func videoRow(
  id: String = String(repeating: "1", count: 64),
  hash: String = videoHash,
  dTag: String = "vine-1",
  tags: [[Any]] = [],
  overrides: [String: Any] = [:]
) -> [String: Any] {
  var row: [String: Any] = [
    "id": id,
    "pubkey": videoAuthor,
    "kind": 34236,
    "platform": "vine",
    "d_tag": dTag,
    "title": "A synthetic loop",
    "author_name": "Synthetic Creator",
    "video_url": "https://media.divine.video/\(hash)",
    "loops": 1200,
    "views": 34,
    "tags": [["d", dTag]] + tags,
    "moderation_labels": [Any](),
    "content_labels": [Any](),
    "dimensions": "480x480",
  ]
  for (key, value) in overrides {
    if value is NSNull { row.removeValue(forKey: key) } else { row[key] = value }
  }
  return row
}

private func json(_ value: Any) -> Data {
  try! JSONSerialization.data(withJSONObject: value)
}

/// What the classic source keeps of `rows`.
private func decodedClassics(_ rows: [[String: Any]]) throws -> [WatchVideo] {
  try WatchFeedAPI.decodePage(json(rows), source: .classics, after: nil).videos
}

/// What the popular source keeps of `rows`.
private func decodedPopular(_ rows: [[String: Any]]) throws -> [WatchVideo] {
  try WatchFeedAPI.decodePage(json(["data": rows]), source: .popular, after: nil).videos
}

/// A page whose cursor is a classic offset, for tests that page by number.
private func page(_ videos: [WatchVideo], next: Int?) -> WatchVideoPage {
  WatchVideoPage(
    videos: videos,
    next: next.map { WatchFeedCursor(popular: nil, popularHasMore: false, classicsOffset: $0) })
}

private func video(
  id: String = String(repeating: "1", count: 64),
  hash: String? = videoHash,
  dTag: String = "vine-1"
) -> WatchVideo {
  WatchVideo(
    id: id,
    authorID: videoAuthor,
    authorName: "Synthetic Creator",
    title: "A synthetic loop",
    mediaURL: URL(string: "https://media.divine.video/\(hash ?? "not-a-hash")")!,
    contentHash: hash,
    deduplicationKey: "34236:\(videoAuthor):\(dTag)",
    loopCount: 1
  )
}

private func queryItems(of url: URL) -> [String: String] {
  Dictionary(
    uniqueKeysWithValues: (URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? [])
      .map { ($0.name, $0.value ?? "") })
}

private func httpResponse(_ url: URL, status: Int = 200) -> HTTPURLResponse {
  HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!
}

/// Counts requests across the concurrent tasks a check starts.
private final class RequestLog: @unchecked Sendable {
  private let lock = NSLock()
  private var urls: [URL] = []

  func record(_ url: URL) {
    lock.lock()
    urls.append(url)
    lock.unlock()
  }

  var requested: [URL] {
    lock.lock()
    defer { lock.unlock() }
    return urls
  }
}

final class DivineWatchFeedAPITests: XCTestCase {
  func testClassicsAreAskedForByLoopsUnderTheStrictProfile() throws {
    let first = try WatchFeedAPI.pageURL(.classics, after: nil)
    XCTAssertEqual(first.scheme, "https")
    XCTAssertEqual(first.host, "api.divine.video")
    XCTAssertEqual(first.path, "/api/videos")
    XCTAssertEqual(
      queryItems(of: first),
      [
        "limit": "10", "moderation_profile": "strict",
        "classic": "true", "platform": "vine", "sort": "loops",
      ])

    let later = try WatchFeedAPI.pageURL(.classics, after: "30")
    XCTAssertEqual(queryItems(of: later)["offset"], "30")
  }

  func testPopularVideosAreAskedForFromEverySourceUnderTheStrictProfile() throws {
    let first = try WatchFeedAPI.pageURL(.popular, after: nil)
    XCTAssertEqual(first.host, "api.divine.video")
    XCTAssertEqual(first.path, "/api/v2/videos")
    XCTAssertEqual(
      queryItems(of: first),
      ["limit": "20", "moderation_profile": "strict", "sort": "popular", "period": "today"])

    let later = try WatchFeedAPI.pageURL(.popular, after: "o:20")
    XCTAssertEqual(queryItems(of: later)["cursor"], "o:20")
  }

  func testNoRequestAsksTheServerToIncludeHiddenLabels() throws {
    for source in [WatchFeedSource.popular, .classics] {
      let query = queryItems(of: try WatchFeedAPI.pageURL(source, after: nil))
      XCTAssertEqual(query["moderation_profile"], "strict")
      // Either of these would undo the profile.
      XCTAssertNil(query["nsfw"])
      XCTAssertNil(query["content_safety"])
    }
  }

  func testPagesStayUnderTheSizeTheStrictProfileServes() {
    XCTAssertLessThan(WatchFeedAPI.pageSize(for: .popular), 25)
    XCTAssertLessThan(WatchFeedAPI.pageSize(for: .classics), 25)
  }

  func testInvalidClassicOffsetsFailWithoutOverflow() {
    XCTAssertThrowsError(try WatchFeedAPI.pageURL(.classics, after: "-1"))
    XCTAssertThrowsError(try WatchFeedAPI.pageURL(.classics, after: String(Int.max)))
    XCTAssertThrowsError(try WatchFeedAPI.pageURL(.classics, after: "ten"))
    XCTAssertThrowsError(
      try WatchFeedAPI.decodePage(json([Any]()), source: .classics, after: String(Int.max - 5)))
  }

  func testDecodingKeepsServerOrderAndReadsWhatTheWatchShows() throws {
    let second = String(repeating: "2", count: 64)
    let otherHash = String(repeating: "d", count: 64)
    let videos = try decodedClassics([
      videoRow(),
      videoRow(id: second, hash: otherHash, dTag: "vine-2", overrides: ["author_name": ""]),
    ])
    XCTAssertEqual(videos.map(\.id), [String(repeating: "1", count: 64), second])
    XCTAssertEqual(videos[0].authorName, "Synthetic Creator")
    XCTAssertEqual(videos[0].title, "A synthetic loop")
    XCTAssertEqual(videos[0].loopCount, 1234)
    XCTAssertEqual(videos[0].contentHash, videoHash)
    XCTAssertEqual(videos[0].deduplicationKey, "34236:\(videoAuthor):vine-1")
    XCTAssertNil(videos[1].authorName)
  }

  func testAVideoRepublishedUnderANewEventIDAppearsOnce() throws {
    let videos = try decodedClassics([
      videoRow(),
      videoRow(id: String(repeating: "2", count: 64)),
    ])
    XCTAssertEqual(videos.count, 1)
  }

  func testTheNextClassicOffsetAdvancesByThePageSizeEvenWhenRowsAreFiltered() throws {
    let rows = [
      videoRow(),
      videoRow(id: String(repeating: "2", count: 64), dTag: "vine-2", overrides: ["blocked": true]),
    ]
    let page = try WatchFeedAPI.decodePage(json(rows), source: .classics, after: "20")
    XCTAssertEqual(page.videos.count, 1)
    XCTAssertEqual(page.next, "30")
  }

  func testAnEmptyPageOrAnExplicitEndStopsPaging() throws {
    XCTAssertNil(
      try WatchFeedAPI.decodePage(json([Any]()), source: .classics, after: nil).next)
    let ended: [String: Any] = [
      "data": [videoRow()], "pagination": ["has_more": false, "next_cursor": "o:20"],
    ]
    for source in [WatchFeedSource.popular, .classics] {
      let page = try WatchFeedAPI.decodePage(json(ended), source: source, after: nil)
      XCTAssertEqual(page.videos.count, 1)
      XCTAssertNil(page.next)
    }
  }

  func testThePopularFeedHandsBackTheServersCursor() throws {
    let more: [String: Any] = [
      "data": [videoRow()], "pagination": ["has_more": true, "next_cursor": "o:20"],
    ]
    XCTAssertEqual(
      try WatchFeedAPI.decodePage(json(more), source: .popular, after: nil).next, "o:20")
    // A cursor the server repeats would load the same page forever.
    XCTAssertNil(
      try WatchFeedAPI.decodePage(json(more), source: .popular, after: "o:20").next)
    let noCursor: [String: Any] = ["data": [videoRow()], "pagination": ["has_more": true]]
    XCTAssertNil(
      try WatchFeedAPI.decodePage(json(noCursor), source: .popular, after: nil).next)
  }

  func testTheLegacyVideosEnvelopeIsRead() throws {
    let page = try WatchFeedAPI.decodePage(
      json(["videos": [videoRow()]]), source: .classics, after: nil)
    XCTAssertEqual(page.videos.count, 1)
    XCTAssertEqual(page.next, "10")
  }

  func testAnUnreadableResponseFailsInsteadOfLookingEmpty() {
    for source in [WatchFeedSource.popular, .classics] {
      XCTAssertThrowsError(
        try WatchFeedAPI.decodePage(Data("not json".utf8), source: source, after: nil))
      XCTAssertThrowsError(
        try WatchFeedAPI.decodePage(json(["unexpected": true]), source: source, after: nil))
    }
  }

  func testOnlySquareVideosAreKept() throws {
    func kept(_ dimensions: Any) throws -> Int {
      try decodedPopular([
        videoRow(overrides: ["platform": NSNull(), "dimensions": dimensions])
      ]).count
    }
    for square in ["1080x1080", "606x606", "480X480", "1080x1088"] {
      XCTAssertEqual(try kept(square), 1, square)
    }
    for other in ["1080x1920", "1920x1080", "1080x1150", "0x0", "wide", "1080", "", "x"] {
      XCTAssertEqual(try kept(other), 0, other)
    }
    // A video that does not say its size cannot be shown to be square.
    XCTAssertEqual(try kept(NSNull()), 0)
  }

  func testAVideoMadeOnDivineIsPopularButNotAClassic() throws {
    let native = videoRow(overrides: ["platform": NSNull(), "dimensions": "1080x1080"])
    XCTAssertEqual(try decodedPopular([native]).count, 1)
    XCTAssertEqual(try decodedClassics([native]).count, 0)
  }

  func testAVineWithNoRecordedSizeStillCountsAsSquare() throws {
    let unsized = videoRow(overrides: ["dimensions": NSNull()])
    XCTAssertEqual(try decodedClassics([unsized]).count, 1)
    XCTAssertEqual(try decodedPopular([unsized]).count, 1)
    // A recorded size wins over the assumption.
    let wide = videoRow(overrides: ["dimensions": "480x360"])
    XCTAssertEqual(try decodedClassics([wide]).count, 0)
  }

  func testTheSizeIsReadFromAnImetaTagWhenTheRowHasNone() throws {
    func kept(_ size: String) throws -> Int {
      try decodedPopular([
        videoRow(
          tags: [["imeta", "url https://media.divine.video/\(videoHash)", "dim \(size)"]],
          overrides: ["platform": NSNull(), "dimensions": NSNull()])
      ]).count
    }
    XCTAssertEqual(try kept("720x720"), 1)
    XCTAssertEqual(try kept("720x1280"), 0)
  }

  func testMalformedExpiredDeletedAndNonVineRowsAreLeftOutOfClassics() throws {
    let past = Date().timeIntervalSince1970 - 60
    let rows: [[String: Any]] = [
      videoRow(overrides: ["id": "short"]),
      videoRow(overrides: ["pubkey": NSNull()]),
      videoRow(overrides: ["platform": "divine"]),
      videoRow(overrides: ["platform": NSNull()]),
      videoRow(overrides: ["deleted": true]),
      videoRow(overrides: ["expiration": past]),
      videoRow(overrides: ["video_url": NSNull()]),
      videoRow(overrides: ["kind": 70000]),
    ]
    XCTAssertEqual(try decodedClassics(rows).count, 0)
  }

  func testEveryFormOfWarningKeepsAVideoOffTheWatch() throws {
    let rows: [[String: Any]] = [
      videoRow(overrides: ["moderation_labels": ["nudity"]]),
      videoRow(overrides: ["moderation_labels": ["a-label-this-version-does-not-know"]]),
      videoRow(overrides: ["content_warning_labels": ["violence"]]),
      videoRow(overrides: ["stats": ["moderation_labels": ["nudity"]]]),
      videoRow(tags: [["content-warning", "graphic"]]),
      videoRow(tags: [["content-warning"]]),
      videoRow(tags: [["l", "nudity", "content-warning"]]),
      videoRow(tags: [["L", "content-warning"], ["l", "nudity"]]),
      videoRow(tags: [["t", "NSFW"]]),
      videoRow(tags: [["t", " adult "]]),
    ]
    for row in rows {
      XCTAssertEqual(try decodedClassics([row]).count, 0, "\(row)")
    }
  }

  func testAMalformedTagOrLabelCannotEraseAWarningBesideIt() throws {
    let brokenTag = videoRow(tags: [[42], ["content-warning", "graphic"]])
    XCTAssertEqual(try decodedClassics([brokenTag]).count, 0)
    let brokenLabel = videoRow(overrides: ["moderation_labels": [42]])
    XCTAssertEqual(try decodedClassics([brokenLabel]).count, 0)
    let labelsNotAList = videoRow(overrides: ["moderation_labels": "nudity"])
    XCTAssertEqual(try decodedClassics([labelsNotAList]).count, 0)
  }

  func testDiscoveryLabelsAndOrdinaryHashtagsAreNotWarnings() throws {
    let row = videoRow(
      tags: [["t", "comedy"], ["L", "ugc"], ["l", "funny", "ugc"]],
      overrides: ["content_labels": ["comedy", "animals"]])
    XCTAssertEqual(try decodedClassics([row]).count, 1)
  }

  func testExplicitRestrictedStatesAreWithheld() throws {
    for flag in ["blocked", "quarantined", "age_restricted"] {
      XCTAssertEqual(try decodedClassics([videoRow(overrides: [flag: true])]).count, 0, flag)
    }
    for status in ["blocked", "Removed", "rejected", "deleted", "quarantined", "age_restricted"] {
      XCTAssertEqual(
        try decodedClassics([videoRow(overrides: ["moderation_status": status])]).count, 0, status)
    }
  }

  func testOnlyDivineHostedHTTPSMediaIsAccepted() throws {
    let rejected = [
      "http://media.divine.video/\(videoHash)",
      "https://media.divine.video.example.com/\(videoHash)",
      "https://example.com/\(videoHash)",
      "https://user:secret@media.divine.video/\(videoHash)",
      "https://media.divine.video:8443/\(videoHash)",
    ]
    for url in rejected {
      XCTAssertEqual(try decodedClassics([videoRow(overrides: ["video_url": url])]).count, 0, url)
    }
  }

  func testTheHashIsReadFromTheMediaURLNotFromWhatTheEventClaims() throws {
    let claimed = String(repeating: "e", count: 64)
    let videos = try decodedClassics([videoRow(overrides: ["sha256": claimed])])
    XCTAssertEqual(videos.first?.contentHash, videoHash)

    let withExtension = try decodedClassics([
      videoRow(overrides: ["video_url": "https://media.divine.video/\(videoHash).mp4"])
    ])
    XCTAssertEqual(withExtension.first?.contentHash, videoHash)
    XCTAssertEqual(
      withExtension.first?.mediaURL.absoluteString, "https://media.divine.video/\(videoHash)")
  }

  func testMediaIsReadFromAnImetaTagWhenTheRowHasNoURL() throws {
    let row = videoRow(
      tags: [["imeta", "url https://media.divine.video/\(videoHash)", "m video/mp4"]],
      overrides: ["video_url": NSNull()])
    XCTAssertEqual(try decodedClassics([row]).first?.contentHash, videoHash)
  }

  func testThreadOnlyRepliesStayOutOfTheFeed() throws {
    let reply = videoRow(tags: [["E", "root"], ["e", "parent"]])
    XCTAssertEqual(try decodedClassics([reply]).count, 0)
    let feedVisible = videoRow(
      tags: [["E", "root"], ["e", "parent"], ["divine:reply_visibility", "feed"]])
    XCTAssertEqual(try decodedClassics([feedVisible]).count, 1)
  }

  func testControlCharactersAndDirectionOverridesAreStrippedFromText() throws {
    let row = videoRow(overrides: ["title": "safe\u{202E}evil\u{0007}", "author_name": "\u{2066}Name"])
    let video = try XCTUnwrap(try decodedClassics([row]).first)
    XCTAssertEqual(video.title, "safeevil")
    XCTAssertEqual(video.authorName, "Name")
  }

  func testAnalyticsSentinelsAreNotShownAsLoopCounts() throws {
    let row = videoRow(overrides: ["loops": 2_147_483_647, "views": NSNull()])
    XCTAssertNil(try decodedClassics([row]).first?.loopCount)
  }

  func testPlaybackTriesTheSmallRenditionOfTheCheckedUploadFirst() {
    XCTAssertEqual(
      video().playbackCandidates.map(\.absoluteString),
      [
        "https://media.divine.video/\(videoHash)/480p.mp4",
        "https://media.divine.video/\(videoHash)",
      ])
    let unbound = WatchVideo(
      id: String(repeating: "1", count: 64), authorID: videoAuthor, authorName: nil, title: "",
      mediaURL: URL(string: "https://cdn.divine.video/some/other/path.mp4")!,
      contentHash: nil, deduplicationKey: "x", loopCount: nil)
    XCTAssertEqual(unbound.playbackCandidates, [unbound.mediaURL])
  }
}

final class DivineWatchMediaModerationCheckTests: XCTestCase {
  private func decision(_ fields: [String: Any]) throws -> Bool {
    try MediaModerationCheck.decodeDecision(json(fields), expectedHash: videoHash)
  }

  func testAnUnrestrictedOrUnclassifiedUploadIsAllowed() throws {
    XCTAssertTrue(
      try decision([
        "sha256": videoHash, "status": "safe", "moderated": true, "blocked": false,
        "quarantined": false, "age_restricted": false, "action": "SAFE",
      ]))
    XCTAssertTrue(
      try decision([
        "sha256": videoHash, "status": "unknown", "moderated": false, "blocked": false,
        "age_restricted": false,
      ]))
  }

  func testAnExplicitRestrictionIsDenied() throws {
    let base: [String: Any] = ["sha256": videoHash, "blocked": false, "age_restricted": false]
    for restriction in [
      ["blocked": true], ["age_restricted": true], ["quarantined": true],
      ["action": " Quarantine "],
    ] as [[String: Any]] {
      XCTAssertFalse(try decision(base.merging(restriction) { $1 }), "\(restriction)")
    }
  }

  func testAnAnswerThatCannotBeReadFailsInsteadOfAllowing() {
    let other = String(repeating: "f", count: 64)
    let unreadable: [[String: Any]] = [
      ["sha256": other, "blocked": false, "age_restricted": false],
      ["sha256": videoHash, "age_restricted": false],
      ["sha256": videoHash, "blocked": false],
      ["sha256": videoHash, "blocked": 0, "age_restricted": false],
      ["sha256": videoHash, "blocked": "false", "age_restricted": false],
      ["sha256": videoHash, "blocked": false, "age_restricted": false, "quarantined": "no"],
      ["sha256": videoHash, "blocked": false, "age_restricted": false, "action": 1],
    ]
    for fields in unreadable {
      XCTAssertThrowsError(try decision(fields), "\(fields)")
    }
    XCTAssertThrowsError(
      try MediaModerationCheck.decodeDecision(Data("[]".utf8), expectedHash: videoHash))
  }

  func testOnlyTheContentAddressedUploadCanBeLookedUp() {
    XCTAssertEqual(MediaModerationCheck.boundHash(video()), videoHash)
    XCTAssertNil(MediaModerationCheck.boundHash(video(hash: nil)))
    let mismatched = WatchVideo(
      id: String(repeating: "1", count: 64), authorID: videoAuthor, authorName: nil, title: "",
      mediaURL: URL(string: "https://media.divine.video/\(videoHash)/480p.mp4")!,
      contentHash: videoHash, deduplicationKey: "x", loopCount: nil)
    XCTAssertNil(MediaModerationCheck.boundHash(mismatched))
  }

  func testEachUploadIsAskedOnceAndUnboundVideosAreLeftOutWithoutARequest() async throws {
    let log = RequestLog()
    let otherHash = String(repeating: "d", count: 64)
    let check = MediaModerationCheck { url in
      log.record(url)
      let hash = url.lastPathComponent
      return (
        json(["sha256": hash, "blocked": hash == otherHash, "age_restricted": false]),
        httpResponse(url)
      )
    }
    let second = String(repeating: "2", count: 64)
    let third = String(repeating: "3", count: 64)
    let fourth = String(repeating: "4", count: 64)
    let allowed = try await check.allowedVideoIDs(in: [
      video(), video(id: second), video(id: third, hash: otherHash), video(id: fourth, hash: nil),
    ])
    XCTAssertEqual(allowed, [String(repeating: "1", count: 64), second])
    XCTAssertEqual(
      Set(log.requested.map(\.absoluteString)),
      [
        "https://moderation-api.divine.video/check-result/\(videoHash)",
        "https://moderation-api.divine.video/check-result/\(otherHash)",
      ])
    XCTAssertEqual(log.requested.count, 2)
  }

  func testAnIDSharedWithAnotherUploadIsAllowedOnlyWhenEveryUploadIs() async throws {
    let blockedHash = String(repeating: "d", count: 64)
    let check = MediaModerationCheck { url in
      let hash = url.lastPathComponent
      return (
        json(["sha256": hash, "blocked": hash == blockedHash, "age_restricted": false]),
        httpResponse(url)
      )
    }
    let shared = String(repeating: "5", count: 64)
    let withBlocked = try await check.allowedVideoIDs(in: [
      video(id: shared, dTag: "allowed"), video(id: shared, hash: blockedHash, dTag: "blocked"),
    ])
    XCTAssertEqual(withBlocked, [])

    let withUnbound = try await check.allowedVideoIDs(in: [
      video(id: shared, dTag: "allowed"), video(id: shared, hash: nil, dTag: "unbound"),
    ])
    XCTAssertEqual(withUnbound, [])

    let alone = try await check.allowedVideoIDs(in: [video(id: shared, dTag: "allowed")])
    XCTAssertEqual(alone, [shared])
  }

  func testAFailedLookupFailsThePage() async {
    let failing = MediaModerationCheck { _ in throw URLError(.timedOut) }
    do {
      _ = try await failing.allowedVideoIDs(in: [video()])
      XCTFail("A lookup that failed must not allow anything")
    } catch {
      XCTAssertEqual(error as? MediaModerationError, .unavailable)
    }

    let serverError = MediaModerationCheck { url in (Data(), httpResponse(url, status: 503)) }
    do {
      _ = try await serverError.allowedVideoIDs(in: [video()])
      XCTFail("A server error must not allow anything")
    } catch {
      XCTAssertEqual(error as? MediaModerationError, .unavailable)
    }
  }
}

final class DivineWatchMixedFeedTests: XCTestCase {
  private enum Upload {
    case allAllowed
    case only(Set<String>)
    case unavailable
  }

  private struct Moderation: MediaModerationChecking {
    let upload: Upload
    func allowedVideoIDs(in videos: [WatchVideo]) async throws -> Set<String> {
      switch upload {
      case .allAllowed: return Set(videos.map(\.id))
      case .only(let ids): return ids
      case .unavailable: throw MediaModerationError.unavailable
      }
    }
  }

  private static let enforced = [
    "X-Divine-Moderation-Profile": "strict", "X-Divine-TV-Policy": "strict-v1",
  ]

  /// What one source answers.
  private struct Source {
    var rows: [[String: Any]] = []
    /// The popular feed's next cursor; ignored by the classic feed.
    var next: String?
    var status = 200
    var headers = DivineWatchMixedFeedTests.enforced
  }

  private func id(_ number: Int) -> String { String(format: "%064d", number) }

  /// A square video made on Divine.
  private func native(_ number: Int) -> [String: Any] {
    videoRow(
      id: id(number), hash: String(format: "%064x", number), dTag: "video-\(number)",
      overrides: ["platform": NSNull(), "dimensions": "1080x1080"])
  }

  private func classic(_ number: Int) -> [String: Any] {
    videoRow(id: id(number), hash: String(format: "%064x", number), dTag: "classic-\(number)")
  }

  private func feed(
    popular: Source, classics: Source, upload: Upload = .allAllowed, log: RequestLog? = nil
  ) -> WatchFeed {
    WatchFeed(
      get: { url in
        log?.record(url)
        let isPopular = url.path == "/api/v2/videos"
        let source = isPopular ? popular : classics
        let body: Any =
          isPopular
          ? [
            "data": source.rows,
            "pagination": [
              "has_more": source.next != nil, "next_cursor": source.next ?? NSNull() as Any,
            ],
          ] as [String: Any]
          : source.rows
        return (
          json(body),
          HTTPURLResponse(
            url: url, statusCode: source.status, httpVersion: "HTTP/1.1",
            headerFields: source.headers)!
        )
      },
      mediaModeration: Moderation(upload: upload)
    )
  }

  func testPopularVideosAndClassicsAreTakenInTurn() async throws {
    let page = try await feed(
      popular: Source(rows: [native(1), native(2)], next: "o:20"),
      classics: Source(rows: [classic(11), classic(12), classic(13)])
    ).page(after: .start)
    XCTAssertEqual(page.videos.map(\.id), [id(1), id(11), id(2), id(12), id(13)])
    XCTAssertEqual(
      page.next, WatchFeedCursor(popular: "o:20", popularHasMore: true, classicsOffset: 10))
  }

  func testAVideoThatIsNotSquareIsLeftOutOfTheMix() async throws {
    let portrait = videoRow(
      id: id(3), hash: String(format: "%064x", 3), dTag: "video-3",
      overrides: ["platform": NSNull(), "dimensions": "1080x1920"])
    let page = try await feed(
      popular: Source(rows: [portrait, native(1)], next: "o:20"), classics: Source()
    ).page(after: .start)
    XCTAssertEqual(page.videos.map(\.id), [id(1)])
  }

  func testAVideoInBothSourcesAppearsOnce() async throws {
    let page = try await feed(
      popular: Source(rows: [classic(11), native(1)]), classics: Source(rows: [classic(11)])
    ).page(after: .start)
    XCTAssertEqual(page.videos.map(\.id), [id(11), id(1)])
  }

  func testTheNextPageContinuesEachSourceWhereItStopped() async throws {
    let log = RequestLog()
    let source = feed(
      popular: Source(rows: [native(1)], next: "o:40"),
      classics: Source(rows: [classic(11)]), log: log)
    _ = try await source.page(
      after: WatchFeedCursor(popular: "o:20", popularHasMore: true, classicsOffset: 10))
    let queries = log.requested.map(queryItems(of:))
    XCTAssertEqual(queries.first { $0["sort"] == "popular" }?["cursor"], "o:20")
    XCTAssertEqual(queries.first { $0["sort"] == "loops" }?["offset"], "10")
    XCTAssertEqual(log.requested.count, 2)
  }

  func testASourceWithNothingMoreIsNotAskedAgainAndTheFeedEndsWhenBothAreDone() async throws {
    let log = RequestLog()
    let source = feed(
      popular: Source(rows: [native(1)], next: nil), classics: Source(rows: []), log: log)
    let last = try await source.page(after: .start)
    XCTAssertEqual(last.videos.map(\.id), [id(1)])
    XCTAssertNil(last.next)

    let classicsOnly = WatchFeedCursor(popular: nil, popularHasMore: false, classicsOffset: 10)
    _ = try await source.page(after: classicsOnly)
    XCTAssertEqual(log.requested.count, 3)
    XCTAssertEqual(log.requested.last?.path, "/api/videos")

    let done = WatchFeedCursor(popular: nil, popularHasMore: false, classicsOffset: nil)
    let nothing = try await source.page(after: done)
    XCTAssertEqual(nothing, WatchVideoPage(videos: [], next: nil))
    XCTAssertEqual(log.requested.count, 3)
  }

  func testOneSourceFailingLeavesTheOthersVideosAndIsAskedAgainNextTime() async throws {
    let page = try await feed(
      popular: Source(rows: [native(1)], next: "o:20", status: 502),
      classics: Source(rows: [classic(11)])
    ).page(after: .start)
    XCTAssertEqual(page.videos.map(\.id), [id(11)])
    // The popular feed's place is unchanged, so the next page asks it again.
    XCTAssertEqual(
      page.next, WatchFeedCursor(popular: nil, popularHasMore: true, classicsOffset: 10))
  }

  func testBothSourcesFailingFailsThePage() async {
    do {
      _ = try await feed(
        popular: Source(status: 503), classics: Source(status: 503)
      ).page(after: .start)
      XCTFail("Both sources answered 503")
    } catch {
      XCTAssertEqual(error as? WatchFeedError, .httpStatus(503))
    }
  }

  func testASourceTheServerDidNotMarkAsFilteredContributesNothing() async throws {
    let unmarked: [[String: String]] = [
      [:],
      ["X-Divine-Moderation-Profile": "strict"],
      ["X-Divine-Moderation-Profile": "default", "X-Divine-TV-Policy": "strict-v1"],
      ["X-Divine-Moderation-Profile": "strict", "X-Divine-TV-Policy": "strict-v2"],
    ]
    for headers in unmarked {
      let page = try await feed(
        popular: Source(rows: [native(1)], next: "o:20", headers: headers),
        classics: Source(rows: [classic(11)])
      ).page(after: .start)
      XCTAssertEqual(page.videos.map(\.id), [id(11)], "\(headers)")

      do {
        _ = try await feed(
          popular: Source(rows: [native(1)], headers: headers),
          classics: Source(rows: [classic(11)], headers: headers)
        ).page(after: .start)
        XCTFail("Shown without the server confirming its filter: \(headers)")
      } catch {
        XCTAssertEqual(error as? WatchFeedError, .moderationNotEnforced, "\(headers)")
      }
    }
  }

  func testHeaderNamesAreMatchedWhateverTheirCase() async throws {
    let lowercase = ["x-divine-moderation-profile": "strict", "x-divine-tv-policy": "strict-v1"]
    let page = try await feed(
      popular: Source(rows: [native(1)], headers: lowercase),
      classics: Source(rows: [classic(11)], headers: lowercase)
    ).page(after: .start)
    XCTAssertEqual(page.videos.count, 2)
  }

  func testAVideoMustAlsoPassTheUploadCheck() async throws {
    let page = try await feed(
      popular: Source(rows: [native(1), native(2)], next: "o:20"),
      classics: Source(rows: [classic(11)]), upload: .only([id(2), id(11)])
    ).page(after: .start)
    XCTAssertEqual(page.videos.map(\.id), [id(11), id(2)])
    XCTAssertEqual(
      page.next, WatchFeedCursor(popular: "o:20", popularHasMore: true, classicsOffset: 10))
  }

  func testAFailedUploadCheckFailsThePageInsteadOfShowingUncheckedVideos() async {
    do {
      _ = try await feed(
        popular: Source(rows: [native(1)]), classics: Source(rows: [classic(11)]),
        upload: .unavailable
      ).page(after: .start)
      XCTFail("Moderation was unavailable")
    } catch {
      XCTAssertEqual(error as? MediaModerationError, .unavailable)
    }
  }
}

@MainActor
final class DivineWatchFeedModelTests: XCTestCase {
  private final class Player: WatchVideoPlaying {
    var onFailure: ((WatchVideo) -> Void)?
    private(set) var played: [String] = []
    private(set) var stops = 0
    private(set) var pauseToggles = 0

    func play(_ video: WatchVideo) { played.append(video.id) }
    func togglePause() { pauseToggles += 1 }
    func stop() { stops += 1 }
  }

  /// Answers each offset from a script; an offset with no entry fails.
  private final class Feed: WatchFeedLoading, @unchecked Sendable {
    private let lock = NSLock()
    private var pages: [Int: WatchVideoPage]
    private var requests: [Int] = []
    private let delays: [Int: UInt64]

    /// - Parameter delays: Nanoseconds to hold the answer for an offset.
    init(_ pages: [Int: WatchVideoPage], delays: [Int: UInt64] = [:]) {
      self.pages = pages
      self.delays = delays
    }

    var requested: [Int] {
      lock.lock()
      defer { lock.unlock() }
      return requests
    }

    func set(_ page: WatchVideoPage, at offset: Int) {
      lock.lock()
      pages[offset] = page
      lock.unlock()
    }

    func page(after cursor: WatchFeedCursor) async throws -> WatchVideoPage {
      let offset = cursor.classicsOffset ?? -1
      let page = record(offset)
      if let delay = delays[offset] { try await Task.sleep(nanoseconds: delay) }
      guard let page else { throw WatchFeedError.httpStatus(503) }
      return page
    }

    private func record(_ offset: Int) -> WatchVideoPage? {
      lock.lock()
      defer { lock.unlock() }
      requests.append(offset)
      return pages[offset]
    }
  }

  private func videos(_ range: ClosedRange<Int>) -> [WatchVideo] {
    range.map { number in
      let id = String(format: "%064d", number)
      return video(id: id, hash: String(format: "%064x", number), dTag: "vine-\(number)")
    }
  }

  private func id(_ number: Int) -> String { String(format: "%064d", number) }

  /// Loading runs in a task the model owns, so tests wait for its effect.
  private func waitUntil(
    _ condition: @autoclosure () -> Bool, file: StaticString = #filePath, line: UInt = #line
  ) async {
    for _ in 0..<400 where !condition() {
      try? await Task.sleep(nanoseconds: 5_000_000)
    }
    XCTAssertTrue(condition(), "timed out", file: file, line: line)
  }

  func testNothingLoadsOrPlaysUntilTheScreenIsShowing() async {
    let feed = Feed([0: page(videos(1...5), next: 10)])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    XCTAssertEqual(model.phase, .loading)
    XCTAssertNil(model.current)
    try? await Task.sleep(nanoseconds: 20_000_000)
    XCTAssertEqual(feed.requested, [])

    model.setActive(true)
    await waitUntil(model.phase == .playing)
    XCTAssertEqual(model.current?.id, id(1))
    XCTAssertEqual(player.played, [id(1)])
  }

  func testNextAndPreviousMoveThroughTheVideosAndTheNextPageLoadsAhead() async {
    let feed = Feed([
      0: page(videos(1...5), next: 10),
      10: page(videos(6...8), next: nil),
    ])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    model.setActive(true)
    await waitUntil(model.phase == .playing)

    model.next()
    XCTAssertEqual(model.current?.id, id(2))
    XCTAssertEqual(feed.requested, [0])
    model.next()
    // Three Vines are left ahead, so the next page is asked for.
    await waitUntil(model.videos.count == 8)
    XCTAssertEqual(feed.requested, [0, 10])

    model.previous()
    XCTAssertEqual(model.current?.id, id(2))
    model.previous()
    model.previous()
    XCTAssertEqual(model.current?.id, id(1))
    XCTAssertEqual(player.played, [id(1), id(2), id(3), id(2), id(1)])
  }

  func testTheLastVideoOfTheArchiveLeadsBackToTheFirst() async {
    let feed = Feed([0: page(videos(1...2), next: nil)])
    let model = WatchFeedModel(feed: feed, player: Player())
    model.setActive(true)
    await waitUntil(model.phase == .playing)
    model.next()
    model.next()
    XCTAssertEqual(model.current?.id, id(1))
  }

  func testAFailedFirstLoadOffersARetry() async {
    let feed = Feed([:])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    model.setActive(true)
    await waitUntil(model.phase == .failed)
    XCTAssertNil(model.current)
    XCTAssertEqual(player.played, [])

    feed.set(page(videos(1...2), next: nil), at: 0)
    model.retry()
    XCTAssertEqual(model.phase, .loading)
    await waitUntil(model.phase == .playing)
    XCTAssertEqual(player.played, [id(1)])
  }

  func testRetryAfterTheLastVideoFailedAtTheEndPlaysItAgain() async {
    let feed = Feed([0: page(videos(1...1), next: nil)])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    model.setActive(true)
    await waitUntil(model.phase == .playing)

    player.onFailure?(model.videos[0])
    XCTAssertEqual(model.phase, .failed)
    XCTAssertEqual(model.videos, [])

    model.retry()
    await waitUntil(model.phase == .playing)
    XCTAssertEqual(model.current?.id, id(1))
    XCTAssertEqual(player.played, [id(1), id(1)])
  }

  func testPagesWithEveryVideoWithheldAreSkippedButNotForever() async {
    let empty = { (next: Int?) in page([], next: next) }
    let found = Feed([
      0: empty(10), 10: empty(20),
      20: page(videos(1...1), next: 30),
    ])
    let model = WatchFeedModel(feed: found, player: Player())
    model.setActive(true)
    await waitUntil(model.phase == .playing)
    XCTAssertEqual(found.requested, [0, 10, 20])

    let barren = Feed(Dictionary(uniqueKeysWithValues: (0..<20).map { ($0 * 10, empty($0 * 10 + 10)) }))
    let stuck = WatchFeedModel(feed: barren, player: Player())
    stuck.setActive(true)
    await waitUntil(stuck.phase == .failed)
    XCTAssertEqual(barren.requested.count, 5)
  }

  func testAVideoSeenOnAnEarlierPageIsNotAddedAgain() async {
    let feed = Feed([
      0: page(videos(1...3), next: 10),
      10: page(videos(3...4), next: nil),
    ])
    let model = WatchFeedModel(feed: feed, player: Player())
    model.setActive(true)
    await waitUntil(model.phase == .playing)
    model.next()
    await waitUntil(model.videos.count == 4)
    XCTAssertEqual(model.videos.map(\.id), [id(1), id(2), id(3), id(4)])
  }

  func testALaterPageThatFailsLeavesTheLoadedVideosPlaying() async {
    let feed = Feed([0: page(videos(1...2), next: 10)])
    let model = WatchFeedModel(feed: feed, player: Player())
    model.setActive(true)
    await waitUntil(model.phase == .playing)
    model.next()
    await waitUntil(feed.requested == [0, 10])
    try? await Task.sleep(nanoseconds: 20_000_000)
    XCTAssertEqual(model.phase, .playing)
    XCTAssertEqual(model.current?.id, id(2))
  }

  func testAVideoThatWillNotPlayIsDroppedAndTheNextOnePlays() async {
    let feed = Feed([0: page(videos(1...3), next: nil)])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    model.setActive(true)
    await waitUntil(model.phase == .playing)

    player.onFailure?(model.videos[0])
    XCTAssertEqual(model.videos.map(\.id), [id(2), id(3)])
    XCTAssertEqual(model.current?.id, id(2))
    XCTAssertEqual(player.played, [id(1), id(2)])

    model.next()
    player.onFailure?(model.videos[1])
    XCTAssertEqual(model.current?.id, id(2))
  }

  func testVideosThatAllFailWhileThePageAfterIsLoadingDoNotLeaveTheScreenStuck() async {
    let feed = Feed(
      [
        0: page(videos(1...2), next: 10),
        10: page(videos(3...4), next: nil),
      ], delays: [10: 150_000_000])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    model.setActive(true)
    await waitUntil(model.phase == .playing)

    model.next()
    await waitUntil(feed.requested == [0, 10])
    // Both loaded Vines fail before the next page has arrived.
    player.onFailure?(model.videos[1])
    player.onFailure?(model.videos[0])
    XCTAssertEqual(model.phase, .loading)

    await waitUntil(model.phase == .playing)
    XCTAssertEqual(model.current?.id, id(3))
    XCTAssertEqual(player.played.last, id(3))
  }

  func testThreeVideosFailingInARowStopPlaybackAndOfferARetry() async {
    let feed = Feed([0: page(videos(1...5), next: 10)])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    model.setActive(true)
    await waitUntil(model.phase == .playing)

    for _ in 0..<3 { player.onFailure?(model.videos[model.index]) }
    XCTAssertEqual(model.phase, .failed)
    XCTAssertNil(model.current)
    XCTAssertEqual(player.stops, 1)
    // Three were tried; the fourth was not started.
    XCTAssertEqual(player.played, [id(1), id(2), id(3)])

    model.retry()
    XCTAssertEqual(model.phase, .playing)
    XCTAssertEqual(model.current?.id, id(4))
    XCTAssertEqual(player.played.last, id(4))
  }

  func testAFailureAfterTheViewerMovesOnStartsTheCountAgain() async {
    let feed = Feed([0: page(videos(1...8), next: nil)])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    model.setActive(true)
    await waitUntil(model.phase == .playing)

    player.onFailure?(model.videos[model.index])
    player.onFailure?(model.videos[model.index])
    model.next()
    player.onFailure?(model.videos[model.index])
    player.onFailure?(model.videos[model.index])
    XCTAssertEqual(model.phase, .playing)
  }

  func testLeavingTheScreenStopsPlaybackAndComingBackResumesTheSameVideo() async {
    let feed = Feed([0: page(videos(1...5), next: nil)])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    model.setActive(true)
    await waitUntil(model.phase == .playing)
    model.next()

    model.setActive(false)
    XCTAssertEqual(player.stops, 1)
    model.next()
    // Moving on while hidden changes the Vine but starts nothing.
    XCTAssertEqual(player.played, [id(1), id(2)])

    model.setActive(true)
    XCTAssertEqual(player.played, [id(1), id(2), id(3)])
    XCTAssertEqual(feed.requested, [0])
  }

  func testPauseIsPassedToThePlayerOnlyWhileAVideoIsUp() async {
    let feed = Feed([0: page(videos(1...1), next: nil)])
    let player = Player()
    let model = WatchFeedModel(feed: feed, player: player)
    model.togglePause()
    XCTAssertEqual(player.pauseToggles, 0)
    model.setActive(true)
    await waitUntil(model.phase == .playing)
    model.togglePause()
    XCTAssertEqual(player.pauseToggles, 1)
  }
}
