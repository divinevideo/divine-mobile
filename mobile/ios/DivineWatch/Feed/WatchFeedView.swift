// ABOUTME: The video feed screen of the Watch app.
// ABOUTME: One square video loops; the Digital Crown or a swipe moves to the next.

import AVKit
import SwiftUI

/// Square videos, one at a time.
///
/// A tap pauses and resumes. The Digital Crown, or a swipe up or down, moves
/// to the next or the previous video.
struct WatchFeedView: View {
  @ObservedObject var model: WatchFeedModel
  @ObservedObject var player: LoopingPlayer

  @State private var crown = 0.0
  @State private var crownStep = 0
  @FocusState private var hasCrownFocus: Bool

  var body: some View {
    ZStack {
      Color.black.ignoresSafeArea()
      switch model.phase {
      case .loading:
        ProgressView()
      case .failed:
        retry
      case .playing:
        if let video = model.current { playing(video) }
      }
    }
    .focusable()
    .focused($hasCrownFocus)
    .digitalCrownRotation(
      $crown, from: -1_000_000, through: 1_000_000, by: 1, sensitivity: .low,
      isContinuous: false, isHapticFeedbackEnabled: true
    )
    .onChange(of: crown) { value in
      let step = Int(value.rounded())
      guard step != crownStep else { return }
      if step > crownStep { model.next() } else { model.previous() }
      crownStep = step
    }
    .gesture(
      DragGesture(minimumDistance: 16).onEnded { drag in
        let vertical = drag.translation.height
        guard abs(vertical) > abs(drag.translation.width) else { return }
        if vertical < 0 { model.next() } else { model.previous() }
      }
    )
    .onAppear { hasCrownFocus = true }
  }

  private func playing(_ video: WatchVideo) -> some View {
    VStack(spacing: 4) {
      ZStack {
        // The system player's own controls would take the tap.
        VideoPlayer(player: player.player)
          .allowsHitTesting(false)
        if player.isLoading {
          ProgressView()
        } else if player.isPaused {
          Image(systemName: "play.fill")
            .font(.title2)
            .foregroundColor(.white)
            .shadow(radius: 4)
        }
      }
      // The feed holds square videos only.
      .aspectRatio(1, contentMode: .fit)
      .clipShape(RoundedRectangle(cornerRadius: 8))
      .contentShape(Rectangle())
      .onTapGesture { model.togglePause() }
      .accessibilityElement(children: .ignore)
      .accessibilityAddTraits(.isButton)
      .accessibilityLabel(
        Text(player.isPaused ? "divine_watch_play_video" : "divine_watch_pause_video")
      )
      .accessibilityValue(Text(verbatim: Self.spokenDescription(of: video)))
      .accessibilityAdjustableAction { direction in
        switch direction {
        case .increment: model.next()
        case .decrement: model.previous()
        @unknown default: break
        }
      }
      caption(for: video)
    }
    .padding(.horizontal, 4)
  }

  /// The author, and how often the video has looped. Either is left out when
  /// the feed does not have it.
  private func caption(for video: WatchVideo) -> some View {
    HStack(spacing: 4) {
      if let authorName = video.authorName {
        Text(verbatim: authorName)
          .lineLimit(1)
          .foregroundColor(.white)
      }
      Spacer(minLength: 0)
      if let loopCount = video.loopCount {
        Label {
          Text(verbatim: loopCount.formatted(.number.notation(.compactName)))
        } icon: {
          Image(systemName: "repeat")
        }
        .labelStyle(.titleAndIcon)
        .foregroundColor(.gray)
      }
    }
    .font(.system(.footnote, design: .rounded).weight(.medium))
    .accessibilityHidden(true)
  }

  private var retry: some View {
    VStack(spacing: 8) {
      Image(systemName: "wifi.exclamationmark")
        .font(.title3)
        .foregroundColor(.gray)
        .accessibilityHidden(true)
      Button("divine_watch_try_again") { model.retry() }
        .tint(DivinePalette.primary)
    }
    .padding(.horizontal, 8)
  }

  private static func spokenDescription(of video: WatchVideo) -> String {
    [video.title, video.authorName ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
  }
}
