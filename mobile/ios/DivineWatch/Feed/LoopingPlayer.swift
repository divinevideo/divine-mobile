// ABOUTME: Plays one video on a loop on the Watch.
// ABOUTME: A single player for the app; reports a video none of whose renditions will play.

import AVFoundation
import Combine

/// The Watch's video player.
///
/// A video's renditions are tried in order, so a missing 480p rendition falls
/// back to the upload. Sound uses the ambient audio category: it follows the
/// Watch's Silent Mode and does not take over from audio already playing.
///
/// watchOS has no `AVPlayerLooper`, so the loop is a seek back to the start
/// each time the item ends.
@MainActor
final class LoopingPlayer: ObservableObject, WatchVideoPlaying {
  let player = AVPlayer()
  var onFailure: ((WatchVideo) -> Void)?

  @Published private(set) var isPaused = false

  /// Whether a video has been asked for and its first frame is not up yet.
  @Published private(set) var isLoading = false

  private var loadTask: Task<Void, Never>?
  private var itemObservation: NSKeyValueObservation?
  private var endObservation: AnyCancellable?
  private var failureObservation: AnyCancellable?

  /// Counts the videos and renditions asked for. A callback from an earlier
  /// one compares its number with this and does nothing when they differ.
  private var generation = 0

  init() {
    player.automaticallyWaitsToMinimizeStalling = true
    // The item stays in place at its end, ready to be played again.
    player.actionAtItemEnd = .none
    try? AVAudioSession.sharedInstance().setCategory(.ambient)
  }

  func play(_ video: WatchVideo) {
    clear()
    isPaused = false
    isLoading = true
    start(video, candidates: video.playbackCandidates)
  }

  func togglePause() {
    guard player.currentItem != nil || loadTask != nil else { return }
    isPaused.toggle()
    if isPaused { player.pause() } else { player.play() }
  }

  func stop() {
    clear()
    isPaused = false
    isLoading = false
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  private func start(_ video: WatchVideo, candidates: [URL]) {
    guard let url = candidates.first else {
      clear()
      isLoading = false
      onFailure?(video)
      return
    }
    generation += 1
    let expected = generation
    let remaining = Array(candidates.dropFirst())
    loadTask = Task { [weak self] in
      let asset = AVURLAsset(url: url)
      let loaded = try? await asset.load(.duration, .isPlayable)
      guard let self, !Task.isCancelled, self.generation == expected else { return }
      guard let (duration, isPlayable) = loaded, isPlayable, duration.seconds.isFinite,
        duration.seconds > 0
      else {
        self.start(video, candidates: remaining)
        return
      }
      self.loop(asset, video: video, remaining: remaining, expected: expected)
    }
  }

  private func loop(_ asset: AVURLAsset, video: WatchVideo, remaining: [URL], expected: Int) {
    let fallBack: () -> Void = { [weak self] in
      guard let self, self.generation == expected else { return }
      self.clearPlayback()
      self.start(video, candidates: remaining)
    }
    let item = AVPlayerItem(asset: asset)
    itemObservation = item.observe(\.status, options: [.initial, .new]) { [weak self] item, _ in
      let status = item.status
      Task { @MainActor in
        guard let self, self.generation == expected else { return }
        if status == .failed { fallBack() }
        if status == .readyToPlay { self.isLoading = false }
      }
    }
    endObservation = NotificationCenter.default
      .publisher(for: .AVPlayerItemDidPlayToEndTime, object: item)
      .sink { [weak self] _ in
        Task { @MainActor in
          guard let self, self.generation == expected else { return }
          self.player.seek(to: .zero)
          if !self.isPaused { self.player.play() }
        }
      }
    failureObservation = NotificationCenter.default
      .publisher(for: .AVPlayerItemFailedToPlayToEndTime, object: item)
      .sink { _ in
        Task { @MainActor in fallBack() }
      }
    player.replaceCurrentItem(with: item)
    if !isPaused { player.play() }
  }

  private func clearPlayback() {
    player.pause()
    itemObservation = nil
    endObservation = nil
    failureObservation = nil
    player.replaceCurrentItem(with: nil)
  }

  private func clear() {
    generation += 1
    loadTask?.cancel()
    loadTask = nil
    clearPlayback()
  }
}
