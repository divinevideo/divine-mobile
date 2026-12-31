import AVFoundation

/// Manages audio overlay tracks that play alongside the main video.
///
/// Each overlay is an independent `AVPlayer` instance positioned and
/// synced to the main video timeline.
///
/// A track is started from its ``AudioOverlayCue``: its player is seeked to
/// where the sound starts and prerolled ahead of time, and told to start at
/// the host time the video gets there, so the beginning plays in full and on
/// time. A track that sounds up to where the video loops has a second player
/// ready for the next lap.
///
/// Drift correction keeps audio aligned within
/// ``AudioOverlaySeekLead/driftThresholdSec``, its seeks aimed ahead by the
/// time a seek stands still; see ``AudioOverlaySeekLead``. A track that
/// becomes audible without having been made ready, as one added while the
/// video plays, is started by such a seek too.
///
/// A track's ``AudioOverlayFade`` and ``AudioOverlayVolumeCurve`` are played
/// by an `AVAudioMix` on its player item, whose volume ramps run in the
/// item's own time: sample-exact, and
/// untouched by seeks, rate changes and the 0.2 s position sync. Its
/// ``AudioEqualizer`` is rendered into a copy of its sound that the player
/// plays instead; see ``EqualizedAudioFile``.
///
/// A track's own speed multiplies the player's rate: its file advances that
/// much faster than the video at unchanged pitch, while its slot on the video
/// and its fades stay video time, as the export plays them.
final class AudioOverlayManager {

    private let log = DivineVideoPlayerLog.shared
    private var tracks: [AudioOverlayTrack] = []

    /// Every player of every track.
    private var overlays: [AudioOverlayEntry] { tracks.flatMap(\.entries) }

    private let logName = "AudioOverlayManager"

    /// How long seeks stand still, learned across tracks set again: the
    /// editor sets them anew on every confirmed change.
    private var seekLead = AudioOverlaySeekLead()
    private var seekCount = 0

    /// How far ahead of its cue a track is told to start, in seconds: two
    /// position syncs and a little more, so one late sync cannot miss it.
    private let cueLookaheadSec = 0.45

    /// How far a cue may move, in seconds of host time, before a track told
    /// to start at it is told again: the video stalled or was seeked.
    private let cueToleranceSec = 0.01

    /// How far from where it was made ready a track may still start without
    /// a seek, in seconds of video.
    private let readyToleranceSec = 0.03

    /// How close to its end, in seconds of the file, a stopped player stands to
    /// have played to it.
    private let endToleranceSec = 0.05

    /// How long after its cue a track is left alone, in seconds.
    private let steadyAfterSec = 0.3

    /// How long the paused video has to rest before the tracks are made ready
    /// to play on from there, so scrubbing does not seek them at every step.
    private let restSettleSeconds = 0.1
    private var restWork: DispatchWorkItem?

    /// Equalized copies of the stretches the tracks play, by source,
    /// stretch and equalizer. Kept while a track plays one, so tracks set
    /// again — the editor sets them anew on every confirmed change — play
    /// theirs at once.
    private var equalizedFiles: [EqualizedFileKey: EqualizedCopy] = [:]

    /// Local copies of remote sources, for equalizing them again.
    private var downloads: [URL: URL] = [:]

    /// Renders still running, by the copy they make. A track set again while
    /// its copy renders — the editor sets every track anew once an equalizer
    /// is confirmed, often within a second of the last change — waits for
    /// that render instead of starting its own.
    /// A render no track waits for any more is cancelled.
    private var renders: [EqualizedFileKey: (id: UUID, task: Task<EqualizedCopy?, Never>)] = [:]

    /// How long a changed equalizer has to stay put before it is rendered. A
    /// slider passes through several values a second, and every swap to a
    /// new copy is heard as a short gap; Android settles its looped clip
    /// audio over the same 500 ms.
    private let equalizerSettleSeconds = 0.5

    /// How much of its sound before and after the stretch a track plays an
    /// equalized copy holds: the filters settle into the first, and a seek
    /// or a drift correction can land in either.
    private let copyMarginSeconds = 0.25

    /// The most of its sound a track bounded neither by its slot on the video
    /// nor by its trim is equalized for. The editor bounds every track.
    private let maxCopySeconds = 300.0

    /// Called when a track's sound was swapped while it should be playing,
    /// so the owner can sync it to the picture again at once.
    var onNeedsSync: (() -> Void)?

    /// Copies left by an earlier run, which no player of this one plays, are
    /// deleted when the first manager of this run is created. They are listed
    /// at once, before this run renders any, and only that list is deleted.
    private static let leftoverCopiesRemoved: Void = {
        let leftovers = EqualizedAudioFile.copies()
        DispatchQueue.global(qos: .utility).async {
            for file in leftovers { try? FileManager.default.removeItem(at: file) }
        }
    }()

    init() {
        _ = Self.leftoverCopiesRemoved
    }

