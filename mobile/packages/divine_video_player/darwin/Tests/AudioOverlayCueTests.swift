import Foundation

/// A sound is started from its cue, ahead of time: started late, its beginning
/// was missing from the preview while the export played it.
@main
enum AudioOverlayCueTests {
    static func main() {
        cuesASoundAheadOfThePlayhead()
        cuesASoundThatAlreadyPlayedInTheNextLap()
        cuesASoundPlayingFromTheStartWhereTheVideoLoops()
        cuesFromInsideTheFileWhenTheLapStartsAfterTheSound()
        cuesNothingThatDoesNotPlayAgain()
        needsASecondPlayerOnlyForASoundThatPlaysUpToItsNextStart()
        endsWhereItsSlotItsTrimOrTheLapEnds()
        tellsWhenTheVideoReachesACue()
        print("Audio overlay cue tests passed")
    }

    static let lap = 0.0..<4.0

    static func cuesASoundAheadOfThePlayhead() {
        let cue = window(start: 1.13, end: 3).nextCue(after: 0.8, lap: lap)
        precondition(cue == AudioOverlayCue(videoSec: 1.13, audioSec: 5), "\(String(describing: cue))")
        precondition(window(start: 1.13, end: 3).nextCue(after: 0.8, lap: nil) == cue)
    }

    /// Counted on past the end of the lap, so its host time is right.
    static func cuesASoundThatAlreadyPlayedInTheNextLap() {
        let cue = window(start: 1, end: 2).nextCue(after: 2.5, lap: lap)
        precondition(cue == AudioOverlayCue(videoSec: 5, audioSec: 5), "\(String(describing: cue))")
    }

    static func cuesASoundPlayingFromTheStartWhereTheVideoLoops() {
        let cue = window(start: 0, end: 10).nextCue(after: 1, lap: lap)
        precondition(cue == AudioOverlayCue(videoSec: 4, audioSec: 5), "\(String(describing: cue))")
    }

    /// A lap that starts past an empty edit begins inside a sound placed at
    /// zero, which has to join it there. At 2x it is twice as far in.
    static func cuesFromInsideTheFileWhenTheLapStartsAfterTheSound() {
        let cue = window(start: 0, end: 10, speed: 2).nextCue(after: 1, lap: 0.25..<4)
        precondition(cue == AudioOverlayCue(videoSec: 4, audioSec: 5.5), "\(String(describing: cue))")
    }

    static func cuesNothingThatDoesNotPlayAgain() {
        precondition(window(start: 1, end: 2).nextCue(after: 1.5, lap: nil) == nil)
        // Placed past the end of the video.
        precondition(window(start: 6, end: 8).nextCue(after: 1, lap: lap) == nil)
        // Over before the lap starts.
        precondition(window(start: 0, end: 0.1).nextCue(after: 1, lap: 0.25..<4) == nil)
    }

    static func needsASecondPlayerOnlyForASoundThatPlaysUpToItsNextStart() {
        func needsSecond(_ window: AudioOverlayWindow) -> Bool {
            window.needsSecondPlayer(for: window.nextCue(after: 1.5, lap: lap)!, lap: lap)
        }
        precondition(needsSecond(window(start: 0, end: 4)))
        precondition(needsSecond(window(start: 0, end: 10)))
        precondition(needsSecond(window(start: 0.2, end: 3.9)))
        precondition(!needsSecond(window(start: 1, end: 4)))
        precondition(!needsSecond(window(start: 0, end: 2)))
    }

    static func endsWhereItsSlotItsTrimOrTheLapEnds() {
        precondition(window(start: 1, end: 3).endSec(lap: lap) == 3)
        precondition(window(start: 1, end: 9).endSec(lap: lap) == 4)
        precondition(window(start: 1, end: nil).endSec(lap: nil) == nil)
        // Two seconds of the file at 2x last one.
        let trimmed = AudioOverlayWindow(
            videoStartSec: 1, videoEndSec: 9, trackStartSec: 5, trackEndSec: 7, speed: 2)
        precondition(trimmed.endSec(lap: lap) == 2)
        precondition(trimmed.covers(1) && trimmed.covers(1.9) && !trimmed.covers(2))
        precondition(!trimmed.covers(0.9))
    }

    static func tellsWhenTheVideoReachesACue() {
        var clock = AudioOverlayClock(videoSec: 3, isPlaying: true, speed: 2)
        precondition(clock.hostSec(atVideoSec: 5) == nil)
        clock.hostSec = 100
        precondition(clock.hostSec(atVideoSec: 5) == 101)
    }

    /// A sound whose trim starts at second 5 of its file.
    static func window(start: Double, end: Double?, speed: Double = 1) -> AudioOverlayWindow {
        AudioOverlayWindow(
            videoStartSec: start, videoEndSec: end, trackStartSec: 5, trackEndSec: nil,
            speed: speed)
    }
}
