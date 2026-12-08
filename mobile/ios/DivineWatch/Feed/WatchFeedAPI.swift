// ABOUTME: The requests behind the Watch's feed and how their responses are read.
// ABOUTME: Two sources, both under the server's strict profile: popular videos and classic Vines.

import Foundation

/// Where the Watch's videos come from.
enum WatchFeedSource {
  /// What people are watching today, from every source.
  case popular
  /// The most-looped videos from the Vine archive.
  case classics
}

/// One source's page, after the feed's own filtering.
struct WatchSourcePage: Equatable {
  let videos: [WatchVideo]

  /// What to pass to get the following page, or `nil` at the end.
  let next: String?
}

/// The video lists on Divine's REST API that the Watch reads.
///
/// The Watch shows square videos only, and the API has no filter for a
/// video's shape, so rows of other shapes are dropped here.
///
/// A response is untrusted input. A row that is malformed, restricted or
/// carries a warning is left out; it never fails the page for its neighbours.
enum WatchFeedAPI {
  static let host = "api.divine.video"

  /// The moderation profile the Watch asks the server to enforce: the
  /// strict public policy the API offers screens with no reveal flow.
  static let moderationProfile = "strict"

  /// What the server answers in `X-Divine-TV-Policy` when it enforced that
  /// profile. A response without it was not filtered and must not be shown.
  static let enforcedPolicy = "strict-v1"

  /// How far a video's width and height may differ, as a share of the longer
  /// side, and still count as square. Encoders round to even sizes.
  private static let squareTolerance = 0.02

  /// Rows asked for per request. Under the strict profile the API answered
  /// 502 to pages of 25 rows and more when this was written, and reliably
  /// served 20. About one popular video in five is square, so the popular
  /// source asks for as many as it safely can.
  static func pageSize(for source: WatchFeedSource) -> Int {
    switch source {
    case .popular: return 20
    case .classics: return 10
    }
  }

  /// The request for one page of `source`, starting after `token`: the
  /// popular feed's cursor, or the classic feed's offset in decimal.
  static func pageURL(_ source: WatchFeedSource, after token: String?) throws -> URL {
    var parts = URLComponents()
    parts.scheme = "https"
    parts.host = host
    var query = [
      URLQueryItem(name: "limit", value: String(pageSize(for: source))),
      URLQueryItem(name: "moderation_profile", value: moderationProfile),
    ]
    switch source {
    case .popular:
      parts.path = "/api/v2/videos"
      query += [
        URLQueryItem(name: "sort", value: "popular"),
        URLQueryItem(name: "period", value: "today"),
      ]
      if let token { query.append(URLQueryItem(name: "cursor", value: token)) }
    case .classics:
      // The route `FunnelcakeApiClient.getClassicVines` uses in the Flutter app.
      parts.path = "/api/videos"
      query += [
        URLQueryItem(name: "classic", value: "true"),
        URLQueryItem(name: "platform", value: "vine"),
        URLQueryItem(name: "sort", value: "loops"),
      ]
      let offset = try classicsOffset(token)
      if offset > 0 { query.append(URLQueryItem(name: "offset", value: String(offset))) }
    }
    parts.queryItems = query
    guard let url = parts.url else { throw WatchFeedError.invalidResponse }
    return url
  }

  /// Reads one page of `source` that was requested after `token`. Server
  /// order is kept and a video appears once.
  ///
  /// The classic feed pages by offset. Its next offset advances by the page
  /// size asked for, not by what survived filtering or by a short page, as
  /// `VideosRepository.getClassicVideos` does: counting survivors would
  /// request the same rows again. The popular feed hands back its own cursor.
  static func decodePage(
    _ data: Data,
    source: WatchFeedSource,
    after token: String?,
    policy: WatchContentPolicy = WatchContentPolicy(),
    now: Date = Date()
  ) throws -> WatchSourcePage {
    let offset = source == .classics ? try classicsOffset(token) : 0
    guard let root = try? JSONSerialization.jsonObject(with: data) else {
      throw WatchFeedError.invalidResponse
    }
    let rows: [Any]
    var pagination: [String: Any] = [:]
    if let array = root as? [Any] {
      rows = array
    } else if let envelope = root as? [String: Any],
      let array = (envelope["data"] ?? envelope["videos"]) as? [Any]
    {
      rows = array
      pagination = envelope["pagination"] as? [String: Any] ?? [:]
    } else {
      throw WatchFeedError.invalidResponse
    }
    var seen = Set<String>()
    let videos = rows.compactMap { row -> WatchVideo? in
      guard let object = row as? [String: Any],
        let video = decodeVideo(object, source: source, policy: policy, now: now),
        seen.insert(video.deduplicationKey).inserted
      else { return nil }
      return video
    }
    let serverHasMore = (pagination["has_more"] as? Bool) != false
    let next: String?
    switch source {
    case .classics:
      next = !rows.isEmpty && serverHasMore ? String(offset + pageSize(for: .classics)) : nil
    case .popular:
      // A cursor the server repeats would load the same page forever.
      let cursor = nonempty(pagination["next_cursor"])
      next = serverHasMore && cursor != token ? cursor : nil
    }
    return WatchSourcePage(videos: videos, next: next)
  }