    /// Replaces all audio overlays with the given track definitions.
    func setTracks(from tracksRaw: [[String: Any]]) {
        log.info(
            "Replacing audio overlays with \(tracksRaw.count) track(s)",
            name: logName
        )
        disposePlayers()
        defer {
            cancelUnwantedRenders()
            evictUnusedFiles()
        }

        for (index, map) in tracksRaw.enumerated() {
            guard let uri = map["uri"] as? String else {
                log.warning(
                    "Audio overlay track \(index): skipping track with no uri",
                    name: logName
                )
                continue
            }
            let vol = (map["volume"] as? NSNumber)?.floatValue ?? 1.0
            let videoStartMs = (map["videoStartMs"] as? NSNumber)?.doubleValue ?? 0
            let videoEndMs = (map["videoEndMs"] as? NSNumber)?.doubleValue
            let trackStartMs = (map["trackStartMs"] as? NSNumber)?.doubleValue ?? 0
            let trackEndMs = (map["trackEndMs"] as? NSNumber)?.doubleValue
            let trackSpeed = (map["playbackSpeed"] as? NSNumber)
                .map(\.doubleValue)
                .flatMap { $0 > 0 && $0.isFinite ? $0 : nil } ?? 1

            let url: URL
            if uri.hasPrefix("/") {
                url = URL(fileURLWithPath: uri)
            } else if let parsed = URL(string: uri) {
                url = parsed
            } else {
                log.warning(
                    "Audio overlay track \(index): skipping invalid uri",
                    name: logName
                )
                continue
            }

            tracks.append(
                AudioOverlayTrack(
                    sounding: addPlayer(
                        to: AudioOverlayEntry(
                            player: AVPlayer(),
                            source: url,
                            videoStartSec: videoStartMs / 1000.0,
                            videoEndSec: videoEndMs.map { $0 / 1000.0 },
                            trackStartSec: trackStartMs / 1000.0,
                            trackEndSec: trackEndMs.map { $0 / 1000.0 },
                            speed: trackSpeed,
                            trackIndex: index,
                            baseVolume: vol,
                            fade: AudioOverlayFade(map: map),
                            volumeCurve: AudioOverlayVolumeCurve(map: map),
                            equalizer: AudioEqualizer.from(map["equalizer"])
                        ))))
        }
    }

    /// Gives [entry]'s player its sound, its volume and its mix.
    private func addPlayer(to entry: AudioOverlayEntry) -> AudioOverlayEntry {
        let equalizer = entry.equalizer
        let equalizedFile = equalizer.flatMap { equalizedFiles[copyKey(for: entry, $0)] }
        entry.player.replaceCurrentItem(
            with: makeItem(url: equalizedFile?.url ?? entry.source, for: entry))
        entry.playingStartSec = equalizedFile?.startSec ?? 0
        if equalizedFile != nil {
            entry.playingEqualizer = equalizer
        } else if equalizer != nil {
            // Silent until its copy is ready, rather than heard unequalized.
            entry.isAwaitingEqualizer = true
            renderEqualizer(for: entry, after: 0)
        }
        applyVolume(to: entry)
        attachMix(to: entry)
        return entry
    }

    /// Sets volume for the overlay at `index`.
    func setTrackVolume(at index: Int, volume: Float) {
        guard tracks.indices.contains(index) else {
            log.warning(
                "Audio overlay index \(index): volume update out of bounds",
                name: logName
            )
            return
        }
        log.debug(
            "Audio overlay track \(tracks[index].sounding.trackIndex): volume set to \(volume)",
            name: logName
        )
        for entry in tracks[index].entries {
            let previousBoost = entry.boost
            entry.baseVolume = volume
            applyVolume(to: entry)
            if entry.boost != previousBoost { attachMix(to: entry) }
        }
    }

    /// Sets the equalizer of the overlay at `index`; nil plays it unchanged.
    ///
    /// The track keeps playing what it played until the equalizer has stayed
    /// put for ``equalizerSettleSeconds`` and its copy is rendered.
    func setTrackEqualizer(at index: Int, equalizer: AudioEqualizer?) {
        guard tracks.indices.contains(index) else { return }
        for entry in tracks[index].entries where entry.equalizer != equalizer {
            entry.equalizer = equalizer
            renderEqualizer(for: entry, after: equalizerSettleSeconds)
        }
    }

