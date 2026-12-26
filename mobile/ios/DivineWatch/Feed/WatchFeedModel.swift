// ABOUTME: Which video the Watch is on, and what it knows about loading more.
// ABOUTME: Loads pages ahead of the viewer and drops a video that will not play.

import Combine
import Foundation

/// What plays a video for `WatchFeedModel`.
@MainActor
protocol WatchVideoPlaying: AnyObject {
  /// Called when no rendition of a video could be played.
  var onFailure: ((WatchVideo) -> Void)? { get set }

  /// Plays `video` on a loop, replacing whatever was playing.
  func play(_ video: WatchVideo)
  func togglePause()

  /// Stops playing and lets go of the audio.
  func stop()
}

/// The videos screen's state.
///
/// Videos play only while the screen is active (`setActive`). A page that
/// fails to load after the first leaves the videos already loaded in place.
@MainActor
final class WatchFeedModel: ObservableObject {
  enum Phase: Equatable {
    /// Nothing to show yet.
    case loading
    case playing
    /// Nothing could be loaded, nothing passed the checks, or video after
    /// Video would not play.
    case failed
  }

  @Published private(set) var phase = Phase.loading
  @Published private(set) var videos: [WatchVideo] = []
  @Published private(set) var index = 0

  /// The video on screen, or `nil` outside `Phase.playing`.
  var current: WatchVideo? {
    phase == .playing && videos.indices.contains(index) ? videos[index] : nil
  }

  /// The next page is requested once this few videos are left ahead.
  private static let prefetchDistance = 3

  /// Pages to read in a row when every video on them was withheld, before
  /// giving up. Without a cap, a run of withheld pages would be read to the
  /// end of the archive.
  private static let maximumPagesPerLoad = 5

  /// Videos that may fail to play one after another before the screen stops
  /// and offers a retry. A Watch that can play nothing would otherwise drop
  /// its way through the archive, a page of requests at a time.
  private static let maximumFailuresInARow = 3

  private let feed: WatchFeedLoading
  private let player: WatchVideoPlaying
  private var nextCursor: WatchFeedCursor? = .start
  private var seen = Set<String>()
  private var loadTask: Task<Void, Never>?
  private var isActive = false

  /// Playback failures since the viewer last chose a video themselves.
  private var failuresInARow = 0

  init(feed: WatchFeedLoading, player: WatchVideoPlaying) {
    self.feed = feed
    self.player = player
    player.onFailure = { [weak self] video in self?.remove(video) }
  }

  /// Tells the model whether its screen is on display. Playing starts and
  /// stops with it.
  func setActive(_ active: Bool) {
    guard active != isActive else { return }
    isActive = active
    if active {
      if videos.isEmpty { loadMore() } else { playCurrent() }
    } else {
      player.stop()
    }
  }

  func next() {
    guard phase == .playing else { return }
    failuresInARow = 0
    if index + 1 < videos.count {
      index += 1
      playCurrent()
    } else if nextCursor == nil, videos.count > 1 {
      // Nothing more to load: start over.
      index = 0
      playCurrent()
    }
    if videos.count - index <= Self.prefetchDistance { loadMore() }
  }

  func previous() {
    guard phase == .playing, index > 0 else { return }
    failuresInARow = 0
    index -= 1
    playCurrent()
  }

  func togglePause() {
    guard phase == .playing else { return }
    player.togglePause()
  }

  /// Tries again after `Phase.failed`: plays the videos already loaded, or
  /// loads when there are none.
  func retry() {
    guard phase == .failed else { return }
    failuresInARow = 0
    if videos.isEmpty {
      phase = .loading
      if nextCursor == nil {
        // Starting over: a video dropped on the way to the end may play now.
        nextCursor = .start
        seen.removeAll()
      }
      loadMore()
    } else {
      phase = .playing
      playCurrent()
    }
  }

  private func playCurrent() {
    guard isActive, let current else { return }
    player.play(current)
  }

  private func remove(_ video: WatchVideo) {
    guard let position = videos.firstIndex(of: video) else { return }
    videos.remove(at: position)
    if position < index { index -= 1 }
    failuresInARow += 1
    if failuresInARow >= Self.maximumFailuresInARow {
      index = min(index, max(videos.count - 1, 0))
      player.stop()
      phase = .failed
      return
    }
    if videos.isEmpty {
      index = 0
      phase = .loading
      loadMore()
      return
    }
    if index >= videos.count { index = videos.count - 1 }
    playCurrent()
    if videos.count - index <= Self.prefetchDistance { loadMore() }
  }

  private func loadMore() {
    guard loadTask == nil, nextCursor != nil else {
      if loadTask == nil, videos.isEmpty { phase = .failed }
      return
    }
    loadTask = Task { [weak self] in
      await self?.loadPages()
      self?.loadTask = nil
    }
  }

  private func loadPages() async {
    do {
      for _ in 0..<Self.maximumPagesPerLoad {
        guard let cursor = nextCursor else { break }
        let page = try await feed.page(after: cursor)
        nextCursor = page.next
        let fresh = page.videos.filter { seen.insert($0.deduplicationKey).inserted }
        videos.append(contentsOf: fresh)
        if !fresh.isEmpty { break }
      }
    } catch {
      // With videos already loaded the viewer keeps watching them, and the
      // page is asked for again the next time they near the end.
    }
    // Decided on the phase as it is now: the videos on screen when this load
    // began may all have been dropped while it ran.
    guard phase == .loading else { return }
    if videos.isEmpty {
      phase = .failed
    } else {
      index = min(index, videos.count - 1)
      phase = .playing
      playCurrent()
    }
  }
}
