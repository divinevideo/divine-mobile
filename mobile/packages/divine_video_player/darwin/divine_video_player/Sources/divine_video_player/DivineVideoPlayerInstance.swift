import AVFoundation
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif
#if os(iOS)
import Flutter
#elseif os(macOS)
import FlutterMacOS
#endif

/// Wraps a single AVQueuePlayer fed by an `AVMutableComposition` that
/// stitches multiple clips into a seamless timeline.
///
/// Communicates with Dart via per-player MethodChannel/EventChannel.
final class DivineVideoPlayerInstance: NSObject, FlutterStreamHandler, PlaybackDiagnosticResource {

    private var diagnosticDisposed = false
    private var diagnosticPendingLoads = 0
    /// Number of times `configureQueue(with:)` built or rebuilt the player queue.
    private(set) var debugQueueConfigurationCount = 0
    /// Number of prerolls `safePreroll(at:isRetry:)` asked for.
    private(set) var debugPrerollCount = 0
    var playbackDiagnosticState: PlaybackDiagnosticState {
        PlaybackDiagnosticState(
            disposed: diagnosticDisposed,
            hasPlayer: player != nil,
            isPlaying: (player?.rate ?? 0) != 0,
            hasTexture: textureOutput != nil,
            pendingLoads: diagnosticPendingLoads
        )
    }

    private let playerId: Int
    /// Identifies this player in diagnostic logs.
    ///
    /// Mirrors the Dart side's `_logTarget` so a `Player 665404 (feed[0])`
    /// line reads the same whichever half of the channel emitted it.
    private let logTarget: String
    private let methodChannel: FlutterMethodChannel
    private let eventChannel: FlutterEventChannel

    private var player: AVQueuePlayer?
    private var playerLooper: AVPlayerLooper?

    /// The range `AVPlayerLooper` repeats, when that is shorter than the item.
    ///
    /// The direct path plays an HLS asset untouched, so unlike the
    /// composition it cannot cut a clip end into a time range. Without this
    /// range the loop runs on to the end of the playlist.
    private var loopTimeRange: CMTimeRange?
    private var templateItem: AVPlayerItem?
    private var eventSink: FlutterEventSink?
    private var timeObserver: Any?
    private var currentItemObservation: NSKeyValueObservation?

    /// The edge-declick mix built for the loaded item — composition or direct —
    /// kept so it can be re-applied to every item `AVPlayerLooper` makes.
    ///
    /// The looper does not replay the template item — it builds its own copies,
    /// and a copy does not carry the template's `audioMix`. Setting it once at
    /// load time therefore declicks the first lap and no other, which is
    /// exactly the lap nobody is listening for.
    private var loopAudioMix: AVAudioMix?

    /// What [loopAudioMix] is rebuilt from; see `handleSetClipVolumes`.
    private var clipVolumeMixSource: ClipVolumeMixSource?
    private var seriesAnalysis: Task<Void, Never>?
    private var seriesFadeOuts = Set<Int>()

    /// The loaded clips' volumes, one per clip, above 1 when boosted.
    private var loadedClipVolumes: [Float] = []

    /// The loaded clips' equalizers, one per clip; nil plays a clip unchanged.
    private var loadedClipEqualizers: [AudioEqualizer?] = []

    /// The composition an equalized timeline's loop decodes; see
    /// [startClipAudioLoop].
    private var compositionLoopSource: ClipAudioLoop.Source?

    /// Whether [clipAudioLoop] plays each clip's volume itself, as a
    /// composition loop does, rather than leaving the single clip's to its
    /// node.
    private var clipAudioLoopShapesVolumes = false

    /// Set while a loop decode runs, so a change made meanwhile is applied
    /// once it lands rather than starting the decode over.
    private var clipAudioDecoding = false

    /// The level the loop plays at: Dart's volume, times the single clip's
    /// where the loop does not carry the clips' volumes itself.
    private var clipLoopVolume: Float {
        Float(volume) * (clipAudioLoopShapesVolumes ? 1 : (loadedClipVolumes.first ?? 1))
    }

    /// Each clip's volume and equalizer as the loop applies them: per clip on
    /// a composition loop, and only the equalizer on a single clip's, whose
    /// volume stays on its node.
    private func clipLoopShaping(shapesVolumes: Bool) -> ClipAudioShaping {
        if !shapesVolumes {
            return ClipAudioShaping(segments: [
                .init(start: -.infinity, volume: 1, equalizer: loadedClipEqualizers.first ?? nil)
            ])
        }
        return ClipAudioShaping(
            segments: clipOffsets.indices.map { index in
                .init(
                    start: clipOffsets[index],
                    volume: index < loadedClipVolumes.count ? loadedClipVolumes[index] : 1,
                    equalizer: index < loadedClipEqualizers.count
                        ? loadedClipEqualizers[index] : nil
                )
            }
        )
    }
    /// Bumped by `setClips` and `stop`, before awaited preparation can install.
    /// A call that resumes after a newer command must not install —
    /// publishing its mix earlier would let prewarm stamp that mix onto the
    /// item still looping — and answers CANCELLED, as on Android.
    private var setClipsGeneration = 0
    /// The load of the newest `setClips`. Cancelled when that load is dropped,
    /// so a video the viewer swiped past stops taking bandwidth from the next
    /// one and no longer holds this instance while a server stays silent.
    private var setClipsLoad: Task<Void, Never>?
    /// The [setClipsGeneration] of the clip installed now. A newer load or a
    /// stop leaves it behind.
    private var installedGeneration = 0

    /// The looping clip's audio, played outside the player once decoded; see
    /// [ClipAudioLoop]. The player is muted while it plays.
    private var clipAudioLoop: ClipAudioLoop?
    private var clipAudioGeneration = 0
    private var surfaceActive = true
    private let bufferProfile: PlayerBufferProfile
    private let clipAudioSyncClock = ClipAudioSyncClock()
    private var deferredClipAudioLoop = false
    private var clipAudioSyncTicks = 0
    private var clipAudioStartRetry: DispatchWorkItem?
    private var clipAudioTakeover: DispatchWorkItem?
    private var timeControlObservation: NSKeyValueObservation?
    private var waitingReasonObservation: NSKeyValueObservation?
    private var dataWait = DataWait()
    private var frozenPicture = FrozenPicture()

    /// The local file whose audio is decoded into the loop, with the stretch
    /// of it one lap plays: a local clip's own file, or the download
    /// [remoteClipLoader] kept of a streamed one. The series join check
    /// reads short ranges of the composition separately.
    private var clipLoopSource: ClipAudioLoop.Source?

    /// Where the first lap starts on the item when the clip was cut to its
    /// first frame (see [lapStartPastEmptyEdits]), otherwise nil.
    private var firstFrameStart: CMTime?

    /// How far past zero a load with no start position starts: one frame at
    /// 30 fps, past the black frame many feed videos open on (see
    /// `handleSetClips`).
    private static let leadingBlackFrameSkip = CMTime(value: 1, timescale: 30)

    /// Where a load with no start position starts on the loaded item.
    private var contentStart: CMTime { firstFrameStart ?? Self.leadingBlackFrameSkip }

    /// The longest empty edit ahead of the first frame that a looping clip is
    /// started past — the same bound Android applies.
    private static let maxLeadingEmptyEditSeconds = 0.1

    /// Streams a single remote clip to the player through a download it
    /// keeps; see [CachingAssetLoader].
    private var remoteClipLoader: CachingAssetLoader?
    private var playbackTelemetryGeneration = 0
    private var currentPlaybackPilotProvider: String?

    /// A player item and everything the instance holds for it once it is
    /// installed. Builders return this instead of writing the instance's
    /// fields, so a build that overlaps another cannot leave its state behind
    /// on an item it did not build.
    private struct BuiltItem {
        let item: AVPlayerItem
        let offsets: [Double]
        let durations: [Double]
        var displaySize: CGSize = .zero
        var loopTimeRange: CMTimeRange?
        var firstFrameStart: CMTime?
        var loopSource: ClipAudioLoop.Source?
        var streamedLoop: StreamedLoop?
        var volumeMixSource: ClipVolumeMixSource?
        var clipVolumes: [Float] = []
        var clipEqualizers: [AudioEqualizer?] = []
        /// The item's composition as a loop source, for a timeline that has
        /// to be played equalized; see [ClipAudioLoop].
        var compositionLoopSource: ClipAudioLoop.Source?
    }

    /// What the loaded item's audio mix is rebuilt from when
    /// `setClipVolumes` changes its clips' volumes without reloading it.
    private enum ClipVolumeMixSource {
        /// A composition: each clip a stretch of the timeline, its audio on
        /// the one of [tracks] that holds its format.
        case composition(tracks: [AVAssetTrack], scaledDurations: [CMTime])
    }

    /// A streamed clip's download, and the stretch of the file one lap plays
    /// once it is written out.
    private struct StreamedLoop {
        let loader: CachingAssetLoader
        let fileStart: CMTime
        let duration: CMTime
    }
    private var statusObservation: NSKeyValueObservation?
    private var looperStatusObservation: NSKeyValueObservation?
    private var bufferingObservation: NSKeyValueObservation?
    private var likelyToKeepUpObservation: NSKeyValueObservation?
    /// One-shot KVO that defers `preroll(atRate:)` until `player.status`
    /// is `.readyToPlay`; calling earlier throws `NSInvalidArgumentException`.
    private var pendingPrerollObservation: NSKeyValueObservation?
    private var prerollGeneration = 0
    private var setClipsTimeoutWorkItem: DispatchWorkItem?
    private var bufferingWatchdogWorkItem: DispatchWorkItem?
    private var bufferingStallReported = false

    private static let setClipsTimeoutMs = 10_000
    private static let bufferingStallMs = 8_000
    private static let maxCommonTrackEndTrimMs = 500.0
    private static let maxCommonTrackEndTrimRatio = 0.10
    /// Length of the fade applied to each outer edge of the composition.
    ///
    /// A loop restart cuts from the composition's last sample straight back to
    /// its first, and that cut has never been tied to a zero crossing — it
    /// comes from a trim or a recording length. Unless both edges happen to
    /// sit near silence the step is audible as a click.
    ///
    /// The length is set by AVFoundation, not by taste. A volume ramp shorter
    /// than about 25 ms is not honoured over its own time range: it is
    /// stretched to that floor, so it never reaches its end value where it was
    /// asked to. Rendering a composition through this mix and dividing by the
    /// same composition rendered without it gives the gain actually applied to
    /// the last sample — the one the loop joins:
    ///
    ///     fade 10 ms -> 0.6034      fade 25 ms -> 0.0037
    ///     fade 20 ms -> 0.2032      fade 30 ms -> 0.0008
    ///
    /// At 10 ms the join still carries 60% of full amplitude, which is the
    /// click this was meant to remove. The floor measured 24.8 ms at both
    /// 44.1 kHz and 48 kHz, so it is a duration rather than a block of frames;
    /// 30 ms clears it and is still short enough not to read as a level
    /// change. The Android player has no such floor — it fades decoded frames
    /// — and stays at 10 ms, where its fade doubles as its audio latency.
    private static let edgeDeclickFadeSeconds = 0.030
    /// Timescale the audio mix's ramps are laid out in.
    private static let audioMixTimescale: CMTimeScale = 600

    /// Half of [duration], in whole [audioMixTimescale] ticks, toward zero.
    ///
    /// Bounds a fade against the clip it has to fit inside twice, so the cap
    /// must never overstate the clip: a half that rounded up while the clip
    /// rounded down would put the two fades over each other, and AVFoundation
    /// rejects overlapping ramps with an Objective-C
    /// NSInvalidArgumentException, which is not a Swift `Error` and would
    /// abort the process.
    ///
    /// Converted explicitly rather than through `CMTimeMakeWithSeconds`, which
    /// today truncates but whose rounding *direction* CMTime.h does not
    /// specify — the header only says the result may be rounded. Taking the
    /// exact `CMTime` the composition was built from also skips the lossy
    /// round trip through `Double` seconds.
    private static func halfFadeTicks(_ duration: CMTime?) -> Int64 {
        guard let duration, duration.isNumeric, duration.value > 0 else { return 0 }
        return CMTimeConvertScale(
            duration,
            timescale: audioMixTimescale,
            method: .roundTowardZero
        ).value / 2
    }

    /// AVFoundation's asset-option key for per-asset HTTP request headers.
    ///
    /// Headers supplied under this key propagate to *every* HTTP request
    /// AVFoundation derives from the asset — the HLS master/variant playlists,
    /// the media segments, and AES key requests — so a single hash-bound
    /// viewer-auth token authenticates gated HLS playback end-to-end without an
    /// `AVAssetResourceLoaderDelegate`. The key is an established but
    /// historically undocumented `String`; AVFoundation exposes no typed symbol
    /// for it, hence the literal. (The Android player has no equivalent
    /// propagation and instead re-derives the token per request via
    /// `httpHeadersForRequest` / `blobHashFromUrl`.)
    private static let avURLAssetHTTPHeaderFieldsKey = "AVURLAssetHTTPHeaderFieldsKey"

    // MARK: - Texture rendering

    /// Non-nil when the player renders into a Flutter texture instead of
    /// a platform view.
    private(set) var textureOutput: VideoTextureOutput?

    /// Offsets of each clip on the global timeline (seconds).
    private var clipOffsets: [Double] = []
    /// Clip durations on the global timeline (seconds).
    private var clipDurations: [Double] = []
    private var clipCount: Int = 0
    private var totalDuration: Double = 0
    private var isLooping: Bool = false
    private var volume: Double = 1.0
    private var speed: Double = 1.0
    private var currentStatus: String = "idle"
    /// Whether playback is wanted while a non-looping item sits finished at
    /// its end, so the next seek starts it again.
    ///
    /// AVPlayer drops its rate when an item ends; ExoPlayer keeps
    /// `playWhenReady` and plays on as soon as a seek moves it off the end.
    /// Without this the editor's detached clips froze on iOS once they had
    /// run out: the composition looping round seeks them back to the start,
    /// and they stayed paused there.
    ///
    /// Read when that seek lands, not when it is sent, so a pause arriving in
    /// between still wins.
    private var playsWhenLeavingEnd = false
    /// Whether a pending looping restoration should play once its winning
    /// seek lands: playback was already wanted, or a later play/speed command
    /// requested it, and no pause, stop or replacement has cancelled it.
    ///
    /// Read when that seek lands, as [playsWhenLeavingEnd] is. The editor's
    /// detached clips send `setLooping` and `pause` back to back, and a
    /// resume decided when the rebuild began played them again after the
    /// pause (#9861).
    private var resumesAfterLoopingRebuild = false
    /// One owner for a seek's generation and target. Ordinary seeks retain
    /// their target too, so stale output recovery cannot redirect them.
    private struct PendingSeek {
        let generation: Int
        let target: CMTime
        let defersPlayback: Bool
    }
    private var pendingSeek: PendingSeek?
    private var defersPlaybackForSeek: Bool { pendingSeek?.defersPlayback == true }
    /// Set when a winning seek that should resume playback lands while the
    /// app is inactive, so the clip plays once it is active again.
    /// Separate from the resume [playbackLifecycle] keeps for a clip that was
    /// playing when the app went inactive: a pause cancels this, never that.
    private var resumesSeekOnForeground = false
    /// Bumped by every call that moves, replaces or releases the media, so a
    /// `seekTo` completion landing after one of them leaves playback alone.
    private var seekGeneration = 0
    private var errorMessage: String?
    private var errorCode: String?
    private var firstFrameRendered: Bool = false
    private var sourceEpoch: Int = 0
    private var videoWidth: Int = 0
    private var videoHeight: Int = 0
    /// While paused after an exact seek or composition swap, AVPlayer can settle
    /// one decoded frame behind the requested time during preroll/texture
    /// refresh, and priming the paused frame steps one frame ahead before it
    /// steps back (`nudgeOutputQueue`); each step lands later, and the time
    /// observer reports it. Keep reporting the requested timeline position
    /// until playback catches up or another seek replaces it, so Dart's
    /// timeline does not drift.
    private var reportedPositionOverrideMs: Int64?