    /// Gives `entry` the sound its equalizer asks for, [delay] seconds from
    /// now unless the equalizer changes again first: its own file, or an
    /// equalized copy, rendered off the main thread when none is kept.
    private func renderEqualizer(for entry: AudioOverlayEntry, after delay: Double) {
        entry.equalizerGeneration += 1
        let generation = entry.equalizerGeneration
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self, weak entry] in
            guard let self, let entry, generation == entry.equalizerGeneration else { return }
            // Whatever an earlier change of this track set rendering is not
            // wanted any more.
            self.cancelUnwantedRenders()
            guard let equalizer = entry.equalizer else {
                self.play(entry, file: EqualizedCopy(url: entry.source, startSec: 0), equalizer: nil)
                return
            }
            let key = self.copyKey(for: entry, equalizer)
            if let file = self.equalizedFiles[key] {
                self.play(entry, file: file, equalizer: equalizer)
                return
            }
            let render = self.render(key)
            Task { @MainActor [weak self, weak entry] in
                let file = await render.value
                guard let self else { return }
                guard let entry, generation == entry.equalizerGeneration,
                    self.overlays.contains(where: { $0 === entry })
                else {
                    self.evictUnusedFiles()
                    return
                }
                guard let file else {
                    self.log.warning(
                        "Audio overlay track \(entry.trackIndex): could not equalize its sound, "
                            + (entry.isAwaitingEqualizer
                                ? "playing it unchanged" : "keeping the sound it plays"),
                        name: self.logName
                    )
                    entry.isAwaitingEqualizer = false
                    self.applyVolume(to: entry)
                    return
                }
                self.play(entry, file: file, equalizer: equalizer)
            }
        }
    }

    /// The render making the copy [key] names: the one still running, or a
    /// new one off the main thread, which downloads a remote sound first
    /// unless a download is kept. Its file is kept in [equalizedFiles].
    private func render(_ key: EqualizedFileKey) -> Task<EqualizedCopy?, Never> {
        if let running = renders[key] {
            log.info(
                "Audio overlay: waiting for the equalized copy of "
                    + "\(key.source.lastPathComponent) already rendering",
                name: logName
            )
            return running.task
        }
        log.info(
            "Audio overlay: rendering an equalized copy of \(key.source.lastPathComponent) "
                + "from \(key.startSec)s to \(key.endSec)s",
            name: logName
        )
        let id = UUID()
        let download = downloads[key.source]
        let task = Task { @MainActor [weak self] () -> EqualizedCopy? in
            let work = Task.detached(priority: .userInitiated) {
                () -> (local: URL?, copy: EqualizedCopy?) in
                let local: URL?
                if let download {
                    local = download
                } else {
                    local = await EqualizedAudioFile.localCopy(of: key.source)
                }
                guard let local, !Task.isCancelled else { return (local, nil) }
                let copy = await EqualizedAudioFile.render(
                    source: local, equalizer: key.equalizer, from: key.startSec, to: key.endSec)
                return (local, copy)
            }
            let rendered = await withTaskCancellationHandler {
                await work.value
            } onCancel: {
                work.cancel()
            }
            let isDownload = !key.source.isFileURL && rendered.local != download
            guard let self, !Task.isCancelled else {
                rendered.copy.map { try? FileManager.default.removeItem(at: $0.url) }
                // A cancelled render's download is kept for the next one,
                // unless the manager is gone.
                if self == nil, isDownload {
                    rendered.local.map { try? FileManager.default.removeItem(at: $0) }
                } else if let self, isDownload, let local = rendered.local {
                    self.keepDownload(local, of: key.source)
                }
                return nil
            }
            if self.renders[key]?.id == id { self.renders[key] = nil }
            if isDownload, let local = rendered.local { self.keepDownload(local, of: key.source) }
            if let copy = rendered.copy { self.equalizedFiles[key] = copy }
            return rendered.copy
        }
        renders[key] = (id, task)
        return task
    }

    /// Keeps [local] as the download of [source], unless one is kept already.
    private func keepDownload(_ local: URL, of source: URL) {
        if let kept = downloads[source], kept != local {
            try? FileManager.default.removeItem(at: local)
        } else {
            downloads[source] = local
        }
    }

    /// Cancels the renders no track waits for: those of an equalizer changed
    /// again since, or of a track no longer set.
    private func cancelUnwantedRenders() {
        let wanted = Set(
            overlays.compactMap { entry in entry.equalizer.map { copyKey(for: entry, $0) } })
        for (key, render) in renders where !wanted.contains(key) {
            render.task.cancel()
            renders[key] = nil
            log.info(
                "Audio overlay: cancelled the equalized copy of "
                    + "\(key.source.lastPathComponent) no track waits for",
                name: logName
            )
        }
    }

    /// The copy of [entry]'s sound through [equalizer]: the stretch of its
    /// sound it can play, from its trim start to where its slot or its trim
    /// ends, whichever is first, with [copyMarginSeconds] on either side.
    private func copyKey(for entry: AudioOverlayEntry, _ equalizer: AudioEqualizer) -> EqualizedFileKey {
        var lengths: [Double] = []
        if let videoEnd = entry.videoEndSec {
            lengths.append(entry.fileSec(ofVideoSec: videoEnd - entry.videoStartSec))
        }
        if let trackEnd = entry.trackEndSec { lengths.append(trackEnd - entry.trackStartSec) }
        let length = min(max(lengths.min() ?? maxCopySeconds, 0), maxCopySeconds)
        return EqualizedFileKey(
            source: entry.source,
            equalizer: equalizer,
            startSec: max(entry.trackStartSec - copyMarginSeconds, 0),
            endSec: entry.trackStartSec + length + copyMarginSeconds
        )
    }

    /// Swaps `entry`'s sound for [file], which plays [equalizer], and has a
    /// track that was playing synced to the picture again.
    private func play(_ entry: AudioOverlayEntry, file: EqualizedCopy, equalizer: AudioEqualizer?) {
        entry.isAwaitingEqualizer = false
        guard entry.playingEqualizer != equalizer else {
            applyVolume(to: entry)
            return
        }
        let wasActive = entry.isActive
        let wasWanted = wasActive || entry.cue != .none
        halt(entry)
        entry.player.replaceCurrentItem(with: makeItem(url: file.url, for: entry))
        entry.pendingSeek = nil
        entry.playingStartSec = file.startSec
        entry.playingEqualizer = equalizer
        entry.mixInputs = nil
        applyVolume(to: entry)
        attachMix(to: entry)
        evictUnusedFiles()
        log.info(
            "Audio overlay track \(entry.trackIndex): plays "
                + (equalizer == nil ? "its own sound" : "an equalized copy"),
            name: logName
        )
        if wasWanted { onNeedsSync?() }
    }

    /// Deletes the equalized copies and downloads no track plays or waits
    /// for any more.
    private func evictUnusedFiles() {
        let used = Set(
            overlays.flatMap { entry in
                [entry.playingEqualizer, entry.equalizer].compactMap { equalizer in
                    equalizer.map { copyKey(for: entry, $0) }
                }
            })
        for (key, file) in equalizedFiles where !used.contains(key) {
            try? FileManager.default.removeItem(at: file.url)
            equalizedFiles[key] = nil
        }
        let sources = Set(overlays.map(\.source))
        for (source, file) in downloads where !sources.contains(source) {
            try? FileManager.default.removeItem(at: file)
            downloads[source] = nil
        }
    }

    /// Starts the tracks that are ready where the video is, in the same
    /// moment as the video: called right after it was told to play.
    func resume(_ clock: AudioOverlayClock) {
        restWork?.cancel()
        for track in tracks {
            let entry = track.sounding
            guard !entry.isActive, entry.window.covers(clock.videoSec),
                isReady(entry, forAudioSec: entry.audioSec(atVideoSec: clock.videoSec))
            else { continue }
            start(entry, rate: clock.speed * entry.speed, context: "resume")
        }
    }

    /// Whether [entry]'s player stands ready close enough to [audioSec] to
    /// play it without a seek.
    private func isReady(_ entry: AudioOverlayEntry, forAudioSec audioSec: Double) -> Bool {
        guard case .ready(let readySec) = entry.cue else { return false }
        return abs(entry.videoSec(ofFileSec: audioSec - readySec)) <= readyToleranceSec
    }

    /// Plays [entry] from where its player stands ready.
    private func start(_ entry: AudioOverlayEntry, rate: Double, context: String) {
        entry.cue = .none
        entry.pendingSeek = nil
        entry.isActive = true
        play(entry, rate: rate)
        log.info(
            "Audio overlay track \(entry.trackIndex): \(context), ready, at speed \(rate)",
            name: logName
        )
        reportStatusIfChanged(for: entry, context: context)
    }

    /// Stops [entry]'s player and forgets what it was made ready for.
    private func halt(_ entry: AudioOverlayEntry) {
        entry.player.pause()
        entry.player.automaticallyWaitsToMinimizeStalling = true
        entry.steadyFromSec = nil
        entry.isActive = false
        entry.cue = .none
    }

    /// Plays `entry` at [rate].
    ///
    /// The rate goes in as the player's default rate, which `play()` starts
    /// at. Starting at 1 and changing the rate straight after left the
    /// clock of a track at its own speed standing still for over 0.7 s, often
    /// until it was seeked again, in up to 11 of 16 starts after a seek:
    /// measured on macOS for a 0.8x track on a Bluetooth route. At 1x, and
    /// started this way at any rate, it never did.
    private func play(_ entry: AudioOverlayEntry, rate: Double) {
        entry.player.defaultRate = Float(rate)
        entry.player.play()
    }

    /// Pauses all overlay players and marks them inactive.
    func pauseAndDeactivateAll() {
        for entry in overlays {
            // Report the deactivation, not the call: pause arrives on every
            // stop and every pause tap, and re-logging already-idle tracks
            // spends bug-report capacity on a non-event.
            guard entry.isActive else {
                // A track still waiting for its cue must not start by itself.
                // One only made ready for it stays so.
                if case .scheduled = entry.cue { halt(entry) }
                continue
            }
            halt(entry)
            log.info(
                "Audio overlay track \(entry.trackIndex): paused and deactivated",
                name: logName
            )
        }
    }

    /// Updates playback speed on currently active overlay players.
    func setSpeed(_ speed: Double) {
        for entry in overlays where entry.isActive {
            entry.player.defaultRate = Float(speed * entry.speed)
            entry.player.rate = Float(speed * entry.speed)
        }
    }

    /// Starts, stops or corrects each track by where the video is, and gets it
    /// ready for its next start. Over a paused video, makes the tracks ready to
    /// play on.
    func update(_ clock: AudioOverlayClock) {
        guard !tracks.isEmpty else { return }
        // Runs every 0.2 seconds on the main queue for every player instance.
        // Console-only so user bug reports retain capacity for state
        // transitions and failures, and debug-only because a console trace
        // never reaches a bug report in the first place.
        #if DEBUG
        print("[AudioOverlay] update: position \(clock.videoSec)")
        #endif
        for entry in overlays { reportStatusIfChanged(for: entry, context: "update") }
        restWork?.cancel()
        guard clock.isPlaying else {
            rest(at: clock)
            return
        }
        let nowSec = CMClockGetTime(CMClockGetHostTimeClock()).seconds
        for track in tracks {
            followCues(of: track, clock: clock, nowSec: nowSec)
            follow(track.sounding, clock: clock, nowSec: nowSec)
            cueNext(of: track, clock: clock, nowSec: nowSec)
        }
    }

    /// Starts, stops or corrects [entry], the player of its track that sounds
    /// in this lap, by where the video is.
    private func follow(_ entry: AudioOverlayEntry, clock: AudioOverlayClock, nowSec: Double) {
        // Where the video loops, its clock can still read the end of the last
        // lap after the sound has started the next one on time. Judged by
        // that, the sound was stopped and started again, late.
        if let steadyFromSec = entry.steadyFromSec {
            guard nowSec >= steadyFromSec else { return }
            entry.steadyFromSec = nil
            // Only told not to wait for data so that it could start on time.
            entry.player.automaticallyWaitsToMinimizeStalling = true
        }
        guard entry.window.covers(clock.videoSec) else {
            guard entry.isActive else { return }
            halt(entry)
            log.info(
                "Audio overlay track \(entry.trackIndex): paused outside active range",
                name: logName
            )
            return
        }
        // About to start at its cue.
        if case .scheduled = entry.cue { return }

        let expectedAudioSec = entry.audioSec(atVideoSec: clock.videoSec)
        let rate = clock.speed * entry.speed
        setEnd(of: entry, lap: clock.lap)
        let playerSec = CMTimeGetSeconds(entry.player.currentTime())
        let behindSec = expectedAudioSec - (playerSec + entry.playingStartSec)
        let isRunning = entry.player.rate > 0
        // It has ended, at most slightly ahead of the picture. Started again, it
        // would repeat its last moment, or be sought at every sync once the
        // picture is past its end.
        if entry.isActive, !isRunning, hasEnded(entry),
            entry.videoSec(ofFileSec: behindSec) >= -AudioOverlaySeekLead.driftThresholdSec
        {
            return
        }
        // A player that has stopped at its end is still active, but only a
        // start gets it going again: a seek would leave it silent.
        guard entry.isActive, isRunning else {
            if isReady(entry, forAudioSec: expectedAudioSec) {
                start(entry, rate: rate, context: "playback start")
                return
            }
            log.info(
                "Audio overlay track \(entry.trackIndex): starting playback " +
                    "at \(expectedAudioSec)s, speed \(rate), " +
                    "aimed \(seekLead.aheadSec(rate: rate))s ahead",
                name: logName
            )
            entry.cue = .none
            seekOntoPicture(entry, atSec: expectedAudioSec, rate: rate, reason: "playback start")
            play(entry, rate: rate)
            entry.isActive = true
            reportStatusIfChanged(for: entry, context: "playback start")
            return
        }

        // Correct drift, measured in video time: that is how far the sound is
        // off the picture, whatever the track's speed.
        if seekLead.needsSeek(
            behindSec: behindSec,
            trackSpeed: entry.speed,
            rate: rate,
            playerSec: playerSec,
            pending: &entry.pendingSeek,
            now: ProcessInfo.processInfo.systemUptime
        ) {
            log.debug(
                "Audio overlay track \(entry.trackIndex): " +
                    "\(entry.videoSec(ofFileSec: behindSec))s behind the picture, " +
                    "seeking \(seekLead.aheadSec(rate: rate))s ahead",
                name: logName
            )
            seekOntoPicture(
                entry, atSec: expectedAudioSec, rate: rate, reason: "drift correction")
        }
    }

    // MARK: - Cues

    /// Follows the players of [track] that were told when to start: one whose
    /// time has come sounds from now on, and one whose cue moved since, as by
    /// a seek or a stall, is told again.
    private func followCues(
        of track: AudioOverlayTrack, clock: AudioOverlayClock, nowSec: Double
    ) {
        for entry in track.entries {
            guard case .scheduled(let audioSec, let hostSec) = entry.cue else { continue }
            if nowSec >= hostSec {
                entry.cue = .none
                entry.pendingSeek = nil
                entry.isActive = true
                entry.steadyFromSec = hostSec + steadyAfterSec
                if entry !== track.sounding { track.handOver { halt($0) } }
                log.info(
                    "Audio overlay track \(entry.trackIndex): started on its cue " +
                        "at \(audioSec)s",
                    name: logName
                )
                continue
            }
            guard let cue = entry.window.nextCue(after: clock.videoSec, lap: clock.lap),
                cue.audioSec == audioSec,
                let movedSec = clock.hostSec(atVideoSec: cue.videoSec),
                movedSec - nowSec <= cueLookaheadSec
            else {
                halt(entry)
                continue
            }
            if abs(movedSec - hostSec) > cueToleranceSec {
                schedule(entry, atAudioSec: audioSec, hostSec: movedSec, clock: clock)
            }
        }
    }

    /// Makes a player of [track] ready for the next time the track starts,
    /// and tells it when to once that is near.
    private func cueNext(of track: AudioOverlayTrack, clock: AudioOverlayClock, nowSec: Double) {
        let sounding = track.sounding
        // Just started: the clock may still have to reach the cue it started
        // at, which is not another one.
        guard sounding.steadyFromSec == nil,
            let cue = sounding.window.nextCue(after: clock.videoSec, lap: clock.lap)
        else { return }
        let entry: AudioOverlayEntry
        if let standby = track.standby, standby.cue.audioSec == cue.audioSec {
            // Stays the one for this cue, also once the other is free again:
            // the two would sound at once.
            entry = standby
        } else if sounding.isActive {
            // Its own player is free again in time for a later cue.
            guard sounding.window.needsSecondPlayer(for: cue, lap: clock.lap) else { return }
            entry = track.standby ?? addPlayer(to: sounding.copy(player: AVPlayer()))
            track.standby = entry
        } else {
            entry = sounding
        }
        if case .scheduled = entry.cue { return }
        makeReady(entry, atAudioSec: cue.audioSec, rate: clock.speed * entry.speed)
        guard case .ready = entry.cue,
            let hostSec = clock.hostSec(atVideoSec: cue.videoSec),
            hostSec > nowSec, hostSec - nowSec <= cueLookaheadSec
        else { return }
        schedule(entry, atAudioSec: cue.audioSec, hostSec: hostSec, clock: clock)
    }

    /// Tells [entry]'s player, ready at [audioSec], to start at [hostSec].
    private func schedule(
        _ entry: AudioOverlayEntry,
        atAudioSec audioSec: Double,
        hostSec: Double,
        clock: AudioOverlayClock
    ) {
        setEnd(of: entry, lap: clock.lap)
        entry.cue = .scheduled(audioSec: audioSec, hostSec: hostSec)
        entry.steadyFromSec = nil
        // AVFoundation raises when a player that may wait is given a time.
        entry.player.automaticallyWaitsToMinimizeStalling = false
        entry.player.setRate(
            Float(clock.speed * entry.speed),
            time: itemTime(audioSec - entry.playingStartSec),
            atHostTime: CMTime(seconds: hostSec, preferredTimescale: 1_000_000)
        )
    }

    /// Seeks [entry]'s idle player to [audioSec] of its sound and prerolls it
    /// there, unless it is or gets ready there already.
    private func makeReady(_ entry: AudioOverlayEntry, atAudioSec audioSec: Double, rate: Double) {
        guard entry.cue.audioSec != audioSec, let item = entry.player.currentItem,
            item.status != .failed
        else { return }
        entry.pendingSeek = nil
        let id = UUID()
        entry.cue = .preparing(audioSec: audioSec, id: id)
        // Only a player whose item is ready can preroll.
        guard item.status == .readyToPlay, entry.player.status == .readyToPlay else {
            entry.whenItemIsReady(item) { [weak self, weak entry] in
                guard let self, let entry, entry.cue == .preparing(audioSec: audioSec, id: id)
                else { return }
                self.prepare(entry, atAudioSec: audioSec, rate: rate, id: id)
            }
            return
        }
        prepare(entry, atAudioSec: audioSec, rate: rate, id: id)
    }

    private func prepare(
        _ entry: AudioOverlayEntry, atAudioSec audioSec: Double, rate: Double, id: UUID
    ) {
        let preparing = AudioOverlayCueState.preparing(audioSec: audioSec, id: id)
        let time = itemTime(audioSec - entry.playingStartSec)
        entry.player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero) {
            [weak entry] landed in
            DispatchQueue.main.async {
                guard let entry, entry.cue == preparing else { return }
                guard landed, entry.player.rate == 0, entry.player.status == .readyToPlay
                else {
                    entry.cue = .none
                    return
                }
                entry.player.preroll(atRate: Float(rate)) { [weak entry] prerolled in
                    DispatchQueue.main.async {
                        guard let entry, entry.cue == preparing else { return }
                        entry.cue = prerolled ? .ready(audioSec: audioSec) : .none
                    }
                }
            }
        }
    }

    /// Stops what still sounds over the paused video, and makes every track
    /// ready to play on from where it rests: the sound at the picture, or its
    /// next start.
    private func rest(at clock: AudioOverlayClock) {
        pauseAndDeactivateAll()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            for track in self.tracks {
                let entry = track.sounding
                let covered = entry.window.covers(clock.videoSec)
                guard
                    let audioSec = covered
                        ? entry.audioSec(atVideoSec: clock.videoSec)
                        : entry.window.nextCue(after: clock.videoSec, lap: clock.lap)?.audioSec
                else { continue }
                self.setEnd(of: entry, lap: clock.lap)
                self.makeReady(entry, atAudioSec: audioSec, rate: clock.speed * entry.speed)
            }
        }
        restWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + restSettleSeconds, execute: work)
    }

    /// Ends [entry]'s item where the track stops on the video, or the video
    /// loops, rather than up to a position sync later.
    private func setEnd(of entry: AudioOverlayEntry, lap: Range<Double>?) {
        guard let item = entry.player.currentItem else { return }
        let end = entry.window.endSec(lap: lap).map {
            itemTime(entry.audioSec(atVideoSec: $0) - entry.playingStartSec)
        } ?? .invalid
        if item.forwardPlaybackEndTime != end { item.forwardPlaybackEndTime = end }
    }

    /// Whether [entry]'s player stands at the end of its item, the one set by
    /// [setEnd] or else its file's.
    private func hasEnded(_ entry: AudioOverlayEntry) -> Bool {
        guard let item = entry.player.currentItem else { return false }
        let setEnd = item.forwardPlaybackEndTime
        let end = setEnd.isNumeric ? setEnd : item.duration
        return end.isNumeric
            && entry.player.currentTime().seconds >= end.seconds - endToleranceSec
    }

    /// Releases all overlay players, clears the list and deletes the files
    /// rendered or downloaded for them.
    func disposeAll() {
        disposePlayers()
        cancelUnwantedRenders()
        evictUnusedFiles()
    }

    private func disposePlayers() {
        restWork?.cancel()
        guard !tracks.isEmpty else { return }
        log.debug("Disposing \(overlays.count) audio overlay(s)", name: logName)
        for entry in overlays {
            halt(entry)
            entry.player.replaceCurrentItem(with: nil)
        }
        tracks.removeAll()
    }

    /// Sets the player's own volume: the track's level up to 100 %, or
    /// silence while a fade in waits for its mix, so a start inside the fade
    /// does not play its first moments at full level, and while its first
    /// equalized copy renders. The level above 100 % is the mix's; see
    /// [attachMix].
    private func applyVolume(to entry: AudioOverlayEntry) {
        let holdsSilent =
            (entry.isAwaitingMix && (entry.fade.fadeInSec > 0 || entry.volumeCurve != nil))
            || entry.isAwaitingEqualizer
        entry.player.volume = holdsSilent ? 0 : min(entry.baseVolume, 1)
    }

    /// Puts the track's fade and its boost above 100 % on its player item as
    /// an `AVAudioMix`, which amplifies where `AVPlayer.volume` is not known
    /// to: the export applies the same mix volumes.
    ///
    /// The mix needs the file's audio track and duration, which load
    /// asynchronously; a local file usually resolves them before the overlay
    /// starts. The fade and boost are read once they have, so the latest of
    /// overlapping calls wins. They are kept after that, so a later call — a
    /// volume dragged live — swaps the mix in at once and never holds a fading
    /// track silent while it reloads.
    private func attachMix(to entry: AudioOverlayEntry) {
        guard let item = entry.player.currentItem else { return }
        guard !entry.fade.isNone || entry.boost > 1 || entry.volumeCurve != nil else {
            item.audioMix = nil
            return
        }
        // Once the track is loaded the mix is rebuilt at once, so a volume
        // dragged live never waits on, or goes silent for, a reload.
        if let inputs = entry.mixInputs, inputs.item === item {
            setMix(on: item, for: entry, track: inputs.track, fileDuration: inputs.fileDuration)
            return
        }
        entry.isAwaitingMix = true
        applyVolume(to: entry)
        let asset = item.asset
        Task { @MainActor [weak self, weak entry] in
            let track = try? await asset.loadTracks(withMediaType: .audio).first
            let fileDuration = try? await asset.load(.duration)
            guard let self, let entry, entry.player.currentItem === item else { return }
            entry.isAwaitingMix = false
            defer { self.applyVolume(to: entry) }
            guard let track else {
                self.log.warning(
                    "Audio overlay track \(entry.trackIndex): no audio track, playing without fade",
                    name: self.logName
                )
                return
            }
            entry.mixInputs = (item, track, fileDuration)
            self.setMix(on: item, for: entry, track: track, fileDuration: fileDuration)
        }
    }

    /// Puts `entry`'s current fade and boost on `item` as its audio mix.
    private func setMix(
        on item: AVPlayerItem,
        for entry: AudioOverlayEntry,
        track: AVAssetTrack,
        fileDuration: CMTime?
    ) {
        let boost = entry.boost
        let ramps = fadeRamps(for: entry, fileDuration: fileDuration)
        let parameters = AVMutableAudioMixInputParameters(track: track)
        // The level the track holds between ramps. Only set where no ramp
        // starts: AVFoundation rejects overlapping volume changes with an
        // Objective-C exception, which aborts the process.
        // The ramps are in video time and play in the source's, which a
        // track's speed stretches and a copy starts later in.
        let start = entry.trackStartSec - entry.playingStartSec
        if boost > 1,
            ramps.first.map({ start + entry.fileSec(ofVideoSec: $0.startSec) > 0 }) ?? true
        {
            parameters.setVolume(boost, at: .zero)
        }
        for ramp in ramps {
            parameters.setVolumeRamp(
                fromStartVolume: Float(ramp.fromGain),
                toEndVolume: Float(ramp.toGain),
                timeRange: CMTimeRange(
                    start: itemTime(start + entry.fileSec(ofVideoSec: ramp.startSec)),
                    end: itemTime(start + entry.fileSec(ofVideoSec: ramp.endSec))
                )
            )
        }
        let mix = AVMutableAudioMix()
        mix.inputParameters = [parameters]
        item.audioMix = mix
        log.debug(
            "Audio overlay track \(entry.trackIndex): fade in \(entry.fade.fadeInSec)s, " +
                "fade out \(entry.fade.fadeOutSec)s, boost \(boost), " +
                "\(entry.volumeCurve?.timesSec.count ?? 0) curve points attached",
            name: logName
        )
    }

    /// The fade ramps of `entry`, in seconds of video from its start.
    ///
    /// The fade out ends where the track stops sounding: the end of its slot
    /// on the video timeline, the end of its trimmed audio, or the end of the
    /// file, whichever comes first. With none of them known only the fade in
    /// can be placed.
    private func fadeRamps(
        for entry: AudioOverlayEntry,
        fileDuration: CMTime?
    ) -> [AudioOverlayFade.Ramp] {
        var ends: [Double] = []
        if let videoEnd = entry.videoEndSec { ends.append(videoEnd - entry.videoStartSec) }
        if let trackEnd = entry.trackEndSec {
            ends.append(entry.videoSec(ofFileSec: trackEnd - entry.trackStartSec))
        }
        if let fileDuration, fileDuration.isNumeric, fileDuration.seconds.isFinite {
            ends.append(
                entry.videoSec(
                    ofFileSec: entry.playingStartSec + fileDuration.seconds - entry.trackStartSec))
        }
        return entry.fade.ramps(
            audibleSec: ends.min(),
            level: Double(entry.boost),
            curve: entry.volumeCurve,
            videoStartSec: entry.videoStartSec
        )
    }

    /// A player item for [url] that keeps the pitch of a track played at its
    /// own speed. The spectral algorithm is the one meant for music.
    private func makeItem(url: URL, for entry: AudioOverlayEntry) -> AVPlayerItem {
        let item = AVPlayerItem(url: url)
        if entry.speed != 1 { item.audioTimePitchAlgorithm = .spectral }
        return item
    }

    private func itemTime(_ seconds: Double) -> CMTime {
        CMTime(seconds: max(seconds, 0), preferredTimescale: 44_100)
    }

    /// Seeks `entry` to where its sound belongs at the picture, [audioSec]
    /// of its source, aimed ahead by what it plays while the seek stands
    /// still at [rate]; see ``AudioOverlaySeekLead``.
    private func seekOntoPicture(
        _ entry: AudioOverlayEntry,
        atSec audioSec: Double,
        rate: Double,
        reason: String
    ) {
        seekCount += 1
        let id = seekCount
        let pending = seekLead.seek(
            id: id,
            onto: audioSec - entry.playingStartSec,
            rate: rate,
            issuedAt: ProcessInfo.processInfo.systemUptime
        )
        entry.pendingSeek = pending
        seek(entry, to: CMTime(seconds: pending.targetSec, preferredTimescale: 600), reason: reason) {
            [weak entry] completed in
            guard let entry, entry.pendingSeek?.id == id else { return }
            if completed {
                entry.pendingSeek?.landed = true
            } else {
                entry.pendingSeek = nil
            }
        }
    }

    private func seek(
        _ entry: AudioOverlayEntry,
        to time: CMTime,
        reason: String,
        onCompletion: ((Bool) -> Void)? = nil
    ) {
        entry.player.seek(
            to: time,
            toleranceBefore: .zero,
            toleranceAfter: .zero
        ) { [weak self, weak entry] completed in
            // AVFoundation does not document which queue delivers this, and
            // AVPlayer is not thread-safe. Every other read and write of
            // overlay state happens on the main queue, so hop back before
            // touching the entry's last-reported status fields.
            DispatchQueue.main.async {
                onCompletion?(completed)
                guard let self, let entry else { return }
                let message = "Audio overlay track \(entry.trackIndex): " +
                    "\(reason) seek completed=\(completed)"
                if completed {
                    self.log.debug(message, name: self.logName)
                } else {
                    self.log.warning(message, name: self.logName)
                }
                self.reportStatusIfChanged(
                    for: entry,
                    context: "\(reason) seek"
                )
            }
        }
    }

    private func reportStatusIfChanged(
        for entry: AudioOverlayEntry,
        context: String
    ) {
        let playerStatus = entry.player.status
        let itemStatus = entry.player.currentItem?.status
        let itemError = entry.player.currentItem?.error
        let itemErrorDescription = itemError.map { error in
            let nsError = error as NSError
            return "\(nsError.domain)(\(nsError.code)): \(nsError.localizedDescription)"
        }

        guard playerStatus != entry.lastPlayerStatus ||
            itemStatus != entry.lastItemStatus ||
            itemErrorDescription != entry.lastItemErrorDescription
        else {
            return
        }

        entry.lastPlayerStatus = playerStatus
        entry.lastItemStatus = itemStatus
        entry.lastItemErrorDescription = itemErrorDescription

        let errorDescription = itemErrorDescription ?? "none"
        let message = "Audio overlay track \(entry.trackIndex): \(context), " +
            "player.status=\(String(describing: playerStatus)), " +
            "currentItem.status=\(String(describing: itemStatus)), " +
            "currentItem.error=\(errorDescription)"
        if playerStatus == .failed || itemStatus == .failed || itemError != nil {
            log.error(message, name: logName)
        } else {
            log.info(message, name: logName)
        }
    }
}

