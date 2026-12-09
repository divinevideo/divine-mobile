// ABOUTME: Entry point of the Divine Apple Watch app.
// ABOUTME: Shows the remote shutter while the iPhone's camera is open, the video feed otherwise.

import SwiftUI
import WatchKit

@main
struct DivineWatchApp: App {
  @StateObject private var phone = PhoneRecorderLink()
  @StateObject private var feed = WatchFeedSession()
  @Environment(\.scenePhase) private var scenePhase

  /// Whether the iPhone has a recorder on screen. The iPhone says so itself,
  /// so being out of reach mid-take does not swap the shutter for a video.
  private var isCameraOpen: Bool { phone.recorder != nil }

  var body: some Scene {
    WindowGroup {
      Group {
        if !phone.hasActivated {
          // Not known yet whether the camera is open. Showing videos here
          // would flash them, and start loading, on the way to the shutter.
          Color.black.ignoresSafeArea()
        } else if isCameraOpen {
          RemoteShutterView(
            recorder: phone.recorder,
            isPhoneReachable: phone.isPhoneReachable && !phone.isShutterPending,
            onToggleRecording: { phone.toggleRecording() }
          )
        } else {
          WatchFeedView(model: feed.model, player: feed.player)
        }
      }
      .onReceive(phone.deliveryFailures) {
        WKInterfaceDevice.current().play(.failure)
      }
      .onAppear {
        phone.activate()
        updateFeed()
      }
      .onChange(of: isCameraOpen) { _ in updateFeed() }
      .onChange(of: phone.hasActivated) { _ in updateFeed() }
      .onChange(of: scenePhase) { _ in updateFeed() }
    }
  }

  /// Videos play only while their screen is the one showing. Opening the
  /// camera stops them, sound included, before the shutter appears.
  private func updateFeed() {
    feed.model.setActive(phone.hasActivated && !isCameraOpen && scenePhase == .active)
  }
}

/// The videos screen's model and its player, made together because
/// the model drives the player.
@MainActor
final class WatchFeedSession: ObservableObject {
  let player: LoopingPlayer
  let model: WatchFeedModel

  init() {
    let player = LoopingPlayer()
    self.player = player
    self.model = WatchFeedModel(feed: WatchFeed(), player: player)
  }
}