    /// Audio overlay manager for synchronized audio tracks.
    private let audioOverlayManager = AudioOverlayManager()

    init(
        messenger: FlutterBinaryMessenger,
        playerId: Int,
        debugLabel: String? = nil,
        bufferProfile: PlayerBufferProfile = .full,
        requiresExplicitPlayback: Bool = DivineVideoPlayerInstance.requiresExplicitPlayback
    ) {
        self.bufferProfile = bufferProfile
        playbackLifecycle = PlaybackLifecycle(requiresExplicitPlayback: requiresExplicitPlayback)
        self.playerId = playerId
        logTarget = debugLabel.map { "Player \(playerId) (\($0))" }
            ?? "Player \(playerId)"

        methodChannel = FlutterMethodChannel(
            name: "divine_video_player/player_\(playerId)",
            binaryMessenger: messenger
        )
        eventChannel = FlutterEventChannel(
            name: "divine_video_player/player_\(playerId)/events",
            binaryMessenger: messenger
        )

        super.init()

        methodChannel.setMethodCallHandler { [weak self] call, result in
            self?.handle(call, result: result)
        }
        eventChannel.setStreamHandler(self)
        audioOverlayManager.onNeedsSync = { [weak self] in self?.syncAudioOverlays() }
    }

    /// Enables texture-based rendering for this player.
    ///
    /// Must be called before any clips are loaded. Returns the texture
    /// ID that Dart should pass to the `Texture` widget.
    func enableTextureOutput(registry: FlutterTextureRegistry) -> Int64 {
        let output = VideoTextureOutput(registry: registry) { [weak self] in
            guard let self, !self.firstFrameRendered else { return }
            self.firstFrameRendered = true
            self.sendStateUpdate()
        }
        // Recovery for compositor dead zones: if the 600 ms force window
        // delivers no frame, the seek landed on a time with no renderable
        // frame (e.g. exact boundary between composition segments). Retry
        // with a small tolerance to snap to the nearest decodable frame.
        //
        // A first frame that is only slow, as on a cold or streamed load,
        // runs the window out too, at the load's start. Tolerance before it
        // snaps back to the sync sample at zero, the black frame the load
        // starts past, so the retry never reaches back beyond that start.
        output.onSeekStuck = { [weak self] stuckTime in
            // As in `rebuildQueueForLoopingChange`: `AVPlayerItem` raises on
            // a seek to an invalid time rather than ignoring it.
            guard let self, stuckTime.isNumeric,
                let seekingPlayer = self.player, let seekingItem = seekingPlayer.currentItem,
                seekingItem.status != .failed
            else { return }
            // A recovery for an older position must not cancel a newer
            // pending seek or consume its end-resume intent.
            if let pending = self.pendingSeek,
                CMTimeCompare(pending.target, stuckTime) != 0 { return }
            let targetTime = self.pendingSeek?.target ?? stuckTime
            let generation = self.beginSeek(to: targetTime)
            let tolerance = CMTime(value: 1, timescale: 10)
            let pastContentStart = CMTimeMaximum(
                .zero,
                CMTimeSubtract(targetTime, self.contentStart)
            )
            seekingPlayer.seek(
                to: targetTime,
                toleranceBefore: CMTimeMinimum(tolerance, pastContentStart),
                toleranceAfter: tolerance
            ) { [weak self, weak seekingPlayer, weak seekingItem] finished in
                Self.onMain {
                    guard let self, !self.diagnosticDisposed else { return }
                    guard finished, self.seekGeneration == generation,
                        let seekingPlayer, self.player === seekingPlayer,
                        let seekingItem, seekingPlayer.currentItem === seekingItem
                    else {
                        self.releaseAbandonedPendingSeek(generation: generation)
                        return
                    }
                    let actualTime = seekingPlayer.currentTime()
                    self.textureOutput?.forceRefresh(for: actualTime, isRetry: true)
                    self.syncAudioOverlays()
                    self.resumeAfterCompletedSeek()
                    self.safePreroll(at: actualTime, isRetry: true)
                }
            }
        }
        output.onFrameDelivered = { [weak self] frameTime in
            self?.onTextureFrameDelivered(at: frameTime)
        }
        output.setClipOffsets(clipOffsets)
        textureOutput = output
        return output.textureId
    }

    // MARK: - MethodChannel handler

    private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "clearPlaybackTelemetry":
            playbackTelemetryGeneration += 1
            CachingAssetLoader.clearAllPlaybackTelemetry()
            result(nil)
        case "setClips":
            handleSetClips(call, result: result)
        case "setSurfaceActive":
            if let args = call.arguments as? [String: Any], let active = args["active"] as? Bool {
                surfaceActive = active
                if active && !isBackgrounded { textureOutput?.restoreForegroundFrameIfNeeded() }
            }
            result(nil)
        case "play":
            // Only ordinary iOS may queue a new start. Even a Mac editor
            // that allows autoplay must discard an inactive Play request.
            let allowDeferredStart =
                !Self.requiresExplicitPlayback && currentStatus != "completed"
            guard playbackLifecycle.requestPlay(
                applicationActive: applicationIsActive,
                allowDeferredStart: allowDeferredStart
            ) else {
                DivineVideoPlayerLog.shared.info(
                    allowDeferredStart
                        ? "\(logTarget): play deferred until the app is active again"
                        : "\(logTarget): play ignored while the app is inactive or in the background",
                    name: "DivineVideoPlayer.Lifecycle"
                )
                result(nil)
                return
            }
            // A finished item stays finished, as on Android: it plays again
            // from wherever the next seek puts it.
            if currentStatus == "completed" {
                playsWhenLeavingEnd = true
                result(nil)
                return
            }
            if currentStatus == "error" {
                result(nil)
                return
            }
            if defersPlaybackForSeek {
                resumesAfterLoopingRebuild = true
            } else {
                cancelPendingPreroll()
                player?.play()
                player?.rate = Float(speed)
                updateFeedDownloadDemand()
                audioOverlayManager.resume(audioOverlayClock)
            }
            result(nil)
        case "pause":
            playbackLifecycle.cancelPendingPlay()
            resumesSeekOnForeground = false
            playsWhenLeavingEnd = false
            resumesAfterLoopingRebuild = false
            player?.pause()
            syncAudioOverlays()
            result(nil)
        case "stop":
            handleStop(result: result)
        case "resetForReuse":
            handleResetForReuse(result: result)
        case "seekTo":
            handleSeekTo(call, result: result)
        case "setVolume":
            handleSetVolume(call, result: result)
        case "setClipVolumes":
            handleSetClipVolumes(call, result: result)
        case "setClipEqualizers":
            handleSetClipEqualizers(call, result: result)
        case "setPlaybackSpeed":
            handleSetPlaybackSpeed(call, result: result)
        case "setLooping":
            handleSetLooping(call, result: result)
        case "jumpToClip":
            handleJumpToClip(call, result: result)
        case "setAudioTracks":
            handleSetAudioTracks(call, result: result)
        case "removeAllAudioTracks":
            handleRemoveAllAudioTracks(result: result)
        case "setAudioTrackVolume":
            handleSetAudioTrackVolume(call, result: result)
        case "setAudioTrackEqualizer":
            let args = call.arguments as? [String: Any]
            if let index = args?["index"] as? Int {
                audioOverlayManager.setTrackEqualizer(
                    at: index, equalizer: AudioEqualizer.from(args?["equalizer"]))
            }
            result(nil)
        case "setFrameEffects":
            let args = call.arguments as? [String: Any]
            textureOutput?.setFrameEffects(args?["effects"] as? [[String: Any]] ?? [])
            result(nil)
        case "setFrameEffectsShownSize":
            let args = call.arguments as? [String: Any]
            if let width = (args?["width"] as? NSNumber)?.doubleValue,
                let height = (args?["height"] as? NSNumber)?.doubleValue,
                width.isFinite, height.isFinite
            {
                textureOutput?.setFrameEffectsShownSize(CGSize(width: width, height: height))
            } else {
                textureOutput?.setFrameEffectsShownSize(nil)
            }
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Clip composition

    /// Answers a `setClips` caller whose load was cancelled because the
    /// instance was disposed or its load superseded while suspended in an await.
    ///
    /// `DivineVideoPlayerController` swallows `CANCELLED`, so an awaiting
    /// caller is unblocked without surfacing an error — the same contract the
    /// Android instance uses. Never drop the result: `await setClips()` would
    /// stay pending for the life of the process.
    private func answerCancelledSetClips(
        _ result: @escaping FlutterResult,
        reason: String = "Disposed during setClips"
    ) {
        result(
            FlutterError(
                code: "CANCELLED",
                message: reason,
                details: nil
            )
        )
    }

    /// Whether the setClips call numbered [generation] was overtaken by a
    /// newer load or stop, or the instance disposed, while it awaited — and if so
    /// answers it, drops [built]'s download and reports true.
    private func abandonsSetClips(
        _ generation: Int,
        built: BuiltItem? = nil,
        result: @escaping FlutterResult
    ) -> Bool {
        if diagnosticDisposed {
            if built?.streamedLoop?.loader !== remoteClipLoader {
                built?.streamedLoop?.loader.cancel()
            }
            answerCancelledSetClips(result)
            return true
        }
        guard generation != setClipsGeneration else { return false }
        if built?.streamedLoop?.loader !== remoteClipLoader {
            built?.streamedLoop?.loader.cancel()
        }
        answerCancelledSetClips(result, reason: "Superseded by a newer playback command")
        return true
    }

    private func handleSetClips(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
            let clipsRaw = args["clips"] as? [[String: Any]]
        else {
            result(
                FlutterError(code: "INVALID_ARGS", message: "clips required", details: nil)
            )
            return
        }

        invalidatePendingSeek()
        playsWhenLeavingEnd = false
        resumesSeekOnForeground = false
        playbackLifecycle.forgetResume()
        armSetClipsTimeout()
        seriesAnalysis?.cancel()
        seriesAnalysis = nil
        setClipsGeneration += 1
        setClipsLoad?.cancel()
        let callGeneration = setClipsGeneration
        let callSourceEpoch = (args["sourceEpoch"] as? NSNumber)?.intValue ?? sourceEpoch
        let pilotProvider = clipsRaw.compactMap { clip in
            playbackPilotProvider(
                url: (clip["uri"] as? String).flatMap(URL.init(string:)),
                headers: clip["httpHeaders"] as? [String: String] ?? [:]
            )
        }.first
        releaseClipAudioLoop()
        clipLoopSource = nil

        // Build the player item asynchronously.
        setClipsLoad = Task { @MainActor [weak self] in
            guard let self else { return }
            self.diagnosticPendingLoads += 1
            defer { self.diagnosticPendingLoads -= 1 }
            do {
                // Only HLS plays straight from its asset; see
                // [soleDirectItemClip].
                let built: BuiltItem
                if let clip = Self.soleDirectItemClip(in: clipsRaw) {
                    built = try await self.makeDirectPlayerItem(from: clip)
                } else {
                    built = try await self.makeCompositionPlayerItem(from: clipsRaw)
                }
                // dispose() can run while the above await is suspended; a
                // disposed instance must never resurrect a player/observers.
                // A newer setClips may have started too, and owns the player
                // from here.
                // Installing it now would loop this item under the newer mix,
                // or replace a queue the newer call already owns.
                guard !self.abandonsSetClips(callGeneration, built: built, result: result) else {
                    return
                }
                // Commands on the outgoing media may have created a seek
                // while preparation awaited. Installation retires them too;
                // clearing only on entry would leave their playback gate live.
                self.invalidatePendingSeek()
                self.playsWhenLeavingEnd = false
                self.resumesSeekOnForeground = false
                self.playbackLifecycle.forgetResume()
                self.currentStatus = "idle"
                self.errorMessage = nil
                self.errorCode = nil
                let playerItem = built.item
                let offsets = built.offsets
                let durations = built.durations
                self.loopAudioMix = playerItem.audioMix
                self.seriesFadeOuts.removeAll()
                self.clipVolumeMixSource = built.volumeMixSource
                self.loadedClipVolumes = built.clipVolumes
                self.loadedClipEqualizers = built.clipEqualizers
                self.compositionLoopSource = built.compositionLoopSource
                self.loopTimeRange = built.loopTimeRange
                self.firstFrameStart = built.firstFrameStart
                self.clipLoopSource = built.loopSource
                // The previous item keeps its download until this one takes
                // over the player.
                if self.remoteClipLoader !== built.streamedLoop?.loader {
                    self.remoteClipLoader?.cancel()
                }
                self.remoteClipLoader = built.streamedLoop?.loader
                self.updateFeedDownloadDemand()
                self.clipOffsets = offsets
                self.textureOutput?.setClipOffsets(offsets)
                self.clipDurations = durations
                self.clipCount = offsets.count
                self.totalDuration = offsets.last.map { $0 + (durations.last ?? 0) } ?? 0
                self.firstFrameRendered = false
                self.sourceEpoch = callSourceEpoch
                if built.displaySize.isPositive {
                    self.videoWidth = Int(abs(built.displaySize.width))
                    self.videoHeight = Int(abs(built.displaySize.height))
                } else {
                    self.videoWidth = 0
                    self.videoHeight = 0
                }

                // Prevent pitch distortion when clips play at a speed other
                // than 1×. .timeDomain preserves pitch across the editor's
                // 0.25×–3× range at a fraction of .spectral's (phase vocoder)
                // CPU cost — the phase vocoder is a real-time hog that steals
                // cycles from video decode/render on weaker devices, showing up
                // as dropped or stuttering frames during sped-up preview.
                playerItem.audioTimePitchAlgorithm = .timeDomain
                self.bufferProfile.configure(playerItem)
                self.installedGeneration = callGeneration
                self.templateItem = playerItem
                // Whole published clips opt into common-track trimming. An
                // editor timeline has its own cuts and must keep them.
                if offsets.count > 1,
                    clipsRaw.allSatisfy({ ($0["trimToCommonTrackEnd"] as? Bool) == true }),
                    case let .composition(_, lengths) = built.volumeMixSource
                {
                    self.analyzeSeriesJoins(playerItem.asset, durations: lengths, generation: callGeneration)
                }
                self.currentPlaybackPilotProvider = pilotProvider

                let requestedStartPositionMs = (args["startPositionMs"] as? NSNumber)?.int64Value
                let startPositionMs = requestedStartPositionMs ?? 0
                // Many encoded videos in the feed have 1 black leading
                // frame at exactly time 0 — produced by the encoder
                // before the first real I-frame. Landing on that frame
                // is what causes the "black until play" bug for
                // preloaded items and the flash on loop restart.
                //
                // Diagnosed via composition.tracks segment.timeMapping
                // inspection (#3242): segment.target.start == 0 and
                // segment.source.start == 0, so this is encoder
                // pre-roll inside the source asset, NOT a Composition
                // gap. The fix is therefore a small forward seek when
                // no explicit start position was requested.
                //
                // 33ms ≈ 1 frame @ 30fps; videos in the feed are
                // ~29.9fps. The seek is exact: any tolerance before it
                // lets AVPlayer snap back to the sync sample at zero,
                // the black frame itself.
                //
                // Backend-side fix (proper solution): trim leading
                // black frames during transcoding. Tracked separately.
                //
                // A clip already cut to its first frame starts exactly there,
                // where every later lap starts too.
                let startTime: CMTime
                if startPositionMs > 0 {
                    startTime = CMTime(value: startPositionMs, timescale: 1000)
                } else {
                    startTime = self.contentStart
                }
                // A load with no requested start is pinned too: until its
                // seek lands the new item reads zero, and priming its paused
                // frame then steps it a frame on and back.
                self.reportedPositionOverrideMs = requestedStartPositionMs
                    ?? Int64(min(startTime.seconds, self.totalDuration).millisecondsClamped)

                let startSeekGeneration = self.beginSeek(to: startTime, defersPlayback: false)
                let seekingPlayer: AVQueuePlayer
                let seekingItem: AVPlayerItem?
                let startSeekFinished: Bool
                if let existing = self.player {
                    seekingPlayer = existing
                    self.configureQueue(with: playerItem)
                    seekingItem = existing.currentItem
                    startSeekFinished = await existing.seek(to: startTime, toleranceBefore: .zero, toleranceAfter: .zero)
                } else {
                    let newPlayer = AVQueuePlayer()
                    newPlayer.volume = Float(self.volume)
                    self.player = newPlayer
                    self.textureOutput?.attachPlayer(newPlayer)
                    self.addTimeObserver()
                    self.observeTimeControl()
                    self.observeCurrentItem()
                    seekingPlayer = newPlayer
                    self.configureQueue(with: playerItem)
                    seekingItem = newPlayer.currentItem
                    startSeekFinished = await newPlayer.seek(to: startTime, toleranceBefore: .zero, toleranceAfter: .zero)
                }
                guard !self.abandonsSetClips(callGeneration, result: result) else { return }

                // A command issued during the awaited start seek owns its
                // own record; this load must not clear that newer owner.
                if self.pendingSeek?.generation == startSeekGeneration {
                    self.pendingSeek = nil
                }

                // A newer seek may already have finished and cleared its
                // record. Its generation still owns the frame, not this start.
                if startSeekFinished, self.seekGeneration == startSeekGeneration,
                    self.player === seekingPlayer, let seekingItem,
                    seekingPlayer.currentItem === seekingItem {
                    self.textureOutput?.forceRefresh(for: startTime)
                    // Not for a looping feed clip: played right after its
                    // preroll, a clip of about a second can freeze on its last
                    // picture at the first loop.
                    if !self.isLooping || self.bufferProfile != .feed {
                        self.safePreroll(at: startTime)
                    }
                }

                if self.player === seekingPlayer,
                    self.player?.currentItem?.status != .failed,
                    self.playerLooper?.status != .failed,
                    self.currentStatus != "error",
                    self.currentStatus != "completed" {
                    self.currentStatus = "ready"
                    self.playsWhenLeavingEnd = false
                    self.errorMessage = nil
                    self.errorCode = nil
                }
                self.clearSetClipsTimeout()
                self.startClipAudioLoop()
                // After the direct start: a download already complete answers
                // at once, and starting twice would decode twice.
                if let streamedLoop = built.streamedLoop {
                    self.decodeWhenDownloaded(streamedLoop)
                }
                DivineVideoPlayerLog.shared.info(
                    "Player \(self.playerId) ready: \(self.clipCount) clip(s), "
                        + "totalMs=\(Int(self.totalDuration * 1000))",
                    name: "DivineVideoPlayer.Load"
                )
                self.sendStateUpdate()
                result(nil)
            } catch {
                // A newer setClips already owns the player. Reporting this
                // load's failure would mark that video errored and clear its
                // timeout.
                guard !self.abandonsSetClips(callGeneration, result: result) else { return }
                // Construction can fail before installation sets the epoch.
                // The error belongs to the requested source.
                self.sourceEpoch = callSourceEpoch
                self.currentStatus = "error"
                let errorCode = self.errorCode(for: error as NSError)
                let description = self.playbackFailureDescription(
                    error, provider: pilotProvider, code: errorCode
                )
                self.errorMessage = description
                self.errorCode = errorCode
                self.clearSetClipsTimeout()
                self.clearBufferingWatchdog(resetReported: true)
                let message =
                    "Player \(self.playerId) composition failed: "
                    + description
                if self.errorCode == "media_processing" {
                    DivineVideoPlayerLog.shared.warning(
                        message,
                        name: "DivineVideoPlayer.Load"
                    )
                } else {
                    DivineVideoPlayerLog.shared.error(
                        message,
                        name: "DivineVideoPlayer.Load"
                    )
                }
                self.sendStateUpdate()
                result(
                    FlutterError(
                        code: "COMPOSITION_ERROR",
                        message: description,
                        details: ["errorCode": errorCode]
                    )
                )
            }
        }
    }