/// An equalized copy of a sound; see ``EqualizedAudioFile``.
struct EqualizedFileKey: Hashable {
    let source: URL
    let equalizer: AudioEqualizer
    /// The stretch of [source] the copy holds, in its seconds.
    let startSec: Double
    let endSec: Double
}

/// One track's players.
final class AudioOverlayTrack {
    /// The one that sounds in this lap, or starts next.
    private(set) var sounding: AudioOverlayEntry
    /// The one that takes over where the video loops, for a track that sounds
    /// up to there. Made once the track first needs it.
    var standby: AudioOverlayEntry?

    var entries: [AudioOverlayEntry] { [sounding] + (standby.map { [$0] } ?? []) }

    init(sounding: AudioOverlayEntry) { self.sounding = sounding }

    /// Lets [standby] sound from now on, and [stop]s the one it takes over
    /// from, which stands by for the next lap.
    func handOver(stop: (AudioOverlayEntry) -> Void) {
        guard let next = standby else { return }
        standby = sounding
        sounding = next
        standby.map(stop)
    }
}

/// How far a player is with starting its track on time.
enum AudioOverlayCueState: Equatable {
    /// Plays, or was not made ready.
    case none
    /// Being seeked and prerolled for the sound to start at [audioSec].
    case preparing(audioSec: Double, id: UUID)
    /// Stands at [audioSec], prerolled.
    case ready(audioSec: Double)
    /// Told to start [audioSec] at a host time.
    case scheduled(audioSec: Double, hostSec: Double)

