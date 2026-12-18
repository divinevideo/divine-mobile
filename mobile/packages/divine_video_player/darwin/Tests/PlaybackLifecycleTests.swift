import Foundation

@main
struct PlaybackLifecycleTests {
    static func main() {
        for macHosted in [true, false] {
            var lifecycle = PlaybackLifecycle(requiresExplicitPlayback: macHosted)
            precondition(lifecycle.permitsPlayback(applicationActive: true))
            let beforeSleep = lifecycle.generation
            lifecycle.background(wasPlaying: true)
            precondition(lifecycle.generation != beforeSleep,
                         "A pre-sleep async resume must be invalidated")
            lifecycle.background(wasPlaying: false)
            precondition(!lifecycle.permitsPlayback(applicationActive: true),
                         "A queued play must not escape the background gate")
            precondition(!lifecycle.permitsPlayback(applicationActive: false))
            let resumes = lifecycle.foreground(pendingSeek: false)
            precondition(resumes == !macHosted,
                         "Mac-hosted players must wait for Play after wake/refocus")
            precondition(lifecycle.permitsPlayback(applicationActive: true),
                         "Explicit Play must work again once foregrounded")
            precondition(!lifecycle.permitsPlayback(applicationActive: false),
                         "Foreground notifications must not authorize an inactive app")
            precondition(!lifecycle.foreground(pendingSeek: false),
                         "A duplicate foreground notification must not replay old intent")
            lifecycle.background(wasPlaying: false)
            precondition(lifecycle.foreground(pendingSeek: true) == !macHosted,
                         "A seek completing during sleep must not start a Mac player")
        }
        print("PlaybackLifecycleTests passed")
    }
}
