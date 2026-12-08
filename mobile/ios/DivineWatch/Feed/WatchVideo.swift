// ABOUTME: A video the Watch can play, and one page of them.
// ABOUTME: Carries what the Watch shows and what its safety checks look up.

import Foundation

/// A square video that passed the feed's own filtering: a classic Vine or a
/// video made on Divine.
struct WatchVideo: Identifiable, Equatable {
  /// The Nostr event id, 64 lowercase hex characters.
  let id: String

  /// The author's public key, 64 lowercase hex characters.
  let authorID: String

  /// The author's display name, or `nil` when the feed has none.
  let authorName: String?

  let title: String

  /// The upload on Divine's media host.
  let mediaURL: URL

  /// The SHA-256 the media host stores the upload under, read from
  /// `mediaURL`. `nil` when the URL is not in that form.
  let contentHash: String?

  /// `kind:pubkey:d-tag` for an addressable event, otherwise the event id.
  /// A re-published video keeps its key, so a feed shows it once.
  let deduplicationKey: String

  /// Loops on Vine plus views on Divine, or `nil` when the feed reports
  /// neither.
  let loopCount: Int?

  /// URLs to try in order. The 480p rendition comes first: it is a fraction
  /// of the upload's size, and the Watch screen cannot show more. The player
  /// checks each candidate's decoded shape before displaying it.
  ///
  /// A rendition is only built for the content-addressed upload the safety
  /// checks looked up, never for another host or path.
  var playbackCandidates: [URL] {
    guard let contentHash,
      mediaURL.absoluteString == "https://media.divine.video/\(contentHash)",
      let rendition = URL(string: "https://media.divine.video/\(contentHash)/480p.mp4")
    else { return [mediaURL] }
    return [rendition, mediaURL]
  }
}

/// Where the feed's two sources resume.
struct WatchFeedCursor: Hashable {
  /// The popular feed's own cursor, or `nil` before its first page.
  var popular: String?

  /// Whether the popular feed has another page.
  var popularHasMore = true

  /// Where the next page of classic Vines starts, or `nil` at their end.
  var classicsOffset: Int? = 0

  /// Before anything has been loaded.
  static let start = WatchFeedCursor()

  var hasMore: Bool { popularHasMore || classicsOffset != nil }
}

/// One page of the Watch's feed, after every check.
struct WatchVideoPage: Equatable {
  let videos: [WatchVideo]

  /// Where the next page starts, or `nil` when neither source has more.
  let next: WatchFeedCursor?
}

enum WatchFeedError: Error, Equatable {
  /// The server answered with something this version cannot read.
  case invalidResponse
  case httpStatus(Int)
  case invalidCursor
  /// The server did not confirm it applied the strict moderation profile.
  case moderationNotEnforced
}