    /// Where in its file the sound is to start, if anywhere.
    var audioSec: Double? {
        switch self {
        case .none: return nil
        case .preparing(let audioSec, _), .ready(let audioSec), .scheduled(let audioSec, _):
            return audioSec
        }
    }
}

/// Holds one audio overlay player and its scheduling metadata.
final class AudioOverlayEntry {
    let player: AVPlayer
    /// The track's own sound, which its player plays unless equalized.
    let source: URL
    let videoStartSec: Double
    let videoEndSec: Double?
    let trackStartSec: Double
    let trackEndSec: Double?
    /// How many seconds of the file play per second of video.
    let speed: Double
    var isActive: Bool = false
    /// How far its player is with starting it on time.
    var cue = AudioOverlayCueState.none
    /// From when, in host time, a track started on its cue is held to the
    /// picture again; `nil` once it is.
    var steadyFromSec: Double?
    private var itemObservation: NSKeyValueObservation?
    let trackIndex: Int
    /// The track's volume before its fade is applied, above 1 when boosted.
    var baseVolume: Float
    let fade: AudioOverlayFade
    /// Scales the volume over the video timeline; nil keeps it constant.
    let volumeCurve: AudioOverlayVolumeCurve?
    /// Whether the fade and boost's audio mix is still loading.
    var isAwaitingMix: Bool = false
    /// What the mix is built from, once loaded for `item`; see `attachMix`.
    var mixInputs: (item: AVPlayerItem, track: AVAssetTrack, fileDuration: CMTime?)?