  /// The classic feed's offset from its token. `nil` is the first page.
  private static func classicsOffset(_ token: String?) throws -> Int {
    guard let token else { return 0 }
    let limit = pageSize(for: .classics)
    guard let offset = Int(token), offset >= 0, offset <= Int.max - limit else {
      throw WatchFeedError.invalidCursor
    }
    return offset
  }

  /// Whether a `WIDTHxHEIGHT` value describes a square video.
  static func isSquare(_ dimensions: String) -> Bool {
    let parts = dimensions.lowercased().split(separator: "x", omittingEmptySubsequences: false)
    guard parts.count == 2,
      let width = Int(parts[0].trimmingCharacters(in: .whitespaces)),
      let height = Int(parts[1].trimmingCharacters(in: .whitespaces)),
      (1...65535).contains(width), (1...65535).contains(height)
    else { return false }
    let longer = Double(max(width, height))
    return Double(abs(width - height)) <= longer * squareTolerance
  }

  private static func decodeVideo(
    _ json: [String: Any],
    source: WatchFeedSource,
    policy: WatchContentPolicy,
    now: Date
  ) -> WatchVideo? {
    let event = json["event"] as? [String: Any] ?? json
    let stats = json["stats"] as? [String: Any] ?? json
    guard let id = hex64(event["id"]), let author = hex64(event["pubkey"]) else { return nil }
    // One malformed tag must not erase the warning tags beside it.
    let tags = (event["tags"] as? [Any] ?? []).compactMap { value -> [String]? in
      guard let fields = value as? [Any] else { return nil }
      return fields.map { ($0 as? String) ?? ($0 as? NSNumber)?.stringValue ?? "" }
    }
    func tag(_ name: String) -> String? {
      tags.first { $0.count > 1 && $0[0] == name }?[1]
    }
    let isFromVine = nonempty(json["platform"] ?? event["platform"]) == "vine"
    if source == .classics, !isFromVine { return nil }

    // Shape. Every Vine was square, so one whose size the feed left out
    // still counts. Any other video must say it is square.
    let imetaSizes = tags.filter { $0.first == "imeta" }.flatMap { $0.dropFirst() }
      .filter { $0.hasPrefix("dim ") }.map { String($0.dropFirst(4)) }
    let sizes =
      [event["dimensions"], json["dimensions"], stats["dimensions"], tag("dim")]
      .compactMap { nonempty($0) } + imetaSizes
    if let size = sizes.first {
      guard isSquare(size) else { return nil }
    } else if !isFromVine {
      return nil
    }

    let containers = [json, event, stats]
    let moderation = containers.flatMap { safetyLabels($0["moderation_labels"]) }
    // `content_labels` is discovery metadata, not a creator's warning.
    var warnings = containers.flatMap { safetyLabels($0["content_warning_labels"]) }
    let namespaces = Set(tags.filter { $0.count > 1 && $0[0] == "L" }.map { $0[1] })
    for values in tags where !values.isEmpty {
      if values[0] == "content-warning" {
        warnings.append(values.count > 1 ? (nonempty(values[1]) ?? "content-warning") : "content-warning")
      }
      if values.count > 1, values[0] == "l",
        (values.count > 2 && values[2] == "content-warning")
          || (values.count == 2 && namespaces == ["content-warning"])
      {
        warnings.append(nonempty(values[1]) ?? "content-warning")
      }
      if values.count > 1, values[0] == "t",
        ["nsfw", "adult"].contains(
          values[1].trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
      {
        warnings.append("nudity")
      }
    }
    guard policy.allows(moderationLabels: moderation, warningLabels: warnings) else { return nil }

    if let expiration = number(event["expiration"] ?? tag("expiration")),
      expiration <= now.timeIntervalSince1970
    {
      return nil
    }
    if (json["deleted"] as? Bool) == true || (event["deleted"] as? Bool) == true { return nil }
    for container in containers {
      if ["blocked", "quarantined", "age_restricted"].contains(where: { container[$0] as? Bool == true }) {
        return nil
      }
      if let status = nonempty(container["moderation_status"]),
        ["blocked", "removed", "rejected", "deleted", "quarantined", "age_restricted"]
          .contains(status.lowercased())
      {
        return nil
      }
    }

    var media = nonempty(event["video_url"] ?? json["video_url"]) ?? tag("url")
    if media == nil {
      for values in tags where values.first == "imeta" {
        if let item = values.dropFirst().first(where: { $0.hasPrefix("url ") }) {
          media = String(item.dropFirst(4))
          break
        }
      }
    }
    guard var mediaURL = httpsURL(media), WatchContentPolicy.allowsMediaURL(mediaURL) else {
      return nil
    }
    // The safety checks look the upload up by its hash, so the hash is read
    // from the URL the player will load. A hash the event merely claims must
    // not vouch for a different file.
    let firstPath = mediaURL.pathComponents.dropFirst().first
    let contentHash =
      hex64(firstPath)
      ?? firstPath.flatMap { path in
        path.hasSuffix(".mp4") ? hex64(String(path.dropLast(4))) : nil
      }
    if let contentHash, let canonical = URL(string: "https://media.divine.video/\(contentHash)") {
      mediaURL = canonical
    }

    let dTag = nonempty(event["d_tag"] ?? json["d_tag"]) ?? tag("d")
    let rawKind = number(event["kind"]) ?? 34236
    guard rawKind >= 0, rawKind <= 65535 else { return nil }
    let kind = Int(rawKind)
    // A reply that belongs to its thread stays out of feeds, as on the iPhone.
    // NIP-22 root and parent tags differ only by case.
    let hasRoot = ["E", "A"].contains { nonempty(tag($0)) != nil }
    let hasParent = ["e", "a"].contains { nonempty(tag($0)) != nil }
    if kind == 34236, hasRoot, hasParent, tag("divine:reply_visibility") != "feed" { return nil }
    let deduplicationKey: String
    if (30000...39999).contains(kind), let dTag {
      deduplicationKey = "\(kind):\(author):\(dTag)"
    } else {
      deduplicationKey = id
    }

    let archivedLoops = firstCount([
      stats["embedded_loops"], json["embedded_loops"], json["original_loops"],
      stats["loops"], stats["total_loops"], stats["computed_loops"],
      json["loops"], json["total_loops"], json["computed_loops"], tag("loops"),
    ])
    let views = firstCount([
      stats["views"], stats["view_count"], stats["total_views"],
      json["views"], json["view_count"], json["total_views"], tag("views"),
    ])
    return WatchVideo(
      id: id,
      authorID: author,
      authorName: (nonempty(event["author_name"] ?? json["author_name"])).flatMap {
        nonempty(display($0))
      },
      title: display(nonempty(event["title"]) ?? tag("title") ?? ""),
      mediaURL: mediaURL,
      contentHash: contentHash,
      deduplicationKey: deduplicationKey,
      loopCount: sumCounts(archivedLoops, views)
    )
  }

  // MARK: Field readers

  /// A count, or `nil` for a missing value and for the integer limits the
  /// analytics pipeline writes when it has no number.
  private static func count(_ value: Any?) -> Int? {
    let source: String
    if let string = value as? String {
      source = string.replacingOccurrences(of: ",", with: "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    } else if let numeric = value as? NSNumber, CFGetTypeID(numeric) != CFBooleanGetTypeID() {
      source = numeric.stringValue
    } else {
      return nil
    }
    let sentinels: Set<String> = [
      "2147483647", "4294967295", "9223372036854775807", "18446744073709551615",
    ]
    guard !sentinels.contains(source), let numeric = Double(source), numeric.isFinite,
      numeric >= 0, numeric < Double(Int.max)
    else { return nil }
    let result = Int(numeric)
    return sentinels.contains(String(result)) ? nil : result
  }

  private static func firstCount(_ values: [Any?]) -> Int? {
    values.lazy.compactMap(count).first
  }

  private static func sumCounts(_ first: Int?, _ second: Int?) -> Int? {
    guard first != nil || second != nil else { return nil }
    let sum = (first ?? 0).addingReportingOverflow(second ?? 0)
    return sum.overflow ? nil : sum.partialValue
  }

  private static func hex64(_ value: Any?) -> String? {
    guard let text = (value as? String)?.lowercased(), text.utf8.count == 64,
      text.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) })
    else { return nil }
    return text
  }

  private static func nonempty(_ value: Any?) -> String? {
    guard let text = value as? String else { return nil }
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
  }

  private static func number(_ value: Any?) -> Double? {
    let number = (value as? NSNumber)?.doubleValue ?? (value as? String).flatMap(Double.init)
    return number.flatMap { $0.isFinite ? $0 : nil }
  }

  /// Label values, keeping a placeholder for an entry that is not a string:
  /// a label that cannot be read still counts as a label.
  private static func safetyLabels(_ value: Any?) -> [String] {
    guard let value, !(value is NSNull) else { return [] }
    guard let values = value as? [Any] else { return ["content-warning"] }
    return values.map { ($0 as? String) ?? "content-warning" }
  }

  private static func httpsURL(_ value: String?) -> URL? {
    guard let value, let url = URL(string: value), url.scheme?.lowercased() == "https",
      let host = url.host, !host.isEmpty, url.user == nil, url.password == nil
    else { return nil }
    return url
  }

  /// Text safe to draw: without control characters, and without the
  /// direction overrides that could reorder the text around it.
  private static func display(_ value: String) -> String {
    String(
      String.UnicodeScalarView(
        value.unicodeScalars.filter {
          (!CharacterSet.controlCharacters.contains($0) || $0 == "\n")
            && !(0x202A...0x202E).contains($0.value) && !(0x2066...0x2069).contains($0.value)
        }))
  }
}
