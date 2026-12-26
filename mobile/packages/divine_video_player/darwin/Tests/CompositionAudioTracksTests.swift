import AVFoundation

/// A series of mono and then stereo episodes, played as one looping video on
/// an iPhone, went silent from its second lap on: its one audio track changed
/// format at the loop join. Each format now gets a track of its own.
@main
enum CompositionAudioTracksTests {
    static let mono = AudioFormat(formatID: kAudioFormatMPEG4AAC, sampleRate: 44_100, channels: 1)
    static let stereo = AudioFormat(formatID: kAudioFormatMPEG4AAC, sampleRate: 44_100, channels: 2)

    static func main() {
        startsWithOneAudioTrackBeforeAnyClip()
        keepsClipsOfOneFormatOnOneTrack()
        givesEachFormatATrackOfItsOwn()
        givesAnUnreadableFormatATrackOfItsOwn()
        readsTheChannelsFromAFormatDescription()
        print("Composition audio track tests passed")
    }

    /// A composition keeps its audio track when no clip has audio.
    static func startsWithOneAudioTrackBeforeAnyClip() {
        let composition = AVMutableComposition()
        let audio = CompositionAudioTracks(composition: composition)
        check(audio.tracks.count == 1, "one track before any clip")
        check(composition.tracks(withMediaType: .audio).count == 1, "one track in the composition")
    }

    static func keepsClipsOfOneFormatOnOneTrack() {
        let audio = CompositionAudioTracks(composition: AVMutableComposition())
        let first = audio.track(for: mono)
        check(first != nil, "a track for mono")
        check(audio.track(for: mono) === first, "mono again on the same track")
        check(audio.track(for: mono) === audio.tracks[0], "the track made with the composition")
        check(audio.tracks.count == 1, "one track for one format")
    }

    /// Mono, stereo, mono: the third clip goes back to the first track.
    static func givesEachFormatATrackOfItsOwn() {
        let composition = AVMutableComposition()
        let audio = CompositionAudioTracks(composition: composition)
        let monoTrack = audio.track(for: mono)
        let stereoTrack = audio.track(for: stereo)
        check(stereoTrack != nil && stereoTrack !== monoTrack, "stereo on a track of its own")
        check(audio.track(for: mono) === monoTrack, "mono back on the mono track")
        check(audio.track(for: stereo) === stereoTrack, "stereo back on the stereo track")
        check(audio.tracks.count == 2, "two tracks for two formats")
        check(composition.tracks(withMediaType: .audio).count == 2, "both in the composition")
    }

    static func givesAnUnreadableFormatATrackOfItsOwn() {
        let audio = CompositionAudioTracks(composition: AVMutableComposition())
        let monoTrack = audio.track(for: mono)
        let unknown = audio.track(for: nil)
        check(unknown != nil && unknown !== monoTrack, "unreadable format on a track of its own")
        check(audio.track(for: nil) === unknown, "unreadable again on the same track")
    }

    static func readsTheChannelsFromAFormatDescription() {
        check(AudioFormat(description: description(channels: 1)) == mono, "mono description")
        check(AudioFormat(description: description(channels: 2)) == stereo, "stereo description")
    }

    static func description(channels: UInt32) -> CMFormatDescription {
        var basic = AudioStreamBasicDescription(
            mSampleRate: 44_100,
            mFormatID: kAudioFormatMPEG4AAC,
            mFormatFlags: 0,
            mBytesPerPacket: 0,
            mFramesPerPacket: 1024,
            mBytesPerFrame: 0,
            mChannelsPerFrame: channels,
            mBitsPerChannel: 0,
            mReserved: 0
        )
        var description: CMFormatDescription?
        let status = CMAudioFormatDescriptionCreate(
            allocator: kCFAllocatorDefault,
            asbd: &basic,
            layoutSize: 0,
            layout: nil,
            magicCookieSize: 0,
            magicCookie: nil,
            extensions: nil,
            formatDescriptionOut: &description
        )
        check(status == noErr && description != nil, "format description")
        return description!
    }

    static func check(_ condition: Bool, _ label: String) {
        if !condition {
            print("FAILED: \(label)")
            exit(1)
        }
    }
}