    /// The part of [baseVolume] above 100 %, as a gain; 1 when there is none.
    var boost: Float { max(baseVolume, 1) }
    /// The equalizer the track is to play with.
    var equalizer: AudioEqualizer?
    /// The equalizer of the sound its player has now: nil for [source]
    /// itself, otherwise an equalized copy.
    var playingEqualizer: AudioEqualizer?
    /// Where in [source] the file its player has now starts: 0 for [source]
    /// itself, later for a copy of the stretch it plays. The player's time
    /// is that much earlier than the source's.
    var playingStartSec: Double = 0
    /// Whether the track waits, silent, for its first equalized copy.
    var isAwaitingEqualizer = false
    /// The seek of its player that has not played yet, if any.
    var pendingSeek: AudioOverlayPendingSeek?
    /// Bumped by every equalizer change, so a render still running belongs
    /// to the latest.
    var equalizerGeneration = 0
    var lastPlayerStatus: AVPlayer.Status?
    var lastItemStatus: AVPlayerItem.Status?
    var lastItemErrorDescription: String?

    init(
        player: AVPlayer,
        source: URL,
        videoStartSec: Double,
        videoEndSec: Double?,
        trackStartSec: Double,
        trackEndSec: Double?,
        speed: Double = 1,
        trackIndex: Int,
        baseVolume: Float = 1.0,
        fade: AudioOverlayFade = AudioOverlayFade(fadeInSec: 0, fadeOutSec: 0),
        volumeCurve: AudioOverlayVolumeCurve? = nil,
        equalizer: AudioEqualizer? = nil
    ) {
        self.player = player
        self.source = source
        self.videoStartSec = videoStartSec
        self.videoEndSec = videoEndSec
        self.trackStartSec = trackStartSec
        self.trackEndSec = trackEndSec
        self.speed = speed
        self.trackIndex = trackIndex
        self.baseVolume = baseVolume
        self.fade = fade
        self.volumeCurve = volumeCurve
        self.equalizer = equalizer
    }

