// ABOUTME: Loads a page of square videos the Watch is allowed to show.
// ABOUTME: Mixes popular videos with classic Vines; the server filters, the Watch confirms and re-checks.

import Foundation

protocol WatchFeedLoading {
  /// The page after `cursor`, holding only videos that passed every check.
  /// Throws when nothing could be read or a check could not be answered.
  func page(after cursor: WatchFeedCursor) async throws -> WatchVideoPage
}

/// The Watch's feed: square videos from what is popular today and from the
/// Vine archive, taken in turn.
///
/// Moderation is enforced where the labels live: the API applies its strict
/// public profile and says so in its response headers. The Watch uses a
/// source's page only when those headers are present, then applies its own
/// label policy and asks the moderation service about each upload as a
/// second look.
struct WatchFeed: WatchFeedLoading {
  private let get: WatchHTTPGet
  private let policy: WatchContentPolicy
  private let mediaModeration: MediaModerationChecking

  init(
    get: @escaping WatchHTTPGet = WatchHTTP.get,
    policy: WatchContentPolicy = WatchContentPolicy(),
    mediaModeration: MediaModerationChecking = MediaModerationCheck()
  ) {
    self.get = get
    self.policy = policy
    self.mediaModeration = mediaModeration
  }

  func page(after cursor: WatchFeedCursor) async throws -> WatchVideoPage {
    var next = cursor
    var popular: [WatchVideo] = []
    var classics: [WatchVideo] = []
    var attempts = 0
    var failures: [Error] = []

    // One source failing leaves the other's videos showing. Its place in
    // the cursor is kept, so the next page asks it again.
    if cursor.popularHasMore {
      attempts += 1
      do {
        let page = try await sourcePage(.popular, after: cursor.popular)
        popular = page.videos
        next.popular = page.next
        next.popularHasMore = page.next != nil
      } catch is CancellationError {
        throw CancellationError()
      } catch {
        failures.append(error)
      }
    }
    if let offset = cursor.classicsOffset {
      attempts += 1
      do {
        let page = try await sourcePage(.classics, after: offset > 0 ? String(offset) : nil)
        classics = page.videos
        next.classicsOffset = page.next.flatMap { Int($0) }
      } catch is CancellationError {
        throw CancellationError()
      } catch {
        failures.append(error)
      }
    }
    if let failure = failures.first, failures.count == attempts { throw failure }

    var seen = Set<String>()
    let mixed = Self.interleave(popular, classics).filter {
      seen.insert($0.deduplicationKey).inserted
    }
    guard !mixed.isEmpty else {
      return WatchVideoPage(videos: [], next: next.hasMore ? next : nil)
    }

    // A failed check throws and the page is not shown. Nothing here turns an
    // unanswered check into a video on screen.
    let allowed = try await mediaModeration.allowedVideoIDs(in: mixed)
    try Task.checkCancellation()
    return WatchVideoPage(
      videos: mixed.filter { allowed.contains($0.id) },
      next: next.hasMore ? next : nil
    )
  }

  private func sourcePage(
    _ source: WatchFeedSource, after token: String?
  ) async throws -> WatchSourcePage {
    let url = try WatchFeedAPI.pageURL(source, after: token)
    let (data, response) = try await get(url)
    guard response.statusCode == 200 else {
      throw WatchFeedError.httpStatus(response.statusCode)
    }
    // The server names the profile it enforced. Without both headers the
    // page may be unfiltered, whatever was asked for.
    guard
      response.value(forHTTPHeaderField: "X-Divine-Moderation-Profile")
        == WatchFeedAPI.moderationProfile,
      response.value(forHTTPHeaderField: "X-Divine-TV-Policy") == WatchFeedAPI.enforcedPolicy
    else { throw WatchFeedError.moderationNotEnforced }
    return try WatchFeedAPI.decodePage(data, source: source, after: token, policy: policy)
  }

  /// `first[0], second[0], first[1], second[1], …`, then what is left of the
  /// longer list.
  static func interleave(_ first: [WatchVideo], _ second: [WatchVideo]) -> [WatchVideo] {
    var mixed: [WatchVideo] = []
    mixed.reserveCapacity(first.count + second.count)
    for index in 0..<max(first.count, second.count) {
      if index < first.count { mixed.append(first[index]) }
      if index < second.count { mixed.append(second[index]) }
    }
    return mixed
  }
}
