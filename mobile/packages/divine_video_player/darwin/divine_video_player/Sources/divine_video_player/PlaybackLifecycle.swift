import Foundation

/// Native playback eligibility and the intent captured across inactivity.
struct PlaybackLifecycle {
    let requiresExplicitPlayback: Bool
    private(set) var isBackgrounded = false
    /// Whether the player was playing when the app went inactive. A pause
    /// from the app keeps it, so the clip still resumes when the app returns
    /// (#9838); new media, a stop or disposal forget it.
    private var wasPlayingBeforePause = false
    /// A Play that arrived while the app was inactive, on a host that may
    /// start on its own. A pause cancels it.
    private var deferredStart = false

    init(requiresExplicitPlayback: Bool) {
        self.requiresExplicitPlayback = requiresExplicitPlayback
    }

    /// A new player may finish loading after resign-active or even be
    /// created while inactive. Remember its first Play until the app returns.
    mutating func requestPlay(applicationActive: Bool, allowDeferredStart: Bool) -> Bool {
        if permitsPlayback(applicationActive: applicationActive) { return true }
        if allowDeferredStart && !requiresExplicitPlayback { deferredStart = true }
        return false
    }

    /// Cancels a Play deferred while the app was inactive. The resume of a
    /// clip that was playing when the app went inactive stays.
    mutating func cancelPendingPlay() {
        deferredStart = false
    }

    /// Forgets every resume: the media changed, stopped or went away.
    mutating func forgetResume() {
        deferredStart = false
        wasPlayingBeforePause = false
    }

    mutating func background(wasPlaying: Bool) {
        if !isBackgrounded { wasPlayingBeforePause = wasPlaying }
        isBackgrounded = true
    }

    mutating func foreground(pendingSeek: Bool) -> Bool {
        isBackgrounded = false
        let resume = !requiresExplicitPlayback
            && (wasPlayingBeforePause || deferredStart || pendingSeek)
        wasPlayingBeforePause = false
        deferredStart = false
        return resume
    }

    func permitsPlayback(applicationActive: Bool) -> Bool {
        !isBackgrounded && applicationActive
    }
}

#if os(macOS)
import AppKit

/// AppKit reports visibility independently of activation. Observe the same
/// application-wide boundary as Flutter's macOS hidden lifecycle state.
final class MacPlaybackVisibility: NSObject {
    static var applicationIsVisible: Bool {
        NSApplication.shared.occlusionState.contains(.visible)
    }

    private let isVisible: () -> Bool
    private let onChange: (Bool) -> Void

    init(center: NotificationCenter = .default,
         isVisible: @escaping () -> Bool = { MacPlaybackVisibility.applicationIsVisible },
         onChange: @escaping (Bool) -> Void) {
        self.isVisible = isVisible
        self.onChange = onChange
        super.init()
        center.addObserver(self, selector: #selector(visibilityChanged),
                           name: NSApplication.didChangeOcclusionStateNotification, object: nil)
    }

    @objc private func visibilityChanged() {
        onChange(isVisible())
    }
}
#endif