    /// The same track, with its current volume and equalizer, on [player].
    func copy(player: AVPlayer) -> AudioOverlayEntry {
        AudioOverlayEntry(
            player: player,
            source: source,
            videoStartSec: videoStartSec,
            videoEndSec: videoEndSec,
            trackStartSec: trackStartSec,
            trackEndSec: trackEndSec,
            speed: speed,
            trackIndex: trackIndex,
            baseVolume: baseVolume,
            fade: fade,
            volumeCurve: volumeCurve,
            equalizer: equalizer
        )
    }

    /// Runs [action] on the main queue once [item] is ready to play.
    func whenItemIsReady(_ item: AVPlayerItem, _ action: @escaping () -> Void) {
        itemObservation = item.observe(\.status, options: [.initial, .new]) {
            [weak self] item, _ in
            guard item.status == .readyToPlay else { return }
            DispatchQueue.main.async {
                self?.itemObservation = nil
                action()
            }
        }
    }

    /// Where the track sits on the video, and the part of its file it plays.
    var window: AudioOverlayWindow {
        AudioOverlayWindow(
            videoStartSec: videoStartSec,
            videoEndSec: videoEndSec,
            trackStartSec: trackStartSec,
            trackEndSec: trackEndSec,
            speed: speed
        )
    }

    /// The position in the file that plays at `videoSec`.
    func audioSec(atVideoSec videoSec: Double) -> Double {
        window.audioSec(atVideoSec: videoSec)
    }

    /// How much of the file plays in `videoSec` of video.
    func fileSec(ofVideoSec videoSec: Double) -> Double { videoSec * speed }

    /// How long `fileSec` of the file takes to play, in video time.
    func videoSec(ofFileSec fileSec: Double) -> Double { fileSec / speed }
}