    /// The single clip of [clipsRaw] the direct-item path can represent
    /// exactly, otherwise nil.
    ///
    /// Only HLS qualifies: an HLS `AVURLAsset` exposes **no** tracks —
    /// `loadTracks` returns an empty array — so a composition built from one
    /// always ends in [CompositionError.noPlayableVideoTracks]. Every
    /// app-constructed HLS URL ends in .m3u8, so the path extension admits one
    /// without a load.
    ///
    /// Local files took this path too, because `AVPlayerLooper` was thought to
    /// close the seam over an asset but not over a composition of it. On an
    /// iPhone 12 Pro it was the other way round: played from the asset, a
    /// cached feed clip held its last frame a median 25 ms too long and
    /// skipped the next lap's first frame at 53 of 58 seams; through the
    /// composition, 8 ms and 2 of 38. An iPad Air (M4) joined both cleanly.
    ///
    /// An `AVPlayerItem` carries the whole asset from zero at its own speed,
    /// so a non-zero `startMs` or an off-speed clip has no exact
    /// representation here.
    private static func soleDirectItemClip(
        in clipsRaw: [[String: Any]]
    ) -> [String: Any]? {
        guard clipsRaw.count == 1, let clip = clipsRaw.first,
            let uri = clip["uri"] as? String,
            URL(string: uri)?.pathExtension.lowercased() == "m3u8",
            (clip["startMs"] as? NSNumber)?.int64Value ?? 0 == 0,
            (clip["volume"] as? NSNumber)?.doubleValue ?? 1.0 == 1.0,
            (clip["playbackSpeed"] as? NSNumber)?.doubleValue ?? 1.0 == 1.0
        else { return nil }
        return clip
    }

    /// Builds a player item straight from an HLS asset, bypassing the
    /// composition.
    ///
    /// The asset has no tracks to trim or fade, so a clip end can only bound
    /// it: as `forwardPlaybackEndTime`, which ends playback, and as the
    /// looper's range, the only one honoured when it wraps.
    /// `trimToCommonTrackEnd` cannot be honoured, so the clip plays to the
    /// playlist's end, as it does on Android (#8897).
    private func makeDirectPlayerItem(
        from clipMap: [String: Any]
    ) async throws -> BuiltItem {
        guard let uri = clipMap["uri"] as? String else {
            throw CompositionError.noPlayableVideoTracks
        }
        // A bare file path is not a URL with a scheme, and URL(string:) turns
        // one into something AVURLAsset cannot load.
        let url: URL
        if uri.hasPrefix("/") {
            url = URL(fileURLWithPath: uri)
        } else if let parsed = URL(string: uri) {
            url = parsed
        } else {
            throw CompositionError.noPlayableVideoTracks
        }
        let httpHeaders = clipMap["httpHeaders"] as? [String: String]
        let assetOptions: [String: Any]? = httpHeaders.map {
            [Self.avURLAssetHTTPHeaderFieldsKey: PlaybackNetworkObservation.withoutCorrelation($0)]
        }
        let asset = AVURLAsset(url: url, options: assetOptions)
        let assetDuration = try await Self.load(from: asset) { try await asset.load(.duration) }

        // soleDirectItemClip guarantees startMs == 0, so the item's timeline is
        // [0, endTime] and the reported duration is endTime itself.
        let endTime = Self.clampedEndTime(
            requestedEndMs: clipMap["endMs"] as? NSNumber,
            assetDuration: assetDuration
        )
        guard endTime.isNumeric, endTime.seconds > 0 else {
            throw CompositionError.noPlayableVideoTracks
        }

        let playerItem = AVPlayerItem(asset: asset)
        var built = BuiltItem(item: playerItem, offsets: [0], durations: [endTime.seconds])
        // The direct path only takes a clip at its original volume.
        built.clipVolumes = [1]
        built.clipEqualizers = [AudioEqualizer.from(clipMap["equalizer"])]
        // forwardPlaybackEndTime and the looper describe the same boundary two
        // ways, and both are needed: the looper honours only its own range
        // when it wraps, while a player that is not looping — or stops looping
        // later — has only forwardPlaybackEndTime to end the item where Dart
        // was told it ends.
        if CMTimeCompare(endTime, assetDuration) < 0 {
            playerItem.forwardPlaybackEndTime = endTime
            built.loopTimeRange = CMTimeRange(start: .zero, end: endTime)
        }
        return built
    }

    /// Builds a player item backed by an AVMutableComposition of every clip.
    private func makeCompositionPlayerItem(
        from clipsRaw: [[String: Any]]
    ) async throws -> BuiltItem {
        let build = try await buildComposition(from: clipsRaw)
        do {
            return try makeCompositionPlayerItem(from: build)
        } catch {
            build.loader?.cancel()
            throw error
        }
    }

    private func makeCompositionPlayerItem(from build: BuiltComposition) throws -> BuiltItem {
        let composition = build.composition
        let videoComposition = build.videoComposition
        let audioMix = build.audioMix
        let playerItem = AVPlayerItem(asset: composition)
        // Validate BEFORE assigning. -[AVPlayerItem setVideoComposition:]
        // throws an Objective-C NSInvalidArgumentException on an invalid
        // composition (zero render size or zero/invalid frame duration).
        // That exception is not a Swift Error, so the enclosing do/catch
        // can't catch it and the process aborts (SIGABRT). Rejecting the
        // bad values here surfaces the failure as a FlutterError instead.
        let resolvedDisplaySize = videoComposition?.renderSize ?? composition.naturalSize
        guard resolvedDisplaySize.isPositive else {
            throw CompositionError.invalidRenderSize
        }
        if let videoComposition {
            let frameDuration = videoComposition.frameDuration
            guard frameDuration.isNumeric, frameDuration.seconds > 0 else {
                throw CompositionError.invalidFrameDuration
            }
            playerItem.videoComposition = videoComposition
        }
        if let audioMix { playerItem.audioMix = audioMix }
        var built = BuiltItem(
            item: playerItem,
            offsets: build.offsets,
            durations: build.durations,
            displaySize: resolvedDisplaySize
        )
        built.volumeMixSource = build.volumeMixSource
        built.clipVolumes = build.clipVolumes
        built.clipEqualizers = build.clipEqualizers
        built.compositionLoopSource = ClipAudioLoop.Source(
            composition: composition,
            duration: composition.duration
        )
        // A first clip cut past its empty edit shows a frame at zero.
        if CMTimeCompare(build.firstClipFileStart, .zero) > 0 { built.firstFrameStart = .zero }
        if let loopFile = build.loopFile {
            built.loopSource = ClipAudioLoop.Source(
                url: loopFile,
                fileStart: build.firstClipFileStart,
                duration: composition.duration,
                itemStart: .zero
            )
        }
        if let loader = build.loader {
            built.streamedLoop = StreamedLoop(
                loader: loader,
                fileStart: build.firstClipFileStart,
                duration: composition.duration
            )
        }
        return built
    }

    /// Hands the loop the file [streamedLoop]'s download is written to, once
    /// it is complete — at once if it already is.
    private func decodeWhenDownloaded(_ streamedLoop: StreamedLoop) {
        // Not the struct itself: it holds the loader, which holds this.
        let fileStart = streamedLoop.fileStart
        let duration = streamedLoop.duration
        streamedLoop.loader.onDownloaded = { [weak self, weak loader = streamedLoop.loader] fileURL in
            guard let self, let loader, loader === self.remoteClipLoader else { return }
            self.clipLoopSource = ClipAudioLoop.Source(
                url: fileURL,
                fileStart: fileStart,
                duration: duration,
                itemStart: .zero
            )
            if self.clipAudioLoop == nil { self.startClipAudioLoop() }
        }
    }

    /// Runs [operation], which loads properties of [asset], until the task is
    /// cancelled.
    ///
    /// `AVAsset.load` ignores the cancellation of its task: it waits on until
    /// the server answers or the request times out. Ending the [loader]'s
    /// download, or the asset's own loading without one, makes it throw.
    private static func load<Value>(
        from asset: AVURLAsset,
        through loader: CachingAssetLoader? = nil,
        _ operation: () async throws -> Value
    ) async throws -> Value {
        try await withTaskCancellationHandler {
            try Task.checkCancellation()
            return try await operation()
        } onCancel: {
            if let loader { loader.cancel() } else { asset.cancelLoading() }
        }
    }

    /// Clamps a requested end time to the media that exists in the asset.
    ///
    /// `insertTimeRange` silently inserts only existing media, so an end past the
    /// source would otherwise leave reported duration longer than playback. The
    /// feed relies on this because it caps clips before knowing the source length.
    private static func clampedEndTime(
        requestedEndMs: NSNumber?,
        assetDuration: CMTime
    ) -> CMTime {
        guard let requestedEndMs else { return assetDuration }
        let requestedEnd = CMTime(value: requestedEndMs.int64Value, timescale: 1000)
        return (assetDuration.isNumeric && CMTimeCompare(requestedEnd, assetDuration) > 0)
            ? assetDuration
            : requestedEnd
    }

    /// A composition, and what the item built from it needs besides.
    private struct BuiltComposition {
        let composition: AVMutableComposition
        let videoComposition: AVVideoComposition?
        let offsets: [Double]
        let durations: [Double]
        let audioMix: AVMutableAudioMix?
        /// What [audioMix] is rebuilt from for new clip volumes.
        let volumeMixSource: ClipVolumeMixSource?
        let clipVolumes: [Float]
        let clipEqualizers: [AudioEqualizer?]
        /// Where in its file the first clip starts.
        let firstClipFileStart: CMTime
        /// The download a single streamed looping clip loads through.
        let loader: CachingAssetLoader?
        /// The file of a single whole local clip, which its sound loop is
        /// decoded from as a streamed clip's is from its finished download.
        let loopFile: URL?
    }

    /// Builds an AVMutableComposition that stitches all clips into a
    /// single continuous timeline.
    private func buildComposition(
        from clipsRaw: [[String: Any]]
    ) async throws -> BuiltComposition {
        let telemetryGeneration = playbackTelemetryGeneration
        var loader: CachingAssetLoader?
        var loopFile: URL?
        var built = false
        // A build that fails drops its download; one that succeeds hands it on.
        defer { if !built { loader?.cancel() } }
        let composition = AVMutableComposition()
        guard
            let videoTrack = composition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )
        else {
            throw CompositionError.cannotCreateTrack
        }
        let audioTracks = CompositionAudioTracks(composition: composition)

        var insertTime = CMTime.zero
        var offsets: [Double] = []
        var durations: [Double] = []
        // The same durations the composition is actually built from, kept as
        // CMTime. Seconds are lossy here: the audio mix's last ramp has to end
        // exactly where the composition ends, and a round trip through Double
        // moves that edge by up to one tick of the mix's timescale.
        var scaledDurations: [CMTime] = []
        var videoComposition: AVMutableVideoComposition?
        var layerInstruction: AVMutableVideoCompositionLayerInstruction?
        var clipVolumes: [Float] = []
        var clipEqualizers: [AudioEqualizer?] = []
        var firstClipFileStart = CMTime.zero

