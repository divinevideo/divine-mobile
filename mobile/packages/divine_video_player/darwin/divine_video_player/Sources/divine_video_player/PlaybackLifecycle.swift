import Foundation

/// Native playback eligibility and the intent captured across inactivity.
struct PlaybackLifecycle {
    let requiresExplicitPlayback: Bool
    private(set) var isBackgrounded = false
    var wasPlayingBeforePause = false
    private(set) var generation = 0

    mutating func background(wasPlaying: Bool) {
        generation += 1
        if !isBackgrounded { wasPlayingBeforePause = wasPlaying }
        isBackgrounded = true
    }

    mutating func foreground(pendingSeek: Bool) -> Bool {
        isBackgrounded = false
        let resume = !requiresExplicitPlayback && (wasPlayingBeforePause || pendingSeek)
        wasPlayingBeforePause = false
        return resume
    }

    func permitsPlayback(applicationActive: Bool) -> Bool {
        !isBackgrounded && applicationActive
    }
}
