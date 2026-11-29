import AVFoundation

@main
enum PlayerBufferProfileTests {
    static func main() {
        let item = AVPlayerItem(url: URL(fileURLWithPath: "/unused"))
        PlayerBufferProfile(wireValue: "feed").configure(item)
        precondition(item.preferredForwardBufferDuration == 2)
        for value in [nil, "full", "unknown"] as [String?] {
            let other = AVPlayerItem(url: URL(fileURLWithPath: "/unused"))
            PlayerBufferProfile(wireValue: value).configure(other)
            precondition(other.preferredForwardBufferDuration == 0)
        }
        let clock = ClipAudioSyncClock()
        for status in [AVPlayer.TimeControlStatus.paused, .waitingToPlayAtSpecifiedRate, .playing] {
            clock.update(status: status, hasLoop: true, backgrounded: false) {}
            precondition(clock.isRunning == (status == .playing))
        }
        clock.update(status: .waitingToPlayAtSpecifiedRate, hasLoop: true, backgrounded: false) {}
        precondition(!clock.isRunning)
        clock.update(status: .playing, hasLoop: false, backgrounded: false) {}
        precondition(!clock.isRunning)
        clock.update(status: .playing, hasLoop: true, backgrounded: true) {}
        precondition(!clock.isRunning)
        print("Player buffer profile and audio sync tests passed")
    }
}