        for clipMap in clipsRaw {
            guard let uri = clipMap["uri"] as? String else {
                DivineVideoPlayerLog.shared.warning(
                    "\(logTarget) skipped a clip: missing uri",
                    name: "DivineVideoPlayer.Load"
                )
                continue
            }
            let startMs = (clipMap["startMs"] as? NSNumber)?.int64Value ?? 0
            let endMs = clipMap["endMs"] as? NSNumber
            let clipVol = (clipMap["volume"] as? NSNumber)?.floatValue ?? 1.0
            let clipSpeed = (clipMap["playbackSpeed"] as? NSNumber)?.doubleValue ?? 1.0
            let rawHeaders = clipMap["httpHeaders"] as? [String: String] ?? [:]
            let httpHeaders = telemetryGeneration == playbackTelemetryGeneration
                ? rawHeaders : PlaybackNetworkObservation.withoutCorrelation(rawHeaders)
            let trimToCommonTrackEnd =
                (clipMap["trimToCommonTrackEnd"] as? NSNumber)?.boolValue ?? false

            let url: URL
            if uri.hasPrefix("/") {
                url = URL(fileURLWithPath: uri)
            } else if let parsed = URL(string: uri) {
                url = parsed
            } else {
                DivineVideoPlayerLog.shared.warning(
                    "\(logTarget) skipped a clip: unparseable uri",
                    name: "DivineVideoPlayer.Load"
                )
                continue
            }

            let pilotProvider = playbackPilotProvider(url: url, headers: httpHeaders)
            let assetOptions: [String: Any] = [Self.avURLAssetHTTPHeaderFieldsKey: PlaybackNetworkObservation.withoutCorrelation(httpHeaders)]
            let asset: AVURLAsset
            // A single streamed clip loads through a download the player
            // keeps, so its audio can be decoded into the loop without
            // fetching the file a second time. Only a clip the loop can stand
            // in for — whole, at full volume and normal speed, not HLS — and
            // only on a surface that loops a finished clip, which is what
            // trimToCommonTrackEnd declares. isLooping cannot tell: most
            // callers turn looping on only once the clip has loaded.
            if clipsRaw.count == 1, startMs == 0, clipVol == 1.0, clipSpeed == 1.0,
                trimToCommonTrackEnd,
                url.pathExtension.lowercased() != "m3u8",
                let clipLoader = CachingAssetLoader(remoteURL: url, headers: httpHeaders, wantsCompleteFile: bufferProfile != .feed, onPlaybackNetwork: { [weak self] sample in
                    DispatchQueue.main.async(execute: DispatchWorkItem { [weak self] in self?.eventSink?(sample) })
                })
            {
                loader = clipLoader
                asset = clipLoader.asset
            } else {
                asset = AVURLAsset(url: url, options: assetOptions)
            }
            if clipsRaw.count == 1, startMs == 0, clipVol == 1.0, clipSpeed == 1.0,
                url.isFileURL
            {
                loopFile = url
            }

            let assetDuration: CMTime
            let allTracks: [AVAssetTrack]
            do {
                (assetDuration, allTracks) = try await Self.load(from: asset, through: loader) {
                    try await asset.load(.duration, .tracks)
                }
            } catch {
                if let preserved = loader?.preservedHTTPFailure(for: error as NSError) {
                    throw preserved
                }
                throw error
            }
            let assetVideoTracks = allTracks.filter { $0.mediaType == .video }
            let assetAudioTracks = allTracks.filter { $0.mediaType == .audio }

            guard let sourceVideoTrack = assetVideoTracks.first else {
                DivineVideoPlayerLog.shared.warning(
                    "\(logTarget) skipped a clip: no video track",
                    name: "DivineVideoPlayer.Load"
                )
                continue
            }
            let sourceAudioTrack = assetAudioTracks.first
            let needsCommonTrackEndCheck = trimToCommonTrackEnd && sourceAudioTrack != nil

            // Load these concurrently: a clip then waits for the slowest one,
            // not for each in turn.
            async let videoShapeLoad = sourceVideoTrack.load(.naturalSize, .preferredTransform)
            async let lapStartLoad: CMTime = (trimToCommonTrackEnd && startMs == 0)
                ? Self.lapStartPastEmptyEdits(video: sourceVideoTrack, audio: sourceAudioTrack)
                : CMTime(value: startMs, timescale: 1000)
            async let videoRangeLoad: Result<CMTimeRange, Error>? = needsCommonTrackEndCheck
                ? Self.loadTrackTimeRange(sourceVideoTrack)
                : nil
            async let audioRangeLoad: Result<CMTimeRange, Error>? = needsCommonTrackEndCheck
                ? Self.loadTrackTimeRange(sourceAudioTrack!)
                : nil
            async let audioFormatLoad: AudioFormat? = sourceAudioTrack != nil
                ? AudioFormat.of(sourceAudioTrack!)
                : nil

            let (naturalSize, transform) = try await videoShapeLoad
            let displaySize = naturalSize.applying(transform).absoluteSize
            guard displaySize.isPositive else {
                DivineVideoPlayerLog.shared.warning(
                    "\(logTarget) skipped a clip: non-positive display size",
                    name: "DivineVideoPlayer.Load"
                )
                continue
            }
            let standardizedTransform = transform.standardized(for: naturalSize)

            var startTime = CMTime(value: startMs, timescale: 1000)
            // A looping clip starts past the empty edits that open its
            // tracks. Only one that starts at zero, as on Android: an
            // explicit start is the caller's own cut.
            if trimToCommonTrackEnd, startMs == 0 {
                startTime = await lapStartLoad
            }
            var endTime = Self.clampedEndTime(
                requestedEndMs: endMs,
                assetDuration: assetDuration
            )
            // The asset duration is the *longest* track, so ending there leaves
            // a stretch where the shorter track has already run out — silence,
            // or a frozen frame. On a looping player that stretch is the seam.
            // Clamping may only ever shorten: an earlier explicit trim wins.
            if needsCommonTrackEndCheck {
                do {
                    if let videoRangeResult = await videoRangeLoad,
                        let audioRangeResult = await audioRangeLoad
                    {
                        let videoRange = try videoRangeResult.get()
                        let audioRange = try audioRangeResult.get()
                        if let commonEnd = boundedCommonTrackEnd(
                            startTime: startTime,
                            requestedEnd: endTime,
                            videoEnd: videoRange.end,
                            audioEnd: audioRange.end
                        ) {
                            endTime = CMTimeMinimum(endTime, commonEnd)
                        }
                    }
                } catch {
                    DivineVideoPlayerLog.shared.warning(
                        "\(logTarget) could not read track durations: "
                            + playbackFailureDescription(error, provider: pilotProvider),
                        name: "DivineVideoPlayer.Load"
                    )
                }
            }
            let timeRange = CMTimeRange(start: startTime, end: endTime)
            let clipDuration = CMTimeSubtract(endTime, startTime)
            guard CMTimeCompare(clipDuration, .zero) > 0 else {
                DivineVideoPlayerLog.shared.warning(
                    "\(logTarget) skipped a clip: non-positive duration",
                    name: "DivineVideoPlayer.Load"
                )
                continue
            }

            if offsets.isEmpty {
                composition.naturalSize = displaySize
                videoTrack.preferredTransform = transform
                if !standardizedTransform.isEffectivelyIdentity {
                    let instruction = AVMutableVideoCompositionLayerInstruction(
                        assetTrack: videoTrack
                    )
                    let mutableVideoComposition = AVMutableVideoComposition()
                    mutableVideoComposition.renderSize = displaySize
                    mutableVideoComposition.sourceTrackIDForFrameTiming = videoTrack.trackID
                    // iOS 16+ deprecates the synchronous minFrameDuration
                    // accessor — it returns an undefined value for an un-loaded
                    // track property — so load it asynchronously like the
                    // sibling track properties above. Even once loaded it can be
                    // valid-but-zero on assets without frame-timing metadata, and
                    // setVideoComposition rejects a zero/non-numeric frameDuration,
                    // so guard and fall back to 30fps.
                    let minFrameDuration = try await sourceVideoTrack.load(
                        .minFrameDuration
                    )
                    if minFrameDuration.isNumeric, minFrameDuration.seconds > 0 {
                        mutableVideoComposition.frameDuration = minFrameDuration
                    } else {
                        mutableVideoComposition.frameDuration = CMTime(value: 1, timescale: 30)
                    }
                    layerInstruction = instruction
                    videoComposition = mutableVideoComposition
                }
            }
            layerInstruction?.setTransform(standardizedTransform, at: insertTime)

            try videoTrack.insertTimeRange(timeRange, of: sourceVideoTrack, at: insertTime)

            if let sourceAudioTrack {
                let format = await audioFormatLoad
                try audioTracks.track(for: format)?.insertTimeRange(
                    timeRange,
                    of: sourceAudioTrack,
                    at: insertTime
                )
            }

            // Scale the just-inserted segment to achieve per-clip playback speed.
            // A speed of 2.0 halves the presentation duration; 0.5 doubles it.
            let scaledDuration: CMTime
            if clipSpeed != 1.0, clipSpeed > 0 {
                let scaledSeconds = CMTimeGetSeconds(clipDuration) / clipSpeed
                let candidate = CMTime(seconds: scaledSeconds, preferredTimescale: 600)
                // A pathological playbackSpeed can round the scaled duration to
                // zero or overflow it to a non-numeric CMTime. Like
                // setVideoComposition:, scaleTimeRange throws an uncatchable
                // Objective-C NSInvalidArgumentException on such a duration, so
                // fall back to the unscaled clip rather than abort the process.
                if candidate.isNumeric, candidate.seconds > 0 {
                    scaledDuration = candidate
                    let insertedRange = CMTimeRange(start: insertTime, duration: clipDuration)
                    composition.scaleTimeRange(insertedRange, toDuration: candidate)
                } else {
                    scaledDuration = clipDuration
                }
            } else {
                scaledDuration = clipDuration
            }

            if offsets.isEmpty { firstClipFileStart = startTime }
            offsets.append(CMTimeGetSeconds(insertTime))
            durations.append(CMTimeGetSeconds(scaledDuration))
            scaledDurations.append(scaledDuration)
            clipVolumes.append(clipVol)
            clipEqualizers.append(AudioEqualizer.from(clipMap["equalizer"]))
            insertTime = CMTimeAdd(insertTime, scaledDuration)
        }

        guard !offsets.isEmpty else {
            throw CompositionError.noPlayableVideoTracks
        }
        if let videoComposition, let layerInstruction {
            let instruction = AVMutableVideoCompositionInstruction()
            instruction.timeRange = CMTimeRange(start: .zero, duration: insertTime)
            instruction.layerInstructions = [layerInstruction]
            videoComposition.instructions = [instruction]
        }

        // Build an AVAudioMix that applies per-clip volume using time ranges on
        // the composition's audio tracks. AVQueuePlayer.volume multiplies on
        // top automatically, so 0.0 here = muted for that clip regardless of the
        // global volume.
        //
        // The video's two outer edges also fade, because AVPlayerLooper joins
        // them directly on every loop restart (#6468). Interior cuts stay
        // flat unless analyzeSeriesJoins finds a hard stop into silence.
        //
        // The fade is folded into the gain it starts and ends at rather than
        // layered over it. Ramps may not overlap: AVFoundation rejects a ramp
        // that crosses an existing one with an Objective-C
        // NSInvalidArgumentException, which is not a Swift Error and would
        // abort the process. Folding also keeps a muted video silent.
        var audioMix: AVMutableAudioMix?
        if !audioTracks.tracks.isEmpty {
            audioMix = Self.clipVolumeMix(
                tracks: audioTracks.tracks,
                scaledDurations: scaledDurations,
                clipVolumes: clipVolumes
            )
        }

