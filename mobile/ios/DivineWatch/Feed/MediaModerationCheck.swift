// ABOUTME: Asks Divine's moderation service whether an upload is restricted.
// ABOUTME: Runs before the Watch loads a frame of it.

import Foundation

protocol MediaModerationChecking {
  /// The ids of the videos whose upload carries no restriction.
  ///
  /// An id shared by rows naming different uploads is allowed only when every
  /// one of them is, so one upload's answer never vouches for another.
  ///
  /// Throws when an answer could not be read. The caller shows nothing from
  /// the page then: a check that failed is not a check that passed.
  func allowedVideoIDs(in videos: [WatchVideo]) async throws -> Set<String>
}

enum MediaModerationError: Error, Equatable {
  case unavailable
}

/// The per-upload verdict at `moderation-api.divine.video/check-result/<hash>`.
///
/// As on the iPhone, an upload nobody has classified yet is not restricted;
/// only an explicit block, quarantine or age restriction withholds it.
struct MediaModerationCheck: MediaModerationChecking {
  static let host = "moderation-api.divine.video"

  /// Requests in flight at once. A page is ten uploads; the Watch shares the
  /// iPhone's connection and should not flood it.
  private static let concurrency = 4

  private let get: WatchHTTPGet

  init(get: @escaping WatchHTTPGet = WatchHTTP.get) {
    self.get = get
  }

  func allowedVideoIDs(in videos: [WatchVideo]) async throws -> Set<String> {
    // A video whose media is not the content-addressed upload cannot be
    // looked up, so it is left out without a request.
    var idsByHash: [String: [String]] = [:]
    var unboundIDs = Set<String>()
    for video in videos {
      guard let hash = Self.boundHash(video) else {
        unboundIDs.insert(video.id)
        continue
      }
      idsByHash[hash, default: []].append(video.id)
    }
    let hashes = idsByHash.keys.sorted()
    guard !hashes.isEmpty else { return [] }

    let get = self.get
    let verdicts = try await withThrowingTaskGroup(of: (String, Bool).self) { group in
      var verdicts: [String: Bool] = [:]
      var next = 0
      func addNext() {
        guard next < hashes.count else { return }
        let hash = hashes[next]
        next += 1
        group.addTask { (hash, try await Self.fetchDecision(hash, get: get)) }
      }
      for _ in 0..<Self.concurrency { addNext() }
      while let (hash, allowed) = try await group.next() {
        verdicts[hash] = allowed
        addNext()
      }
      return verdicts
    }
    var allowed = Set<String>()
    var denied = unboundIDs
    for (hash, ids) in idsByHash {
      if verdicts[hash] == true { allowed.formUnion(ids) } else { denied.formUnion(ids) }
    }
    return allowed.subtracting(denied)
  }

  private static func fetchDecision(_ hash: String, get: WatchHTTPGet) async throws -> Bool {
    guard let url = URL(string: "https://\(host)/check-result/\(hash)") else {
      throw MediaModerationError.unavailable
    }
    let data: Data
    let response: HTTPURLResponse
    do {
      (data, response) = try await get(url)
    } catch is CancellationError {
      throw CancellationError()
    } catch {
      throw MediaModerationError.unavailable
    }
    guard response.statusCode == 200 else { throw MediaModerationError.unavailable }
    return try decodeDecision(data, expectedHash: hash)
  }

  /// Whether the upload may be shown. Throws when the answer is for another
  /// upload or a field is not the type it should be: a restriction that
  /// cannot be read is not the absence of one.
  static func decodeDecision(_ data: Data, expectedHash: String) throws -> Bool {
    guard let expectedHash = hex64(expectedHash),
      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { throw MediaModerationError.unavailable }
    if let value = json["sha256"] {
      guard let returned = value as? String, hex64(returned) == expectedHash else {
        throw MediaModerationError.unavailable
      }
    }
    guard let blocked = boolean(json["blocked"]),
      let ageRestricted = boolean(json["age_restricted"])
    else { throw MediaModerationError.unavailable }
    guard !blocked, !ageRestricted else { return false }
    if let value = json["quarantined"] {
      guard let quarantined = boolean(value) else { throw MediaModerationError.unavailable }
      if quarantined { return false }
    }
    if let value = json["action"] {
      guard let action = value as? String else { throw MediaModerationError.unavailable }
      if action.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "quarantine" {
        return false
      }
    }
    // `moderated`, `status`, `needs_review` and the classifier scores describe
    // the review, they do not gate the feed. The iPhone ignores them too.
    return true
  }

  /// The hash to look up, only when `mediaURL` is exactly that upload.
  static func boundHash(_ video: WatchVideo) -> String? {
    guard let hash = hex64(video.contentHash),
      let url = URLComponents(url: video.mediaURL, resolvingAgainstBaseURL: false),
      url.scheme?.lowercased() == "https", url.host?.lowercased() == "media.divine.video",
      url.port == nil || url.port == 443, url.user == nil, url.password == nil,
      url.query == nil, url.fragment == nil, url.percentEncodedPath == "/" + hash
    else { return nil }
    return hash
  }

  /// A JSON `true` or `false`; `1` and `"true"` are not booleans here.
  private static func boolean(_ value: Any?) -> Bool? {
    guard let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() else {
      return nil
    }
    return number.boolValue
  }

  private static func hex64(_ value: String?) -> String? {
    guard let value, value.utf8.count == 64,
      value.utf8.allSatisfy({
        (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0)
      })
    else { return nil }
    return value.lowercased()
  }
}
