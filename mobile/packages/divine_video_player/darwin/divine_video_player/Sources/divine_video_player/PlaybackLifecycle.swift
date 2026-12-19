import Foundation

/// Native playback eligibility and the intent captured across inactivity.
struct PlaybackLifecycle {
    let requiresExplicitPlayback: Bool
    private(set) var isBackgrounded = false
    private var resumeOnForeground = false

    init(requiresExplicitPlayback: Bool) {
        self.requiresExplicitPlayback = requiresExplicitPlayback
    }

    /// A new player may finish loading after resign-active or even be
    /// created while inactive. Remember its first Play until the app returns.
    mutating func requestPlay(applicationActive: Bool, allowDeferredStart: Bool) -> Bool {
        if permitsPlayback(applicationActive: applicationActive) { return true }
        if allowDeferredStart && !requiresExplicitPlayback { resumeOnForeground = true }
        return false
    }

    mutating func cancelPendingPlay() {
        resumeOnForeground = false
    }

    mutating func background(wasPlaying: Bool) {
        if !isBackgrounded && wasPlaying { resumeOnForeground = true }
        isBackgrounded = true
    }

    mutating func foreground(pendingSeek: Bool) -> Bool {
        isBackgrounded = false
        let resume = !requiresExplicitPlayback && (resumeOnForeground || pendingSeek)
        resumeOnForeground = false
        return resume
    }

    func permitsPlayback(applicationActive: Bool) -> Bool {
        !isBackgrounded && applicationActive
    }
}