        built = true
        return BuiltComposition(
            composition: composition,
            videoComposition: videoComposition,
            offsets: offsets,
            durations: durations,
            audioMix: audioMix,
            volumeMixSource: audioTracks.tracks.isEmpty
                ? nil
                : .composition(tracks: audioTracks.tracks, scaledDurations: scaledDurations),
            clipVolumes: clipVolumes,
            clipEqualizers: clipEqualizers,
            firstClipFileStart: firstClipFileStart,
            loader: loader,
            loopFile: loopFile
        )
    }

    /// The mix that plays each clip of a composition at its volume, with the
    /// edge fades of a loop join, on each of [tracks]. Every track gets the
    /// whole timeline's ramps: a ramp over a stretch a track has no audio in
    /// changes nothing.
    private static func clipVolumeMix(
        tracks: [AVAssetTrack],
        scaledDurations: [CMTime],
        clipVolumes: [Float],
        seriesFadeOuts: Set<Int> = []
    ) -> AVMutableAudioMix {
        let mix = AVMutableAudioMix()
        mix.inputParameters = tracks.map {
            clipVolumeParameters(
                track: $0,
                scaledDurations: scaledDurations,
                clipVolumes: clipVolumes,
                seriesFadeOuts: seriesFadeOuts
            )
        }
        return mix
    }

    /// Each clip's volume, over the stretch of [track] it occupies, with the
    /// edge fades of a loop join.
    private static func clipVolumeParameters(
        track: AVAssetTrack,
        scaledDurations: [CMTime],
        clipVolumes: [Float],
        seriesFadeOuts: Set<Int>
    ) -> AVMutableAudioMixInputParameters {
        let params = AVMutableAudioMixInputParameters(track: track)
        // Each edge is capped by the clip it sits in, and only by that
        // clip. Capping both by a single minimum would let one short clip
        // at either end shorten the fade at the *other* end too — and
        // below the ~25 ms floor described on [edgeDeclickFadeSeconds] a
        // ramp is stretched and never reaches zero, so the edge that did
        // not need shortening would silently stop declicking.
        //
        // [halfFadeTicks] rounds toward zero, so each cap can only ever
        // understate its clip — a fade that fits twice in the truncated
        // length fits twice in the real one. Each cap is half its own
        // clip, so on a single clip the two fades still cannot meet, and
        // on several they sit in different clips entirely.
        let maxFadeTicks =
            Int64((Self.edgeDeclickFadeSeconds * Double(Self.audioMixTimescale)).rounded())
        let fadeInTicks = min(maxFadeTicks, Self.halfFadeTicks(scaledDurations.first))
        let fadeOutTicks = min(maxFadeTicks, Self.halfFadeTicks(scaledDurations.last))
        let fadeIn = CMTime(value: fadeInTicks, timescale: Self.audioMixTimescale)
        let fadeOut = CMTime(value: fadeOutTicks, timescale: Self.audioMixTimescale)
        let lastIndex = scaledDurations.count - 1
        var t = CMTime.zero
        for (i, clipDuration) in scaledDurations.enumerated() {
            // Exactly the duration the composition was built from, so the
            // last clip's end is the composition's end and the fade out
            // reaches zero on the sample the loop actually joins.
            let clipEnd = CMTimeAdd(t, clipDuration)
            let vol = clipVolumes[i]
            var flatStart = t
            var flatEnd = clipEnd
            if i == 0, fadeInTicks > 0 {
                flatStart = CMTimeAdd(t, fadeIn)
                params.setVolumeRamp(
                    fromStartVolume: 0,
                    toEndVolume: vol,
                    timeRange: CMTimeRange(start: t, end: flatStart)
                )
            }
            // Leave room for the decoder to go silent up to 2 ms early.
            // Skip short clips where a full ramp would overlap the fade in.
            let seriesEnd = clipEnd - CMTime(value: 2, timescale: 1000)
            let seriesStart = seriesEnd - CMTime(value: maxFadeTicks, timescale: Self.audioMixTimescale)
            let fadeSeries = seriesFadeOuts.contains(i) && seriesStart >= flatStart
            if fadeSeries {
                flatEnd = seriesStart
            } else if i == lastIndex, fadeOutTicks > 0 {
                flatEnd = CMTimeSubtract(clipEnd, fadeOut)
            }
            if CMTimeCompare(flatEnd, flatStart) > 0 {
                params.setVolumeRamp(
                    fromStartVolume: vol,
                    toEndVolume: vol,
                    timeRange: CMTimeRange(start: flatStart, end: flatEnd)
                )
            }
            if fadeSeries {
                params.setVolumeRamp(
                    fromStartVolume: vol,
                    toEndVolume: 0,
                    timeRange: CMTimeRange(start: flatEnd, end: seriesEnd)
                )
            } else if i == lastIndex, fadeOutTicks > 0,
                CMTimeCompare(flatEnd, flatStart) >= 0
            {
                params.setVolumeRamp(
                    fromStartVolume: vol,
                    toEndVolume: 0,
                    timeRange: CMTimeRange(start: flatEnd, end: clipEnd)
                )
            }
            t = clipEnd
        }
        return params
    }

    /// The mix for [source] with its clips at [volumes]; see
    /// `handleSetClipVolumes`.
    private static func clipVolumeMix(
        from source: ClipVolumeMixSource,
        volumes: [Float],
        seriesFadeOuts: Set<Int>
    ) -> AVAudioMix {
        switch source {
        case let .composition(tracks, scaledDurations):
            return clipVolumeMix(
                tracks: tracks,
                scaledDurations: scaledDurations,
                clipVolumes: volumes,
                seriesFadeOuts: seriesFadeOuts
            )
        }
    }

    // MARK: - Seek

    private func handleSeekTo(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
            let positionMs = args["positionMs"] as? Int
        else {
            result(nil)
            return
        }
        let targetPositionMs = Int64(positionMs)
        let time = CMTime(value: targetPositionMs, timescale: 1000)
        // Seeking off the end leaves it, as ExoPlayer leaves STATE_ENDED.
        if currentStatus == "completed" { currentStatus = "ready" }
        let generation = beginSeek(to: time)
        // A failed item never completes a seek: answer now instead of leaving
        // the call, and the block AVPlayer would hold for it, pending.
        guard let seekingPlayer = player, let seekingItem = seekingPlayer.currentItem,
            seekingItem.status != .failed
        else {
            invalidatePendingSeek()
            result(nil)
            return
        }
        reportedPositionOverrideMs = targetPositionMs
        // Weak, so a seek that never completes cannot keep the player alive
        // after `dispose()`.
        seekingPlayer.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero) {
            [weak self, weak seekingPlayer, weak seekingItem] finished in
            Self.onMain {
                guard let self, !self.diagnosticDisposed else {
                    result(nil)
                    return
                }
                guard finished, self.seekGeneration == generation,
                    let seekingPlayer, self.player === seekingPlayer,
                    let seekingItem, seekingPlayer.currentItem === seekingItem
                else {
                    self.releaseAbandonedPendingSeek(generation: generation)
                    result(nil)
                    return
                }
                self.textureOutput?.forceRefresh(for: time)
                self.syncAudioOverlays()
                // Pause may arrive while AVPlayer is seeking. Keep the end intent
                // live until the latest successful seek consumes it.
                self.resumeAfterCompletedSeek()
                // The loop's sound runs on its own clock; the seek only moved
                // the picture.
                self.realignClipAudioLoop(force: true)
                // Preroll primes the output pipeline at the new position;
                // without it a paused player near a clip boundary keeps
                // returning the pre-seek buffer until play() is pressed.
                self.safePreroll(at: time)
                result(nil)
            }
        }
    }

    private static func onMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }

    private func releaseAbandonedPendingSeek(generation: Int) {
        guard pendingSeek?.generation == generation else { return }
        pendingSeek = nil
        resumesAfterLoopingRebuild = false
        playsWhenLeavingEnd = false
    }

    private func cancelPendingPreroll() {
        prerollGeneration += 1
        pendingPrerollObservation?.invalidate()
        pendingPrerollObservation = nil
        player?.cancelPendingPrerolls()
    }

    /// A newer seek inherits a loop restoration's deferred-playback contract.
    /// A media installation explicitly starts a fresh, non-deferred contract.
    private func beginSeek(to target: CMTime, defersPlayback: Bool? = nil) -> Int {
        cancelPendingPreroll()
        let defers = defersPlayback ?? (pendingSeek?.defersPlayback ?? false)
        seekGeneration += 1
        pendingSeek = PendingSeek(
            generation: seekGeneration, target: target, defersPlayback: defers
        )
        return seekGeneration
    }

    private func invalidatePendingSeek() {
        cancelPendingPreroll()
        seekGeneration += 1
        pendingSeek = nil
        resumesAfterLoopingRebuild = false
        playsWhenLeavingEnd = false
    }

    /// Only a current, successfully completed seek may consume playback
    /// intent. A superseding seek inherits it; pause/stop/replacement cancel it.
    private func resumeAfterCompletedSeek() {
        guard pendingSeek?.generation == seekGeneration else { return }
        pendingSeek = nil
        if currentStatus == "completed" { currentStatus = "ready" }
        let shouldResume = playsWhenLeavingEnd || resumesAfterLoopingRebuild
        playsWhenLeavingEnd = false
        resumesAfterLoopingRebuild = false
        guard shouldResume else { return }
        if isBackgrounded {
            resumesSeekOnForeground = true
        } else if mayPlay {
            player?.play()
            player?.rate = Float(speed)
            syncAudioOverlays()
        }
    }

    // MARK: - Volume / Speed / Looping

    private func handleSetVolume(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
            let vol = args["volume"] as? Double
        else {
            result(nil)
            return
        }
        volume = vol
        player?.volume = Float(vol)
        if clipAudioTakeover != nil { finishClipAudioTakeover() }
        clipAudioLoop?.volume = clipLoopVolume
        result(nil)
    }

    /// Never delay startup for the optional audio reads. Rebuild once
    /// with the latest volumes, including every copy queued by the looper.
    private func analyzeSeriesJoins(_ asset: AVAsset, durations: [CMTime], generation: Int) {
        seriesAnalysis = Task { @MainActor [weak self] in
            let fades = await SeriesAudioJoins.fadeOuts(in: asset, durations: durations)
            guard let self, !Task.isCancelled, self.setClipsGeneration == generation,
                !self.diagnosticDisposed, !fades.isEmpty
            else { return }
            self.seriesFadeOuts = fades
            self.refreshClipVolumeMix()
        }
    }

    private func refreshClipVolumeMix() {
        guard let source = clipVolumeMixSource else { return }
        let mix = Self.clipVolumeMix(
            from: source, volumes: loadedClipVolumes, seriesFadeOuts: seriesFadeOuts
        )
        loopAudioMix = mix
        templateItem?.audioMix = mix
        player?.currentItem?.audioMix = mix
        prewarmLoopingOutputs()
    }

    /// Replaces the loaded clips' volumes without reloading them, so a volume
    /// control can be followed while it is dragged: the item's mix is rebuilt
    /// with the new volumes and handed to every copy the looper plays. A list
    /// that does not match the loaded clips belongs to another composition
    /// and is ignored.
    private func handleSetClipVolumes(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        defer { result(nil) }
        guard let args = call.arguments as? [String: Any],
            let raw = args["volumes"] as? [NSNumber],
            raw.count == loadedClipVolumes.count
        else { return }
        let volumes = raw.map { max($0.floatValue, 0) }
        guard volumes != loadedClipVolumes else { return }
        loadedClipVolumes = volumes
        refreshClipVolumeMix()
        if clipAudioTakeover != nil { finishClipAudioTakeover() }
        clipAudioLoop?.volume = clipLoopVolume
        if clipAudioLoopShapesVolumes { reshapeClipAudioLoop() }
    }

    /// Replaces the loaded clips' equalizers without reloading them, so an
    /// equalizer control can be followed while it is dragged. A list that
    /// does not match the loaded clips belongs to another composition and is
    /// ignored.
    ///
    /// The equalized sound comes from [clipAudioLoop]: a running loop is
    /// shaped anew, and a timeline that gains its first equalizer starts one.
    private func handleSetClipEqualizers(
        _ call: FlutterMethodCall, result: @escaping FlutterResult
    ) {
        defer { result(nil) }
        guard let args = call.arguments as? [String: Any],
            let raw = args["equalizers"] as? [Any],
            raw.count == clipCount
        else { return }
        let equalizers = raw.map { AudioEqualizer.from($0) }
        guard equalizers != loadedClipEqualizers else { return }
        loadedClipEqualizers = equalizers
        if clipAudioLoop != nil {
            reshapeClipAudioLoop()
        } else if !clipAudioDecoding {
            startClipAudioLoop()
        }
    }

    private func handleSetPlaybackSpeed(_ call: FlutterMethodCall, result: @escaping FlutterResult)
    {
        guard let args = call.arguments as? [String: Any],
            let spd = args["speed"] as? Double
        else {
            result(nil)
            return
        }
        speed = spd
        if spd == 0 {
            playbackLifecycle.cancelPendingPlay()
            playsWhenLeavingEnd = false
            resumesSeekOnForeground = false
        }
        if defersPlaybackForSeek {
            if spd == 0 {
                resumesAfterLoopingRebuild = false
            } else if !playbackLifecycle.requiresExplicitPlayback && mayPlay {
                resumesAfterLoopingRebuild = true
            }
        } else if spd == 0 {
            player?.rate = 0
            audioOverlayManager.setSpeed(spd)
        } else {
            // Setting AVPlayer.rate starts a paused player too, so explicit-Play
            // hosts only apply a live rate change while already playing.
            let mayApplyRate =
                mayPlay
                && (!playbackLifecycle.requiresExplicitPlayback
                    || (player?.rate ?? 0) > 0)
            if mayApplyRate {
                cancelPendingPreroll()
                player?.rate = Float(spd)
            }
            audioOverlayManager.setSpeed(spd)
        }
        // The loop plays the recording at its own rate and has no stretcher
        // to follow a speed change with, so an off-speed player keeps its
        // own sound.
        if spd == 1.0 {
            if clipAudioLoop == nil { startClipAudioLoop() }
        } else {
            releaseClipAudioLoop()
        }
        result(nil)
    }

    private func handleSetLooping(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
            let loop = args["looping"] as? Bool
        else {
            result(nil)
            return
        }
        isLooping = loop
        rebuildQueueForLoopingChange()
        if loop {
            if clipAudioLoop == nil { startClipAudioLoop() }
        } else {
            releaseClipAudioLoop()
        }
        result(nil)
    }

    private func handleJumpToClip(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
            let index = args["index"] as? Int,
            index >= 0, index < clipOffsets.count
        else {
            result(nil)
            return
        }
        playsWhenLeavingEnd = false
        resumesSeekOnForeground = false
        if currentStatus == "completed" { currentStatus = "ready" }
        let targetPositionMs = Int64((clipOffsets[index] * 1000).rounded())
        let targetTime = CMTime(seconds: clipOffsets[index], preferredTimescale: 600)
        let generation = beginSeek(to: targetTime)
        guard let seekingPlayer = player, let seekingItem = seekingPlayer.currentItem,
            seekingItem.status != .failed
        else {
            invalidatePendingSeek()
            result(nil)
            return
        }
        reportedPositionOverrideMs = targetPositionMs
        seekingPlayer.seek(to: targetTime, toleranceBefore: .zero, toleranceAfter: .zero) {
            [weak self, weak seekingPlayer, weak seekingItem] finished in
            Self.onMain {
                guard let self, !self.diagnosticDisposed else {
                    result(nil)
                    return
                }
                guard finished, self.seekGeneration == generation,
                    let seekingPlayer, self.player === seekingPlayer,
                    let seekingItem, seekingPlayer.currentItem === seekingItem
                else {
                    self.releaseAbandonedPendingSeek(generation: generation)
                    result(nil)
                    return
                }
                self.textureOutput?.forceRefresh(for: targetTime)
                self.syncAudioOverlays()
                self.resumeAfterCompletedSeek()
                // As after handleSeekTo: the loop's sound runs on its own clock.
                self.realignClipAudioLoop(force: true)
                // Same stuck-frame guard as handleSeekTo: a paused player
                // landing on a clip boundary keeps returning the pre-seek
                // buffer until preroll primes the output pipeline.
                self.safePreroll(at: targetTime)
                result(nil)
            }
        }
    }

    // MARK: - Stop

    private func handleResetForReuse(result: @escaping FlutterResult) {
        clearMedia()
        textureOutput?.resetForReuse()
        videoWidth = 0
        videoHeight = 0
        result(nil)
    }

    private func handleStop(result: @escaping FlutterResult) {
        clearMedia()
        sendStateUpdate()
        result(nil)
    }

    /// Retire the clip while keeping the player, texture and channels alive.
    private func clearMedia() {
        seriesAnalysis?.cancel()
        seriesAnalysis = nil
        seriesFadeOuts.removeAll()
        setClipsGeneration += 1
        setClipsLoad?.cancel()
        playbackLifecycle.forgetResume()
        resumesSeekOnForeground = false
        invalidatePendingSeek()
        audioOverlayManager.pauseAndDeactivateAll()
        clearSetClipsTimeout()
        clearBufferingWatchdog(resetReported: true)
        // Pause and clear media so the surface goes blank.
        player?.pause()
        playsWhenLeavingEnd = false
        releaseClipAudioLoop()
        clipLoopSource = nil
        remoteClipLoader?.cancel()
        remoteClipLoader = nil
        looperStatusObservation?.invalidate()
        looperStatusObservation = nil
        playerLooper = nil
        templateItem = nil
        clipVolumeMixSource = nil
        loadedClipVolumes = []
        loadedClipEqualizers = []
        compositionLoopSource = nil
        player?.removeAllItems()
        currentPlaybackPilotProvider = nil
        clipOffsets = []
        clipDurations = []
        clipCount = 0
        totalDuration = 0
        firstFrameRendered = false
        reportedPositionOverrideMs = nil
        currentStatus = "idle"
        errorMessage = nil  // clear stale error so sendStateUpdate never emits
                            // status="error" after media has been released.
        errorCode = nil
    }

    // MARK: - Audio overlay tracks

    private func handleSetAudioTracks(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
            let tracksRaw = args["tracks"] as? [[String: Any]]
        else {
            result(
                FlutterError(code: "INVALID_ARGS", message: "tracks list required", details: nil))
            return
        }
        audioOverlayManager.setTracks(from: tracksRaw)
        DivineVideoPlayerLog.shared.info(
            "\(logTarget) set \(tracksRaw.count) audio overlay track(s)",
            name: "DivineVideoPlayer.Audio"
        )
        syncAudioOverlays()
        result(nil)
    }

    private func handleRemoveAllAudioTracks(result: @escaping FlutterResult) {
        audioOverlayManager.disposeAll()
        result(nil)
    }

    private func handleSetAudioTrackVolume(
        _ call: FlutterMethodCall, result: @escaping FlutterResult
    ) {
        guard let args = call.arguments as? [String: Any],
            let index = args["index"] as? Int,
            let vol = args["volume"] as? Double
        else {
            result(nil)
            return
        }
        audioOverlayManager.setTrackVolume(at: index, volume: Float(vol))
        result(nil)
    }

    /// Syncs audio overlays to the current global video position.
    private func syncAudioOverlays() {
        guard player != nil else { return }
        audioOverlayManager.update(audioOverlayClock)
    }

    /// The player's clock, for the audio overlays to follow.
    private var audioOverlayClock: AudioOverlayClock {
        let position = player?.currentTime() ?? .zero
        let positionSec = position.isNumeric ? max(position.seconds, 0) : 0
        var clock = AudioOverlayClock(
            videoSec: positionSec, isPlaying: (player?.rate ?? 0) > 0, speed: speed)
        if isLooping, totalDuration > 0 {
            clock.lap = loopTimeRange.map { $0.start.seconds..<$0.end.seconds } ?? 0..<totalDuration
        }
        // The rate is what was asked for; the timebase stands still until the
        // picture moves, and while the player waits for data.
        if let timebase = player?.currentItem?.timebase, CMTimebaseGetRate(timebase) > 0 {
            let host = CMSyncConvertTime(position, from: timebase, to: CMClockGetHostTimeClock())
            if host.isNumeric { clock.hostSec = host.seconds }
        }
        return clock
    }

    // MARK: - Observers

    private func addTimeObserver() {
        guard let player else { return }
        let interval = CMTime(seconds: 0.2, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: interval,
            queue: .main
        ) { [weak self] _ in
            self?.syncAudioOverlays()
            self?.sendStateUpdate()
        }
    }

    // MARK: - Loop audio

    /// Decodes the audio into a loop that replaces the player's own sound,
    /// when there is one to decode and it can follow the player at normal
    /// speed: a single looping local clip, played through its equalizer, or a
    /// looping timeline that has an equalizer to play at all.
    ///
    /// An equalized timeline cannot be played by the player itself: an audio
    /// mix only equalizes through a processing tap, and `AVPlayerLooper`
    /// stalls with one on every item. Its loop decodes the whole composition
    /// and plays each clip's volume and equalizer itself.
    ///
    /// A lap longer than [LoopPcm.maxLoopSeconds] keeps the player's sound,
    /// which plays without the equalizer — of a single clip or a timeline —
    /// until it is trimmed shorter.
    private func startClipAudioLoop() {
        releaseClipAudioLoop()
        let generation = clipAudioGeneration
        guard isLooping, speed == 1.0 else { return }
        if bufferProfile == .feed && (isBackgrounded || player?.timeControlStatus != .playing) {
            deferredClipAudioLoop = true
            return
        }
        let source: ClipAudioLoop.Source
        let shapesVolumes: Bool
        if clipCount == 1, let file = clipLoopSource {
            source = file
            shapesVolumes = false
        } else if let composition = compositionLoopSource,
            loadedClipEqualizers.contains(where: { $0 != nil })
        {
            source = composition
            shapesVolumes = true
        } else {
            return
        }
        guard source.duration.seconds <= LoopPcm.maxLoopSeconds else {
            DivineVideoPlayerLog.shared.debug(
                "Player \(playerId) leaves the sound of a \(source.duration.seconds) s lap "
                    + "with AVPlayer: longer than a loop is built for",
                name: "DivineVideoPlayer.AudioLoop"
            )
            return
        }
        clipAudioDecoding = true
        let shaping = clipLoopShaping(shapesVolumes: shapesVolumes)
        // make is nonisolated, so the decode runs off the main actor.
        Task { @MainActor [weak self] in
            let loop = await ClipAudioLoop.make(source: source, shaping: shaping)
            guard let self, generation == self.clipAudioGeneration,
                !self.diagnosticDisposed
            else {
                loop?.release()
                return
            }
            // Cleared on a failed decode too, so the next equalizer change
            // tries again rather than waiting for a decode that is over.
            self.clipAudioDecoding = false
            guard let loop else { return }
            self.clipAudioLoopShapesVolumes = shapesVolumes
            self.adoptClipAudioLoop(loop)
            // Volumes or equalizers changed while it decoded.
            self.reshapeClipAudioLoop()
        }
    }

    /// Hands [clipAudioLoop] the clips' current volumes and equalizers.
    private func reshapeClipAudioLoop() {
        guard let loop = clipAudioLoop else { return }
        loop.reshape(clipLoopShaping(shapesVolumes: clipAudioLoopShapesVolumes)) {
            [weak self] in self?.player?.currentItem
        }
    }

    /// Hands the sound from the player to [loop].
    ///
    /// A player that is not playing switches at once. A playing one — a
    /// streamed clip whose download completes during its first lap — starts
    /// the loop silent and in step, and the two cross over once it is heard:
    /// two copies of the same sound a few milliseconds apart, so the crossing
    /// is not heard, and there is no seam mid-lap to be heard either.
    private func adoptClipAudioLoop(_ loop: ClipAudioLoop) {
        clipAudioLoop = loop
        loop.onStoppedByConfigurationChange = { [weak self, weak loop] in
            guard let self, let loop, loop === self.clipAudioLoop else { return }
            DivineVideoPlayerLog.shared.info(
                "Player \(self.playerId) loop audio stopped by an output change; placing it again",
                name: "DivineVideoPlayer.AudioLoop"
            )
            self.realignClipAudioLoop()
        }
        DivineVideoPlayerLog.shared.info(
            "Player \(playerId) loops its audio outside AVPlayer: \(loop.seamDescription)",
            name: "DivineVideoPlayer.AudioLoop"
        )
        if player?.timeControlStatus == .playing {
            loop.volume = 0
            realignClipAudioLoop()
            crossClipAudioOver(to: loop, step: 0)
        } else {
            loop.volume = clipLoopVolume
            player?.isMuted = true
            realignClipAudioLoop()
        }
        clipAudioSyncTicks = 0
        updateClipAudioSync()
    }

    private func updateClipAudioSync() {
        clipAudioSyncClock.update(
            status: player?.timeControlStatus, hasLoop: clipAudioLoop != nil, backgrounded: isBackgrounded
        ) { [weak self] in self?.checkClipAudioLoop() }
    }

    /// Starts the loop against the picture while the player plays, and stops
    /// it otherwise — keyed to the player's actual state, so its own pauses
    /// (a buffering stall, backgrounding) stop the sound as well.
    ///
    /// A loop already playing is left alone unless [force]d by a seek: the
    /// queue player reports `.playing` again every time `AVPlayerLooper`
    /// moves on to its next item, and placing the loop again there stopped
    /// the sound at every seam while the new item's clock was still stopped.
    private func realignClipAudioLoop(attempt: Int = 0, force: Bool = false) {
        clipAudioStartRetry?.cancel()
        clipAudioStartRetry = nil
        guard let loop = clipAudioLoop else { return }
        guard player?.timeControlStatus == .playing, let item = player?.currentItem else {
            if clipAudioTakeover != nil { finishClipAudioTakeover() }
            loop.pause()
            return
        }
        if force {
            loop.pause()
        } else if loop.isRunning {
            return
        }
        clipAudioDriftChecks = 0
        if loop.start(alignedTo: item) || attempt >= Self.clipAudioStartAttempts { return }
        // The player says it plays before its clock moves; try again once it
        // does.
        let retry = DispatchWorkItem { [weak self] in
            self?.realignClipAudioLoop(attempt: attempt + 1)
        }
        clipAudioStartRetry = retry
        DispatchQueue.main.asyncAfter(
            deadline: .now() + Self.clipAudioStartRetryInterval,
            execute: retry
        )
    }

    /// Measures the loop against the picture and places it again when the
    /// two have separated.
    ///
    /// The usual cause is the picture holding at the seam: `AVPlayerLooper`
    /// starts its next item a little after the last one ends — ~10 ms on an
    /// iPad Air (M4) for some clips, ~200 ms for others, whatever the clip's
    /// sound does meanwhile — while the loop runs on without a gap. An output
    /// route change, or the host clock drifting from the audio hardware's,
    /// separates them too.
    private func checkClipAudioLoop() {
        guard let loop = clipAudioLoop, player?.timeControlStatus == .playing,
            let item = player?.currentItem
        else { return }
        guard let offset = loop.offset(from: item) else { return }
        let offsetMs = Int((offset * 1000).rounded())
        clipAudioSyncTicks += 1
        if clipAudioSyncTicks % Self.clipAudioSyncLogEvery == 1 {
            DivineVideoPlayerLog.shared.info(
                "Player \(playerId) loop audio \(offsetMs) ms from the picture",
                name: "DivineVideoPlayer.AudioLoop"
            )
        }
        guard abs(offset) > Self.clipAudioReplaceThreshold else {
            clipAudioDriftChecks = 0
            return
        }
        // One reading is not enough: a single late render time reads as
        // drift that is not there.
        clipAudioDriftChecks += 1
        guard clipAudioDriftChecks >= Self.clipAudioDriftChecksToReplace else { return }
        clipAudioDriftChecks = 0
        if loop.start(alignedTo: item) {
            DivineVideoPlayerLog.shared.info(
                "Player \(playerId) loop audio \(offsetMs) ms off the picture; placed it again",
                name: "DivineVideoPlayer.AudioLoop"
            )
        }
    }

    /// Moves the sound from the player to [loop] over
    /// [clipAudioTakeoverSteps], starting when the loop is first heard.
    private func crossClipAudioOver(to loop: ClipAudioLoop, step: Int) {
        guard loop === clipAudioLoop else { return }
        // The player's clip volume is in its mix; the loop carries its own.
        let progress = Float(step) / Float(Self.clipAudioTakeoverSteps)
        loop.volume = clipLoopVolume * progress
        player?.volume = Float(volume) * (1 - progress)
        if step >= Self.clipAudioTakeoverSteps {
            finishClipAudioTakeover()
            return
        }
        let next = DispatchWorkItem { [weak self] in
            self?.crossClipAudioOver(to: loop, step: step + 1)
        }
        clipAudioTakeover = next
        let delay = step == 0 ? loop.startToHeardSeconds : Self.clipAudioTakeoverStepInterval
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: next)
    }

    /// Completes a takeover at once: the loop has the sound at full level
    /// and the player is muted. Also the way out when playback pauses or the
    /// volume changes mid-takeover, so the two never sound together.
    private func finishClipAudioTakeover() {
        clipAudioTakeover?.cancel()
        clipAudioTakeover = nil
        guard let loop = clipAudioLoop else { return }
        loop.volume = clipLoopVolume
        player?.isMuted = true
        player?.volume = Float(volume)
    }

    /// Gives the sound back to the player, and drops any decode still
    /// running.
    private func releaseClipAudioLoop() {
        deferredClipAudioLoop = false
        clipAudioGeneration += 1
        clipAudioDecoding = false
        clipAudioLoopShapesVolumes = false
        clipAudioSyncClock.stop()
        clipAudioStartRetry?.cancel()
        clipAudioStartRetry = nil
        clipAudioTakeover?.cancel()
        clipAudioTakeover = nil
        guard let loop = clipAudioLoop else { return }
        loop.release()
        clipAudioLoop = nil
        player?.isMuted = false
        player?.volume = Float(volume)
    }

    private func updateFeedDownloadDemand() {
        if bufferProfile == .feed {
            let activePlayback = player?.timeControlStatus == .playing
                || player?.timeControlStatus == .waitingToPlayAtSpecifiedRate
                || (player?.rate ?? 0) > 0
            remoteClipLoader?.setWantsCompleteFile(!isBackgrounded && activePlayback)
        }
    }

    private func observeTimeControl() {
        timeControlObservation?.invalidate()
        timeControlObservation = player?.observe(\.timeControlStatus, options: [.new]) {
            [weak self] _, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                if self.player?.timeControlStatus == .playing {
                    self.textureOutput?.playbackDidStart()
                    // A sound close ahead is cued as soon as the clock runs.
                    self.syncAudioOverlays()
                    if self.deferredClipAudioLoop && !self.isBackgrounded { self.startClipAudioLoop() }
                }
                self.realignClipAudioLoop()
                self.updateClipAudioSync()
                self.updateFeedDownloadDemand()
                // The time observer is silent while a wait holds the clock.
                self.sendStateUpdate()
            }
        }
        // A start-up wait turns from evaluating the buffer to waiting for data
        // without a time-control change.
        waitingReasonObservation?.invalidate()
        waitingReasonObservation = player?.observe(\.reasonForWaitingToPlay, options: [.new]) {
            [weak self] _, _ in
            DispatchQueue.main.async { self?.sendStateUpdate() }
        }
    }

    private var clipAudioDriftChecks = 0
    private static let clipAudioSyncLogEvery = 20
    private static let clipAudioDriftChecksToReplace = 2
    private static let clipAudioReplaceThreshold = 0.030
    private static let clipAudioStartRetryInterval: TimeInterval = 0.01
    private static let clipAudioStartAttempts = 100
    private static let clipAudioTakeoverSteps = 6
    private static let clipAudioTakeoverStepInterval: TimeInterval = 0.01

    private func configureQueue(with item: AVPlayerItem) {
        guard let player else { return }
        debugQueueConfigurationCount += 1
        cancelPendingPreroll()
        looperStatusObservation?.invalidate()
        looperStatusObservation = nil
        playerLooper = nil
        player.removeAllItems()
        // Without a looper, advancing past the only item drops it: every later
        // seek fails and play() starts nothing, so it pauses there instead and
        // a seek can bring it back. A looper needs advance to reach its next
        // lap, and on iOS it does not switch a paused player over itself — the
        // composition then stops at its end. Set on every rebuild, since a
        // released looper leaves its own value behind.
        player.actionAtItemEnd = isLooping ? .advance : .pause
        if isLooping {
            let looper: AVPlayerLooper
            if let range = loopTimeRange {
                looper = AVPlayerLooper(
                    player: player,
                    templateItem: item,
                    timeRange: range
                )
            } else {
                looper = AVPlayerLooper(player: player, templateItem: item)
            }
            playerLooper = looper
            observeLooperStatus(for: looper)
        } else {
            player.insert(item, after: nil)
        }
        prewarmLoopingOutputs()
        attachCurrentItemOutputs()
    }

    private func rebuildQueueForLoopingChange() {
        guard let player, let item = templateItem else { return }
        // An in-flight seek off the end already owns playback intent. An
        // ended item with no pending seek keeps its existing paused behavior.
        if pendingSeek == nil { playsWhenLeavingEnd = false }
        // `currentTime()` answers an invalid time whenever the queue has no
        // current item — an item still loading, or a queue already drained by
        // an earlier rebuild. `AVPlayerItem` raises `NSInvalidArgumentException`
        // on a seek to one rather than ignoring it, so restarting from the
        // beginning is the only safe resume position.
        let playerTime = pendingSeek?.target ?? player.currentTime()
        let resumeTime = playerTime.isNumeric ? playerTime : .zero
        let generation = beginSeek(to: resumeTime, defersPlayback: true)
        resumesAfterLoopingRebuild = resumesAfterLoopingRebuild || player.rate > 0
        // A replacement inherits the queue's rate and can finish before the
        // restoration seek is even sent if preparing its outputs holds main.
        player.pause()
        audioOverlayManager.pauseAndDeactivateAll()
        configureQueue(with: item)
        guard let seekingItem = player.currentItem,
            seekingItem.status != .failed,
            playerLooper?.status != .failed
        else {
            // No seek can own this gate. Do not hold future transport commands
            // indefinitely if queue setup leaves no current item or a failed item.
            invalidatePendingSeek()
            return
        }
        if currentStatus != "error" { currentStatus = "ready" }
        player.seek(to: resumeTime, toleranceBefore: .zero, toleranceAfter: .zero) {
            [weak self, weak player, weak seekingItem] finished in
            Self.onMain {
                guard let self, !self.diagnosticDisposed else { return }
                guard finished, self.seekGeneration == generation,
                    let player, self.player === player,
                    let seekingItem, player.currentItem === seekingItem
                else {
                    self.releaseAbandonedPendingSeek(generation: generation)
                    return
                }
                self.textureOutput?.forceRefresh(for: resumeTime)
                self.syncAudioOverlays()
                self.resumeAfterCompletedSeek()
            }
        }
    }

    /// Where a looping clip's laps start: past the empty edit that opens
    /// [video] or [audio], whichever ends later; zero when neither has one.
    ///
    /// Every Divine derivative opens its video track with a 21–23 ms empty
    /// edit, and some open the audio track with one of a few milliseconds.
    /// `AVPlayerLooper` does not join an item that starts with either to the
    /// next one gaplessly: each lap started ~200 ms late on an iPad Air (M4)
    /// and ~330–400 ms late on macOS and the simulator, the last frame held
    /// all that time, and a composition cut from zero held it ~55 ms. Started
    /// past both, every lap joined on time.
    private static func lapStartPastEmptyEdits(
        video: AVAssetTrack,
        audio: AVAssetTrack?
    ) async -> CMTime {
        async let videoStart = leadingEmptyEditEnd(of: video)
        guard let audio else { return await videoStart }
        async let audioStart = leadingEmptyEditEnd(of: audio)
        return await CMTimeMaximum(videoStart, audioStart)
    }

    /// Where [track]'s media starts, when an empty edit of at most
    /// [maxLeadingEmptyEditSeconds] holds it back; zero otherwise.
    private static func leadingEmptyEditEnd(of track: AVAssetTrack) async -> CMTime {
        guard let segments = try? await track.load(.segments),
            let first = segments.first, first.isEmpty
        else { return .zero }
        let end = first.timeMapping.target.end
        guard end.isNumeric, end.seconds > 0, end.seconds <= maxLeadingEmptyEditSeconds else {
            return .zero
        }
        return end
    }

    private static func loadTrackTimeRange(_ track: AVAssetTrack) async -> Result<CMTimeRange, Error> {
        do {
            return .success(try await track.load(.timeRange))
        } catch {
            return .failure(error)
        }
    }

    private func boundedCommonTrackEnd(
        startTime: CMTime,
        requestedEnd: CMTime,
        videoEnd: CMTime,
        audioEnd: CMTime
    ) -> CMTime? {
        let containerEnd = CMTimeMaximum(videoEnd, audioEnd)
        let playbackEnd = CMTimeMinimum(requestedEnd, containerEnd)
        let commonEnd = CMTimeMinimum(videoEnd, audioEnd)
        guard commonEnd.isNumeric,
              playbackEnd.isNumeric,
              CMTimeCompare(commonEnd, startTime) > 0,
              CMTimeCompare(playbackEnd, commonEnd) > 0
        else {
            return nil
        }

        let trimMs = CMTimeSubtract(playbackEnd, commonEnd).seconds * 1000
        let playableDurationMs = CMTimeSubtract(playbackEnd, startTime).seconds * 1000
        guard trimMs.isFinite,
              playableDurationMs.isFinite,
              playableDurationMs > 0
        else {
            return nil
        }

        let trimLimitMs = min(
            Self.maxCommonTrackEndTrimMs,
            playableDurationMs * Self.maxCommonTrackEndTrimRatio
        )
        return trimMs <= trimLimitMs ? commonEnd : nil
    }

    /// Calls `AVPlayer.preroll(atRate:)` only when the player is ready;
    /// otherwise defers via a one-shot KVO on `status`. No-op while
    /// playing or seeking: a current seek primes its own settled frame.
    ///
    /// Must be called on the main thread — `pendingPrerollObservation`
    /// is mutated here without synchronization. All current callers
    /// (setClips Task @MainActor, MethodChannel callbacks, and seek
    /// completion handlers via `Self.onMain`) execute on the main thread.
    private func safePreroll(at time: CMTime, isRetry: Bool = false) {
        assert(Thread.isMainThread, "safePreroll must be called on the main thread")
        cancelPendingPreroll()
        guard pendingSeek == nil, let player = self.player, let item = player.currentItem,
            player.rate == 0 else { return }
        debugPrerollCount += 1
        if player.status == .readyToPlay {
            prerollReadyPlayer(player, item: item, at: time, isRetry: isRetry)
            return
        }
        let generation = seekGeneration
        let prerollToken = prerollGeneration
        pendingPrerollObservation = player.observe(
            \.status,
            options: [.initial, .new]
        ) { [weak self] obsPlayer, _ in
            guard obsPlayer.status == .readyToPlay else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.prerollGeneration == prerollToken,
                    self.pendingPrerollObservation != nil,
                    self.seekGeneration == generation, self.player === obsPlayer,
                    obsPlayer.currentItem === item else { return }
                self.pendingPrerollObservation?.invalidate()
                self.pendingPrerollObservation = nil
                self.prerollReadyPlayer(obsPlayer, item: item, at: time, isRetry: isRetry)
            }
        }
    }

    private func prerollReadyPlayer(
        _ player: AVPlayer, item: AVPlayerItem, at time: CMTime, isRetry: Bool = false
    ) {
        guard pendingSeek == nil, player.rate == 0, player.status == .readyToPlay,
            player.currentItem === item else { return }
        let generation = seekGeneration
        let prerollToken = prerollGeneration
        player.preroll(atRate: 1.0) { [weak self, weak player, weak item] prerolled in
            guard prerolled else { return }
            DispatchQueue.main.async { [weak self, weak player, weak item] in
                guard let self, self.prerollGeneration == prerollToken,
                    self.seekGeneration == generation, let player, let item else { return }
                self.finishPausedPreroll(player, item: item, at: time, isRetry: isRetry)
            }
        }
    }

    /// Applies a paused-frame preroll only while its original player and item
    /// are still paused with no newer seek. Stepping cancels an in-flight
    /// seek, just as stepping after play() would stop playback again.
    func finishPausedPreroll(
        _ player: AVPlayer, item: AVPlayerItem, at time: CMTime, isRetry: Bool = false
    ) {
        assert(Thread.isMainThread, "finishPausedPreroll must be called on the main thread")
        guard pendingSeek == nil, self.player === player, player.currentItem === item,
            player.rate == 0 else { return }
        let generation = seekGeneration
        nudgeOutputQueue()
        textureOutput?.forceRefresh(for: time, isRetry: isRetry)
        // Stepping produces its output asynchronously; only a real frame
        // delivered to the texture may mark firstFrameRendered.
        DispatchQueue.main.async { [weak self, weak player, weak item] in
            guard let self, self.seekGeneration == generation, self.pendingSeek == nil,
                let player, let item, self.player === player,
                player.currentItem === item, player.rate == 0 else { return }
            self.textureOutput?.tryPullFrameNow(at: time)
        }
    }

    /// Forces `AVPlayerItemVideoOutput` to populate its frame queue while
    /// the player is paused.
    ///
    /// `preroll(atRate:)` warms the decoder buffer but does not push a
    /// frame into the video-output queue. On a paused player, a seek
    /// usually does, but not always: `copyPixelBuffer(forItemTime:)` can
    /// keep returning `nil` and leave the Flutter `Texture` black until
    /// `play()` is called.
    ///
    /// `step(byCount: 1)` followed by `step(byCount: -1)` advances the
    /// timebase by one frame and back, netting to the same position but
    /// causing the output to enqueue a frame in the process.
    private func nudgeOutputQueue() {
        guard let item = player?.currentItem, item.canStepForward else { return }
        item.step(byCount: 1)
        if item.canStepBackward {
            item.step(byCount: -1)
        }
    }

    private func observeCurrentItem() {
        currentItemObservation = player?.observe(
            \.currentItem,
            options: [.new]
        ) { [weak self] _, _ in
            self?.attachCurrentItemOutputs()
        }
        attachCurrentItemOutputs()
    }

    /// Hands the looper's queued items to the texture output so each one
    /// carries a video output before it becomes current.
    ///
    /// Revisit the queued replicas on current-item changes too. This is
    /// idempotent — an item already warmed is skipped — and keeps newly
    /// current items' outputs ready without assuming a preparation schedule.
    ///
    /// With no looper the set is empty on purpose: that is what drops the
    /// previous looper's items, outputs and decoders when looping is switched
    /// off, instead of holding them until dispose.
    private func prewarmLoopingOutputs() {
        playerLooper?.loopingPlayerItems.forEach(bufferProfile.configure)
        textureOutput?.prewarm(items: playerLooper?.loopingPlayerItems ?? [])
        // The looper prerolls the next lap's audio ahead of the join, so an
        // edge fade handed over only when an item becomes current misses the
        // very samples it exists for.
        if let loopAudioMix {
            playerLooper?.loopingPlayerItems.forEach { item in
                if item.audioMix !== loopAudioMix { item.audioMix = loopAudioMix }
            }
        }
    }

    private func attachCurrentItemOutputs() {
        guard let item = player?.currentItem else { return }
        prewarmLoopingOutputs()
        if let loopAudioMix, item.audioMix !== loopAudioMix {
            item.audioMix = loopAudioMix
        }
        textureOutput?.attach(to: item)
        observeStatus(for: item)
        observeBuffering(for: item)
        observeEnd(for: item)
    }

    private func observeStatus(for item: AVPlayerItem) {
        statusObservation?.invalidate()
        let generation = installedGeneration
        statusObservation = item.observe(
            \.status,
            options: [.new]
        ) { [weak self] item, _ in
            DispatchQueue.main.async { [weak self] in
                // A failure counts as long as its clip is wanted, even if the
                // item is no longer current: once a lap fails, the loop ends
                // and its queue empties, often before this runs.
                guard let self, !self.diagnosticDisposed,
                    item.status == .failed
                        ? generation == self.setClipsGeneration
                        : item === self.player?.currentItem
                else { return }
                switch item.status {
                case .readyToPlay:
                    self.clearSetClipsTimeout()
                    if self.currentStatus != "error" && self.playerLooper?.status != .failed {
                        self.currentStatus = "ready"
                        self.errorMessage = nil
                        self.errorCode = nil
                    }
                    self.updateVideoSize(from: item)
                    self.sendStateUpdate()
                case .failed:
                    self.recordPlaybackFailure(
                        error: self.playbackError(for: item),
                        label: "item failed"
                    )
                default:
                    self.sendStateUpdate()
                }
            }
        }
    }

    private func observeLooperStatus(for looper: AVPlayerLooper) {
        looperStatusObservation?.invalidate()
        let generation = installedGeneration
        looperStatusObservation = looper.observe(
            \.status,
            options: [.initial, .new]
        ) { [weak self] observedLooper, _ in
            guard observedLooper.status == .failed else { return }
            DispatchQueue.main.async { [weak self] in
                // Count the failure only while this looper and clip still own
                // the player: a cut-off MP4 fails AVPlayerLooper (-11880) while
                // its queued replicas stay ready, then drains the queue without
                // ever failing an individual AVPlayerItem.
                guard let self,
                    !self.diagnosticDisposed,
                    self.playerLooper === observedLooper,
                    generation == self.setClipsGeneration,
                    self.currentStatus != "error"
                else { return }
                self.player?.pause()
                self.audioOverlayManager.pauseAndDeactivateAll()
                self.recordPlaybackFailure(
                    error: self.playbackError(for: observedLooper),
                    label: "looper failed"
                )
            }
        }
    }

    private func recordPlaybackFailure(error: NSError?, label: String) {
        invalidatePendingSeek()
        playsWhenLeavingEnd = false
        resumesSeekOnForeground = false
        clearSetClipsTimeout()
        clearBufferingWatchdog(resetReported: true)
        currentStatus = "error"
        if let error {
            let code = errorCode(for: error)
            errorCode = code
            errorMessage = playbackFailureDescription(
                error, provider: currentPlaybackPilotProvider, code: code
            )
        } else {
            errorCode = nil
            errorMessage = nil
        }
        let message =
            "Player \(playerId) \(label): "
            + (errorMessage ?? "unknown")
        if self.errorCode == "media_processing" {
            DivineVideoPlayerLog.shared.warning(
                message,
                name: "DivineVideoPlayer.Playback"
            )
        } else {
            DivineVideoPlayerLog.shared.error(
                message,
                name: "DivineVideoPlayer.Playback"
            )
        }
        sendStateUpdate()
    }

    private func observeBuffering(for item: AVPlayerItem) {
        bufferingObservation?.invalidate()
        likelyToKeepUpObservation?.invalidate()
        bufferingObservation = nil
        likelyToKeepUpObservation = nil
        clearBufferingWatchdog(resetReported: true)

        bufferingObservation = item.observe(
            \.isPlaybackBufferEmpty,
            options: [.initial, .new]
        ) { [weak self] observedItem, _ in
            DispatchQueue.main.async { [weak self] in
                guard let self, observedItem === self.player?.currentItem else { return }
                if observedItem.isPlaybackBufferEmpty && observedItem.status != .failed {
                    self.armBufferingWatchdog()
                } else {
                    self.clearBufferingWatchdog(resetReported: true)
                }
                self.sendStateUpdate()
            }
        }

        likelyToKeepUpObservation = item.observe(
            \.isPlaybackLikelyToKeepUp,
            options: [.new]
        ) { [weak self] observedItem, _ in
            DispatchQueue.main.async { [weak self] in
                guard let self, observedItem === self.player?.currentItem else { return }
                if observedItem.isPlaybackLikelyToKeepUp {
                    self.clearBufferingWatchdog(resetReported: true)
                }
                self.sendStateUpdate()
            }
        }
    }

    private func armSetClipsTimeout() {
        clearSetClipsTimeout()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            DivineVideoPlayerLog.shared.warning(
                "Player \(self.playerId) load froze: never reached ready within "
                    + "\(Self.setClipsTimeoutMs)ms",
                name: "DivineVideoPlayer.Freeze"
            )
            self.setClipsTimeoutWorkItem = nil
        }
        setClipsTimeoutWorkItem = workItem
        DispatchQueue.main.asyncAfter(
            deadline: .now() + .milliseconds(Self.setClipsTimeoutMs),
            execute: workItem
        )
    }

    private func clearSetClipsTimeout() {
        setClipsTimeoutWorkItem?.cancel()
        setClipsTimeoutWorkItem = nil
    }

    private func armBufferingWatchdog() {
        guard !bufferingStallReported, bufferingWatchdogWorkItem == nil else { return }
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.bufferingStallReported = true
            self.bufferingWatchdogWorkItem = nil
            DivineVideoPlayerLog.shared.warning(
                "Player \(self.playerId) appears frozen: still buffering after "
                    + "\(Self.bufferingStallMs)ms",
                name: "DivineVideoPlayer.Freeze"
            )
        }
        bufferingWatchdogWorkItem = workItem
        DispatchQueue.main.asyncAfter(
            deadline: .now() + .milliseconds(Self.bufferingStallMs),
            execute: workItem
        )
    }

    private func clearBufferingWatchdog(resetReported: Bool) {
        bufferingWatchdogWorkItem?.cancel()
        bufferingWatchdogWorkItem = nil
        if resetReported {
            bufferingStallReported = false
        }
    }

    private func observeEnd(for item: AVPlayerItem) {
        NotificationCenter.default.removeObserver(
            self,
            name: .AVPlayerItemDidPlayToEndTime,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playerDidFinish),
            name: .AVPlayerItemDidPlayToEndTime,
            object: item
        )
    }

    @objc private func playerDidFinish() {
        guard !isLooping else { return }
        audioOverlayManager.pauseAndDeactivateAll()
        // Only playback reaches the end, so playback was wanted.
        playsWhenLeavingEnd = true
        currentStatus = "completed"
        sendStateUpdate()
    }

    // MARK: - Picture on screen

    /// Whether the last report said playing; a change to playing is a start.
    private var reportedPlaying = false

    /// The paused frame last reported. A paused output hands its frame to the
    /// texture again on every display refresh, and a report for each one sent
    /// about 60 a second for the same picture.
    private var reportedPausedFrameTime: CMTime?

    /// The frame the picture rested on when playback started, while no later
    /// frame has reached the texture yet.
    private var pictureRestFrameTime: CMTime?

    /// Whether frames are moving on screen since playback started. A player
    /// with sound holds its first frame until the audio runs, and a player
    /// started beside it on the playing report ran that far ahead.
    private var pictureAdvancing = false

    /// How long a start waits for a frame before reporting the picture as
    /// moving anyway.
    private static let pictureAdvanceTimeout: TimeInterval = 0.5

    /// Bumped on each start, so the timeout of an earlier one cannot cut a
    /// later wait short.
    private var pictureStartGeneration = 0

    private func onTextureFrameDelivered(at frameTime: CMTime) {
        guard let player else { return }
        if player.rate == 0 {
            guard frameTime != reportedPausedFrameTime else { return }
            reportedPausedFrameTime = frameTime
            // A pause is reported before its last frame reaches the texture,
            // so the frame it names is the one before.
            sendStateUpdate()
            return
        }
        reportedPausedFrameTime = nil
        guard let rest = pictureRestFrameTime, frameTime != rest else { return }
        markPictureAdvancing()
    }

    private func markPictureAdvancing() {
        pictureRestFrameTime = nil
        guard reportedPlaying, !pictureAdvancing else { return }
        pictureAdvancing = true
        sendStateUpdate()
    }

    /// Follows a change between playing and not playing in a report.
    private func trackPictureStart(playing: Bool) {
        defer { reportedPlaying = playing }
        guard playing != reportedPlaying else { return }
        pictureAdvancing = false
        guard playing, let output = textureOutput else {
            pictureRestFrameTime = nil
            return
        }
        pictureRestFrameTime = output.shownFrameTime
        pictureStartGeneration += 1
        let generation = pictureStartGeneration
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.pictureAdvanceTimeout) {
            [weak self] in
            guard let self, generation == self.pictureStartGeneration,
                  self.pictureRestFrameTime != nil else { return }
            self.markPictureAdvancing()
        }
    }

    // MARK: - State broadcasting

    private func sendStateUpdate() {
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in
                self?.sendStateUpdate()
            }
            return
        }
        sendStateUpdateOnMain()
    }

    private func sendStateUpdateOnMain() {
        guard !isBackgrounded, let player, let sink = eventSink else { return }

        let currentTime = CMTimeGetSeconds(player.currentTime())
        let actualPositionMs = currentTime.millisecondsClamped
        let positionMs: Int
        if let overrideMs = reportedPositionOverrideMs {
            if player.rate > 0 && Int64(actualPositionMs) >= overrideMs {
                reportedPositionOverrideMs = nil
                positionMs = actualPositionMs
            } else {
                positionMs = Int(max(overrideMs, 0))
            }
        } else {
            positionMs = actualPositionMs
        }
        let reportedTime = Double(positionMs) / 1000.0
        let durationMs = totalDuration.millisecondsClamped

        // Determine current clip index.
        var clipIndex = 0
        for i in 0..<clipOffsets.count {
            let clipEnd = clipOffsets[i] + clipDurations[i]
            if reportedTime < clipEnd + 0.01 {
                clipIndex = i
                break
            }
            clipIndex = i
        }

        // Only a streamed clip can run out of data without AVPlayer waiting.
        let pictureFrozen = remoteClipLoader != nil && frozenPicture.isFrozen(
            frame: textureOutput?.shownFrameTime.seconds ?? .nan,
            clock: currentTime,
            now: ProcessInfo.processInfo.systemUptime,
            playing: player.timeControlStatus == .playing
        )
        let status = ReportedPlaybackStatus.status(
            current: currentStatus,
            rate: player.rate,
            waitsForData: dataWait.isWaiting(
                timeControlStatus: player.timeControlStatus,
                reasonForWaitingToPlay: player.reasonForWaitingToPlay
            ),
            pictureFrozen: pictureFrozen,
            isPlaybackBufferEmpty: player.currentItem?.isPlaybackBufferEmpty == true,
            requiresExplicitPlayback: playbackLifecycle.requiresExplicitPlayback
        )

        let playing = status == "playing"
        trackPictureStart(playing: playing)

        var map: [String: Any] = [
            "status": status,
            "positionMs": positionMs,
            "durationMs": durationMs,
            "bufferedPositionMs": bufferedPositionMs(for: player),
            "currentClipIndex": clipIndex,
            "clipCount": clipCount,
            "isLooping": isLooping,
            "volume": volume,
            "playbackSpeed": speed,
            "isFirstFrameRendered": firstFrameRendered,
            "sourceEpoch": sourceEpoch,
            "videoWidth": videoWidth,
            "videoHeight": videoHeight,
        ]
        if clipIndex < clipOffsets.count, clipIndex < clipDurations.count {
            map["clipPositionMs"] = max(reportedTime - clipOffsets[clipIndex], 0)
                .millisecondsClamped
            map["clipDurationMs"] = clipDurations[clipIndex].millisecondsClamped
        }
        if textureOutput != nil {
            map["isPictureAdvancing"] = playing && pictureAdvancing
        }
        // Something seeked to the paused position showed a frame more than
        // the picture whenever the pause fell late in a frame; see ShownFrame.
        if status == "paused", reportedPositionOverrideMs == nil,
           let frameTime = textureOutput?.shownFrameTime, frameTime.isNumeric,
           let shownMs = ShownFrame.seekTargetMilliseconds(
               frameAt: frameTime.seconds, position: currentTime) {
            map["shownPositionMs"] = shownMs
        }
        if let errorMessage {
            map["errorMessage"] = errorMessage
        }
        if let errorCode = resolvedErrorCode() {
            map["errorCode"] = errorCode
        }
        sink(map)
    }

    /// Maps the current player error to a canonical error code string that
    /// matches the values defined in `NativePlayerErrorCode` on the Dart side.
    private func resolvedErrorCode() -> String? {
        if currentStatus == "error", let errorCode { return errorCode }
        if let item = player?.currentItem, let itemError = playbackError(for: item) {
            return errorCode(for: itemError)
        }
        if let looper = playerLooper, let looperError = playbackError(for: looper) {
            return errorCode(for: looperError)
        }
        return currentStatus == "error" ? "unknown" : nil
    }

    private func playbackError(for looper: AVPlayerLooper) -> NSError? {
        guard let error = looper.error as NSError? else { return nil }
        guard looper === playerLooper else { return error }
        return remoteClipLoader?.preservedHTTPFailure(for: error) ?? error
    }

    private func playbackError(for item: AVPlayerItem) -> NSError? {
        guard let error = item.error as NSError? else { return nil }
        // The loader belongs to the installed template and its looping replicas.
        guard item === templateItem
            || playerLooper?.loopingPlayerItems.contains(where: { $0 === item }) == true
        else {
            return error
        }
        return remoteClipLoader?.preservedHTTPFailure(for: error) ?? error
    }

    private func playbackFailureDescription(
        _ error: Error, provider: String?, code: String? = nil
    ) -> String {
        guard let provider else { return error.localizedDescription }
        return "provider=\(provider) code=\(code ?? errorCode(for: error as NSError))"
    }

    private func errorCode(for err: NSError) -> String {
        if let networkCode = playbackNetworkErrorCode(in: err) {
            return networkCode
        }
        if err.domain == AVFoundationErrorDomain {
            switch AVError.Code(rawValue: err.code) {
            case .decodeFailed, .noCompatibleAlternatesForExternalDisplay:
                return "decoder_error"
            case .fileFormatNotRecognized, .contentIsNotAuthorized:
                return "parse_error"
            default:
                break
            }
        }
        return "unknown"
    }

    // MARK: - FlutterStreamHandler

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
        -> FlutterError?
    {
        eventSink = events
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }

    // MARK: - Accessors for view factory

    func getPlayer() -> AVPlayer? { player }

    /// Marks the controller as having produced its first renderable
    /// frame. Called by the platform view path when
    /// `AVPlayerLayer.isReadyForDisplay` flips to `true`, and by the
    /// texture path's `VideoTextureOutput.onFirstFrame` callback when
    /// a real `CVPixelBuffer` has actually been delivered to the
    /// Flutter texture. Flipping this flag hides the loader overlay in
    /// Flutter, so it must only happen after the texture has a buffer —
    /// otherwise the texture renders one frame of black before the next
    /// display-link tick.
    func setFirstFrameRendered() {
        guard !firstFrameRendered else { return }
        firstFrameRendered = true
        sendStateUpdate()
    }

    // MARK: - Video size

    private func updateVideoSize(from item: AVPlayerItem) {
        Task { @MainActor [weak self] in
            // A reset can replace the item before this main-actor task runs.
            guard let self, item === self.player?.currentItem else { return }
            let size = item.presentationSize
            guard size.isPositive else { return }
            self.videoWidth = Int(abs(size.width))
            self.videoHeight = Int(abs(size.height))
            self.sendStateUpdate()
        }
    }

    // MARK: - Buffered position

    private func bufferedPositionMs(for player: AVPlayer) -> Int {
        guard let item = player.currentItem,
            let range = item.loadedTimeRanges.first?.timeRangeValue
        else {
            return 0
        }
        let bufferedEnd = CMTimeGetSeconds(
            CMTimeAdd(range.start, range.duration)
        )
        return bufferedEnd.millisecondsClamped
    }

    // MARK: - App Lifecycle

    /// Whether players here wait for an explicit Play: every macOS build, and
    /// an iOS build running on a Mac.
    static var requiresExplicitPlayback: Bool {
        #if os(macOS)
        return true
        #else
        return ProcessInfo.processInfo.isiOSAppOnMac
        #endif
    }

    private var playbackLifecycle: PlaybackLifecycle

    #if os(macOS)
    var hostAllowsPlayback: () -> Bool = { NSApplication.shared.isActive }
    #endif

    private var applicationIsActive: Bool {
        #if os(macOS)
        return hostAllowsPlayback()
        #else
        return UIApplication.shared.applicationState == .active
        #endif
    }

    private var mayPlay: Bool {
        playbackLifecycle.permitsPlayback(applicationActive: applicationIsActive)
    }

    /// Suspends `EventChannel` sends while the app is backgrounded. A periodic
    /// time-observer tick (or a KVO / end-of-item callback) firing during the
    /// resign-active → suspend window would otherwise reach `sink(...)` after
    /// the Flutter shell is torn down, throwing
    /// `NSInternalInconsistencyException: Sending a message before the
    /// FlutterEngine has been run.` This is the EventChannel analog of
    /// `VideoTextureOutput.suspendFrameDelivery()`.
    private var isBackgrounded: Bool { playbackLifecycle.isBackgrounded }

    func onAppBackgrounded() {
        // Stop the texture frame driver first: nothing renders while the
        // app is inactive, so every frame pushed now is wasted work.
        // Unconditional: the driver polls even while the player is paused,
        // and a paused-player seek/forceRefresh can still push a frame.
        // This gate does not protect the engine's shell — a player created
        // after this point starts with delivery enabled — so the plugin
        // disposes the engine's players before the shell is destroyed
        // (#9342).
        textureOutput?.suspendFrameDelivery()
        clipAudioSyncClock.stop()
        let wasPlaying = resumesAfterLoopingRebuild || ((player?.rate ?? 0) > 0)
        // A looping rebuild still seeking counts as playing: background()
        // below records it, and explicit-Play hosts drop it on foreground.
        resumesAfterLoopingRebuild = false
        if wasPlaying {
            player?.pause()
            // Runs synchronously on the resign-active callback while the shell
            // is still alive, so the final paused state reaches Dart before the
            // gate below closes.
            sendStateUpdate()
        }
        // An overlay can still be audible while AVPlayer is already paused.
        clipAudioLoop?.pause()
        audioOverlayManager.pauseAndDeactivateAll()
        playbackLifecycle.background(wasPlaying: wasPlaying)
        if playbackLifecycle.requiresExplicitPlayback {
            playsWhenLeavingEnd = false
            resumesSeekOnForeground = false
        }
        updateFeedDownloadDemand()
    }

    func onAppForegrounded() {
        guard applicationIsActive else { return }
        let shouldResume = playbackLifecycle.foreground(pendingSeek: resumesSeekOnForeground)
        resumesSeekOnForeground = false
        textureOutput?.resumeFrameDelivery()
        if surfaceActive { textureOutput?.restoreForegroundFrameIfNeeded() }
        updateClipAudioSync()
        if surfaceActive && shouldResume {
            if defersPlaybackForSeek {
                resumesAfterLoopingRebuild = true
            } else {
                cancelPendingPreroll()
                player?.play()
                player?.rate = Float(speed)
                updateFeedDownloadDemand()
                audioOverlayManager.resume(audioOverlayClock)
            }
        }
        // Resync unconditionally: a status change suppressed by the gate
        // while backgrounded (e.g. a paused item that failed on a dropped
        // connection) would otherwise leave Dart on stale state until the
        // next interaction.
        sendStateUpdate()
    }

    // MARK: - Dispose

    /// Releases the player. With `engineTearingDown` the owning engine's
    /// shell is being destroyed (or already is), so nothing here may call
    /// into it: the texture stays registered — the shell drops the registry
    /// with itself — and the channel handlers are cleared through the
    /// messenger's own shell-guarded paths.
    func dispose(engineTearingDown: Bool = false) {
        diagnosticDisposed = true
        setClipsLoad?.cancel()
        seriesAnalysis?.cancel()
        playbackLifecycle.forgetResume()
        invalidatePendingSeek()
        playsWhenLeavingEnd = false
        resumesSeekOnForeground = false
        if let observer = timeObserver {
            player?.removeTimeObserver(observer)
            timeObserver = nil
        }
        statusObservation?.invalidate()
        statusObservation = nil
        looperStatusObservation?.invalidate()
        looperStatusObservation = nil
        bufferingObservation?.invalidate()
        bufferingObservation = nil
        likelyToKeepUpObservation?.invalidate()
        likelyToKeepUpObservation = nil
        currentItemObservation?.invalidate()
        currentItemObservation = nil
        pendingPrerollObservation?.invalidate()
        pendingPrerollObservation = nil
        timeControlObservation?.invalidate()
        timeControlObservation = nil
        waitingReasonObservation?.invalidate()
        waitingReasonObservation = nil
        releaseClipAudioLoop()
        remoteClipLoader?.cancel()
        remoteClipLoader = nil
        clearSetClipsTimeout()
        clearBufferingWatchdog(resetReported: true)
        NotificationCenter.default.removeObserver(self)
        textureOutput?.dispose(unregisterTexture: !engineTearingDown)
        textureOutput = nil
        playerLooper = nil
        player?.cancelPendingPrerolls()
        player?.pause()
        player?.removeAllItems()
        player = nil
        audioOverlayManager.disposeAll()
        eventSink = nil
        methodChannel.setMethodCallHandler(nil)
        eventChannel.setStreamHandler(nil)
    }
}

