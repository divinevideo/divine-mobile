import AVFoundation

enum PlayerBufferProfile {
    case feed
    case full

    init(wireValue: String?) {
        self = wireValue == "feed" ? .feed : .full
    }

    func configure(_ item: AVPlayerItem) {
        // Two seconds gets a neighbouring clip ready for a swipe. This is an
        // AVFoundation read-ahead preference, independent of the disk cache.
        if self == .feed { item.preferredForwardBufferDuration = 2 }
    }
}
