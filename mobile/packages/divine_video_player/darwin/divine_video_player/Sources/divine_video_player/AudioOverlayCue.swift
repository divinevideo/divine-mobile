import Foundation

/// The video's clock at one moment, as the audio overlays follow it.
struct AudioOverlayClock {
    /// Where the video is, in seconds of its timeline.
    let videoSec: Double
    /// Whether the video is playing, or asked to.
    let isPlaying: Bool
    /// How fast the video plays.
    let speed: Double
    /// The stretch of the timeline that repeats, `nil` when it does not loop.
    /// A lap can start a few milliseconds in, past an empty edit.
    var lap: Range<Double>?
    /// The host time at which the video is at [videoSec], `nil` while its
    /// clock stands still.
    var hostSec: Double?

    /// When the video reaches [targetSec], in host time. A target past the
    /// lap's end counts on into the next lap.
    func hostSec(atVideoSec targetSec: Double) -> Double? {
        guard let hostSec, speed > 0 else { return nil }
        return hostSec + (targetSec - videoSec) / speed
    }
}

/// The next moment a sound has to start.
struct AudioOverlayCue: Equatable {
    /// When, in seconds of the video's timeline. A cue in the next lap counts
    /// on past the end of this one.
    let videoSec: Double
    /// Where in its file the sound starts then.
    let audioSec: Double
}

/// Where a sound sits on the video, and which part of its file it plays.
///
/// A sound is started from its cue, ahead of time, because everything later
/// loses its beginning: the position sync runs every 0.2 s, so a sound it
/// starts is up to that late, and the seek that puts it on the picture skips
/// what should have played meanwhile. A drum hit was gone altogether, and the
/// export, which cuts sounds in to the sample, sounded different.
struct AudioOverlayWindow {
    let videoStartSec: Double
    let videoEndSec: Double?
    let trackStartSec: Double
    let trackEndSec: Double?
    /// How many seconds of the file play per second of video.
    let speed: Double

    /// The position in the file that plays at [videoSec].
    func audioSec(atVideoSec videoSec: Double) -> Double {
        trackStartSec + (videoSec - videoStartSec) * speed
    }

    /// Whether the sound plays at [videoSec].
    func covers(_ videoSec: Double) -> Bool {
        guard videoSec >= videoStartSec else { return false }
        return endSec(lap: nil).map { videoSec < $0 } ?? true
    }

    /// Where on the video the sound stops: at its slot's end, its trim's end
    /// or where the video loops, whichever comes first.
    func endSec(lap: Range<Double>?) -> Double? {
        [
            videoEndSec,
            trackEndSec.map { videoStartSec + ($0 - trackStartSec) / speed },
            lap?.upperBound,
        ].compactMap { $0 }.min()
    }

    /// The next time the sound starts after [videoSec], in this lap or the
    /// next one, or `nil` when it does not start again.
    func nextCue(after videoSec: Double, lap: Range<Double>?) -> AudioOverlayCue? {
        if videoStartSec > videoSec, lap.map({ videoStartSec < $0.upperBound }) ?? true {
            return AudioOverlayCue(videoSec: videoStartSec, audioSec: trackStartSec)
        }
        guard let lap, !lap.isEmpty else { return nil }
        let startSec = max(videoStartSec, lap.lowerBound)
        guard covers(startSec), startSec < lap.upperBound else { return nil }
        return AudioOverlayCue(
            videoSec: lap.upperBound + startSec - lap.lowerBound,
            audioSec: audioSec(atVideoSec: startSec)
        )
    }

    /// Whether the sound still plays too shortly before [cue] for the player
    /// playing it to be made ready for that cue, as a song does that runs
    /// through the point where the video loops.
    func needsSecondPlayer(for cue: AudioOverlayCue, lap: Range<Double>?) -> Bool {
        guard let endSec = endSec(lap: lap) else { return false }
        return cue.videoSec - endSec < Self.readySec
    }

    /// How long before its cue a player has to be free, in seconds: time for
    /// the sync to notice, the seek, the preroll and the lookahead.
    static let readySec = 0.8
}