// MARK: - Error type

private enum CompositionError: Error, LocalizedError {
    case cannotCreateTrack
    case noPlayableVideoTracks
    case invalidRenderSize
    case invalidFrameDuration

    var errorDescription: String? {
        switch self {
        case .cannotCreateTrack:
            return "Failed to create composition track."
        case .noPlayableVideoTracks:
            return "No playable video tracks found."
        case .invalidRenderSize:
            return "Video composition has an invalid render size."
        case .invalidFrameDuration:
            return "Video composition has an invalid frame duration."
        }
    }
}

private extension Double {
    /// Millisecond conversion safe against NaN and ±infinity, which
    /// `Int.init(_: Double)` traps on. AVFoundation time queries can
    /// return non-numeric values — e.g. `loadedTimeRanges` yields an
    /// indefinite CMTime at the readyToPlay transition on macOS 26,
    /// and `max(NaN, 0)` returns NaN rather than 0.
    var millisecondsClamped: Int {
        guard isFinite else { return 0 }
        return Int(max(self, 0) * 1000)
    }
}

private extension CGSize {
    var absoluteSize: CGSize {
        CGSize(width: abs(width), height: abs(height))
    }

    var isPositive: Bool {
        width.isFinite && height.isFinite && width > 0 && height > 0
    }
}

