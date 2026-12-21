import Foundation
#if os(macOS)
import AppKit
#endif

@main
struct PlaybackLifecycleTests {
    static func main() {
        #if os(macOS)
        // Minimizing the last window need not send willResignActive.
        let center = NotificationCenter()
        var visible = true
        var watching = PlaybackLifecycle(requiresExplicitPlayback: true)
        var transitions = [Bool]()
        var windowVisible = false
        var exposed = false
        let registrationCenter = NotificationCenter()
        var initialWindowExposed = false
        var registered = PlaybackLifecycle(requiresExplicitPlayback: true)
        let covered = MacPlaybackVisibility(
            center: registrationCenter,
            readOcclusion: { false },
            windows: { [(true, false, initialWindowExposed ? [.visible] : [])] }
        ) { shown in
            if shown {
                precondition(!registered.foreground(pendingSeek: true),
                             "Uncovering a registered window must not start playback")
            } else {
                registered.background(wasPlaying: true)
            }
        }
        precondition(!covered.isVisible, "A fully covered window cannot authorize Play at registration")
        initialWindowExposed = true
        registrationCenter.post(name: NSWindow.didChangeOcclusionStateNotification, object: nil)
        precondition(registered.requestPlay(applicationActive: covered.isVisible, allowDeferredStart: false),
                     "An uncovered window must allow fresh Play even before an app notification")
        initialWindowExposed = false
        registrationCenter.post(name: NSWindow.didChangeOcclusionStateNotification, object: nil)
        precondition(!covered.isVisible && registered.isBackgrounded,
                     "Covering the last exposed window must pause playback again")
        let observer = MacPlaybackVisibility(
            center: center,
            readOcclusion: { visible },
            windows: { [(true, !windowVisible, exposed ? [.visible] : [])] }
        ) { shown in
            transitions.append(shown)
            if shown {
                precondition(!watching.foreground(pendingSeek: true),
                             "Restoring the window must not resume a pending seek")
            } else {
                watching.background(wasPlaying: true)
            }
        }
        withExtendedLifetime(observer) {
            visible = false
            center.post(name: NSApplication.didChangeOcclusionStateNotification, object: nil)
            precondition(!watching.requestPlay(applicationActive: true, allowDeferredStart: false),
                         "A queued Play cannot start audio while minimized")
            visible = true
            center.post(name: NSApplication.didChangeOcclusionStateNotification, object: nil)
            precondition(transitions == [false, true])
            precondition(watching.requestPlay(applicationActive: true, allowDeferredStart: false),
                         "A fresh Play works after restore")

            visible = false
            center.post(name: NSApplication.didChangeOcclusionStateNotification, object: nil)
            center.post(name: NSApplication.willBecomeActiveNotification, object: nil)
            precondition(!observer.isVisible, "Activation cannot restore a minimized window")
            windowVisible = true
            center.post(name: NSApplication.willBecomeActiveNotification, object: nil)
            precondition(!observer.isVisible, "An ordered but covered window cannot authorize Play")
            exposed = true
            center.post(name: NSApplication.willBecomeActiveNotification, object: nil)
            precondition(observer.isVisible, "Cmd-Tab can leave the occlusion flag stale")
            precondition(!watching.foreground(pendingSeek: false))
            precondition(watching.requestPlay(applicationActive: observer.isVisible,
                                             allowDeferredStart: false))
            exposed = false
            center.post(name: NSWindow.didChangeOcclusionStateNotification, object: nil)
            precondition(!observer.isVisible && watching.isBackgrounded)
            exposed = true
            center.post(name: NSWindow.didChangeOcclusionStateNotification, object: nil)
            precondition(observer.isVisible && !watching.isBackgrounded)
            center.post(name: NSApplication.didChangeOcclusionStateNotification, object: nil)
            center.post(name: NSWindow.didChangeOcclusionStateNotification, object: nil)
            precondition(!observer.isVisible && watching.isBackgrounded,
                         "The next occlusion must still pause playback")
        }
        #endif
        for macHosted in [true, false] {
            var lifecycle = PlaybackLifecycle(requiresExplicitPlayback: macHosted)
            precondition(lifecycle.permitsPlayback(applicationActive: true))
            lifecycle.background(wasPlaying: true)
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
        // A clip can finish loading after resign-active, or the player can
        // be created while Control Center is already covering the app.
        for alreadyBackgrounded in [true, false] {
            var phone = PlaybackLifecycle(requiresExplicitPlayback: false)
            if alreadyBackgrounded { phone.background(wasPlaying: false) }
            precondition(!phone.requestPlay(applicationActive: false, allowDeferredStart: true))
            phone.background(wasPlaying: false)
            precondition(phone.foreground(pendingSeek: false),
                         "An interrupted iPhone start must play on return")
            precondition(!phone.foreground(pendingSeek: false),
                         "The interrupted start may only be consumed once")
        }

        var phone = PlaybackLifecycle(requiresExplicitPlayback: false)
        phone.background(wasPlaying: false)
        precondition(!phone.requestPlay(applicationActive: false, allowDeferredStart: true))
        phone.cancelPendingPlay()
        precondition(!phone.foreground(pendingSeek: false),
                     "Cancelling an interrupted start must keep it paused")
        precondition(phone.requestPlay(applicationActive: true, allowDeferredStart: true))
        phone.background(wasPlaying: true)
        phone.cancelPendingPlay()
        precondition(phone.foreground(pendingSeek: false),
                     "A pause while inactive keeps the resume of a clip that was playing (#9838)")

        var replaced = PlaybackLifecycle(requiresExplicitPlayback: false)
        replaced.background(wasPlaying: true)
        _ = replaced.requestPlay(applicationActive: false, allowDeferredStart: true)
        replaced.forgetResume()
        precondition(!replaced.foreground(pendingSeek: false),
                     "New media, a stop or disposal must forget every resume")

        for explicit in [true, false] {
            var mac = PlaybackLifecycle(requiresExplicitPlayback: explicit)
            mac.background(wasPlaying: false)
            precondition(!mac.requestPlay(applicationActive: false, allowDeferredStart: false))
            precondition(!mac.foreground(pendingSeek: false),
                         "A Mac must not queue a new start while inactive")
            precondition(mac.requestPlay(applicationActive: true, allowDeferredStart: false))
        }
        print("PlaybackLifecycleTests passed")
    }
}
