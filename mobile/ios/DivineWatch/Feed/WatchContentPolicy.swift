// ABOUTME: Decides which feed videos the Watch may show at all.
// ABOUTME: Stricter than the iPhone: the Watch has no screen to reveal a warned video on.

import Foundation

/// What the Watch withholds, whatever the viewer's settings on the iPhone.
///
/// The iPhone blurs a video that carries a warning and lets the viewer reveal
/// it. The Watch has no such step, so a video with any moderation or warning
/// label is left out, including a label this version does not know.
struct WatchContentPolicy {
  /// Whether the Watch may load media from `url`: HTTPS on a Divine host,
  /// the same boundary as the iPhone's Divine-hosted-only default.
  static func allowsMediaURL(_ url: URL) -> Bool {
    guard url.scheme?.lowercased() == "https", url.user == nil, url.password == nil,
      url.port == nil || url.port == 443, let host = url.host?.lowercased()
    else { return false }
    return host == "divine.video" || host.hasSuffix(".divine.video")
  }

  func allows(moderationLabels: [String], warningLabels: [String]) -> Bool {
    (moderationLabels + warningLabels).allSatisfy {
      $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
  }
}