private extension CGAffineTransform {
    var isEffectivelyIdentity: Bool {
        abs(a - 1) < 0.001
            && abs(b) < 0.001
            && abs(c) < 0.001
            && abs(d - 1) < 0.001
            && abs(tx) < 0.001
            && abs(ty) < 0.001
    }

    func standardized(for size: CGSize) -> CGAffineTransform {
        var transform = self
        if close(a, 1) && close(b, 0) && close(c, 0) && close(d, 1) {
            transform.tx = 0
            transform.ty = 0
        } else if close(a, -1) && close(b, 0) && close(c, 0) && close(d, -1) {
            transform.tx = size.width
            transform.ty = size.height
        } else if close(a, 0) && close(b, -1) && close(c, 1) && close(d, 0) {
            transform.tx = 0
            transform.ty = size.width
        } else if close(a, 0) && close(b, 1) && close(c, -1) && close(d, 0) {
            transform.tx = size.height
            transform.ty = 0
        } else if close(a, -1) && close(b, 0) && close(c, 0) && close(d, 1) {
            transform.tx = size.width
            transform.ty = 0
        } else if close(a, 1) && close(b, 0) && close(c, 0) && close(d, -1) {
            transform.tx = 0
            transform.ty = size.height
        } else if close(a, 0) && close(b, -1) && close(c, -1) && close(d, 0) {
            transform.tx = size.height
            transform.ty = size.width
        } else if close(a, 0) && close(b, 1) && close(c, 1) && close(d, 0) {
            transform.tx = 0
            transform.ty = 0
        }
        return transform
    }

    private func close(_ lhs: CGFloat, _ rhs: CGFloat) -> Bool {
        abs(lhs - rhs) < 0.001
    }
}
