import AVFoundation

/// Checks the private audio loop for drift only while its picture is moving.
/// Called on the main thread, which also drives the timer.
final class ClipAudioSyncClock {
    private var timer: Timer?
    var isRunning: Bool { timer != nil }

    func update(
        status: AVPlayer.TimeControlStatus?, hasLoop: Bool, backgrounded: Bool,
        tick: @escaping () -> Void
    ) {
        guard status == .playing, hasLoop, !backgrounded else {
            stop()
            return
        }
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in tick() }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    deinit { stop() }
}
