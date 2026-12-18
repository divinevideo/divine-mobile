import AVFoundation

/// The format of a clip's audio, as far as a composition track has to keep it
/// the same.
struct AudioFormat: Hashable {
    let formatID: AudioFormatID
    let sampleRate: Double
    let channels: UInt32

    init(formatID: AudioFormatID, sampleRate: Double, channels: UInt32) {
        self.formatID = formatID
        self.sampleRate = sampleRate
        self.channels = channels
    }

    /// The format [description] describes, or nil when it is not audio.
    init?(description: CMFormatDescription) {
        guard let basic = CMAudioFormatDescriptionGetStreamBasicDescription(description)
        else { return nil }
        self.init(
            formatID: basic.pointee.mFormatID,
            sampleRate: basic.pointee.mSampleRate,
            channels: basic.pointee.mChannelsPerFrame
        )
    }

    /// The format [track] starts in, or nil when it cannot be read.
    static func of(_ track: AVAssetTrack) async -> AudioFormat? {
        guard let description = try? await track.load(.formatDescriptions).first
        else { return nil }
        return AudioFormat(description: description)
    }
}

/// The audio tracks of a composition, one per format of its clips' audio.
///
/// A single track holding mono clips and stereo clips plays through once, but
/// on an iPhone a looper lap that starts in another format than the one
/// before it ended in plays silent, and so does every lap after it: a series
/// of mono and then stereo episodes lost its sound from the second lap on.
/// With a track per format, no track changes its format, at the join or
/// anywhere else.
final class CompositionAudioTracks {
    private let composition: AVMutableComposition
    /// Every track, the first one added with the composition even when no
    /// clip turns out to have audio.
    private(set) var tracks: [AVMutableCompositionTrack]
    /// The format each of [tracks] holds; shorter while the first track has
    /// none yet.
    private var formats: [AudioFormat?] = []

    init(composition: AVMutableComposition) {
        self.composition = composition
        tracks = composition.addMutableTrack(
            withMediaType: .audio,
            preferredTrackID: kCMPersistentTrackID_Invalid
        ).map { [$0] } ?? []
    }

    /// The track for audio in [format]: the one holding that format, or a new
    /// one when none does. An unreadable format is a format of its own.
    func track(for format: AudioFormat?) -> AVMutableCompositionTrack? {
        if let index = formats.firstIndex(of: format) { return tracks[index] }
        if formats.count < tracks.count {
            formats.append(format)
            return tracks[formats.count - 1]
        }
        guard
            let added = composition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )
        else { return nil }
        tracks.append(added)
        formats.append(format)
        return added
    }
}
