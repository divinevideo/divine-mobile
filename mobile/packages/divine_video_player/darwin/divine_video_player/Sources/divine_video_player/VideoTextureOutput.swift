import AVFoundation
import os
import QuartzCore
#if os(iOS)
import Flutter
#elseif os(macOS)
import FlutterMacOS
#endif

/// Bridges an `AVPlayer` to Flutter's texture system.
///
/// Uses `AVPlayerItemVideoOutput` to pull `CVPixelBuffer` frames from
/// the player and exposes them via the `FlutterTexture` protocol.
/// A `CADisplayLink` (iOS) or a `Timer` (macOS) drives the frame
/// polling loop.
final class VideoTextureOutput: NSObject, FlutterTexture, AVPlayerItemOutputPullDelegate {

    private let registry: FlutterTextureRegistry
    private var onFirstFrame: (() -> Void)?

    /// The ID registered with Flutter's texture registry.
    private(set) var textureId: Int64 = 0

    private var videoOutput: AVPlayerItemVideoOutput?
    #if os(iOS)
    private var displayLink: CADisplayLink?
    #elseif os(macOS)
    private var pollTimer: Timer?
    #endif
    private var latestPixelBuffer: CVPixelBuffer?

    /// Draws the frame effects Dart switched on (see `setFrameEffects`).
    private let frameEffects = VideoFrameEffectProcessor()

    /// The last decoded frame before any effect, and its time, so a change
    /// of effects can redraw a paused frame.
    private var latestSourceBuffer: CVPixelBuffer?
    private var latestSourceTime = CMTime.invalid

    /// The item time of the frame on screen, or invalid before one arrives.
    /// Read on the main thread, where the display link delivers frames.
    var shownFrameTime: CMTime { latestSourceTime }
    /// The time effects were last drawn over `latestSourceBuffer` at, which
    /// runs ahead of `latestSourceTime` while that frame is held.
    private var latestEffectsTimeUs: Int64?
    private var hasDeliveredFirstFrame = false
    private weak var player: AVPlayer?
    /// Item the output is currently attached to, so we can detach cleanly.
    private weak var attachedItem: AVPlayerItem?

    /// Every item that already carries one of our outputs, newest last.
    ///
    /// `AVPlayerLooper` does not replay one item — it cycles a small set of
    /// copies, so the current item changes at every loop restart. Building the
    /// output at that moment means `item.add` and the decoder's first frame
    /// both land on the seam, and until one arrives `copyPixelBuffer` keeps
    /// returning the previous lap's last frame: a visible freeze, once per
    /// loop, on any asset. Adding the output to each queued item ahead of time
    /// leaves nothing to do at the switch but adopt it.
    ///
    /// Items are held strongly, which is safe because the set only ever holds
    /// what [prewarm] was given — the looper's own items, which it retains for
    /// as long as it exists — and is dropped wholesale on [dispose].
    private var warmOutputs: [(item: AVPlayerItem, output: AVPlayerItemVideoOutput)] = []
    /// One-shot observation that triggers the initial frame pull as soon
    /// as the freshly attached item reports `.readyToPlay`. Without this,
    /// the first `copyPixelBuffer(forItemTime:)` can race the decoder
    /// initialisation on HEVC 10-bit / HDR clips and return `nil`
    /// indefinitely until something else (e.g. a loop restart) flushes
    /// the output sequence.
    private var itemStatusObservation: NSKeyValueObservation?
    /// Exact seek target from the most recent `forceRefresh`; preferred over
    /// `player.currentTime()` because a newer seek may already be in flight.
    private var pendingSeekTime: CMTime = .invalid

    /// Where a paused picture belongs; see `PausedFramePull`.
    private var pausedFramePull = PausedFramePull()

    /// Keeps a paused display tick from handing the same frame over again;
    /// see `PausedFrameRedelivery`.
    private var pausedRedelivery = PausedFrameRedelivery()

    /// Window for detecting a stuck seek before re-priming the output.
    /// Covers the GOP-decode stall after an exact seek.
    /// Uses `CACurrentMediaTime()` (monotonic) so NTP/TZ clock jumps
    /// can't collapse or extend the window.
    private var forceRefreshDeadline: CFTimeInterval = 0

    // Allow a slow paused seek to settle without polling at display rate forever.
    private var armedIdleNotification = false
    private var firstFramePollDeadline: CFTimeInterval = 0
    private var pausedSeekFastPollDeadline: CFTimeInterval = 0
    private var pausedSeekPollTimer: Timer?
    private static let pausedSeekSettleInterval: CFTimeInterval = 0.6
    private static let pausedSeekProbeInterval: TimeInterval = 0.25

    /// Failed `copyPixelBuffer` ticks within the current force window.
    /// Non-zero at expiry means the compositor is stuck at this time.
    private var forceWindowFailCount = 0

    /// Marks the current force window as a tolerant-seek retry. When
    /// `true`, expiry without a frame does NOT fire `onSeekStuck` again,
    /// preventing an infinite retry loop on persistently broken content.
    private var forceWindowIsRetry = false

    /// Consecutive `outputMediaDataWillChange` calls that returned `nil`
    /// from `copyPixelBuffer`. Reset on flush, forceRefresh, and successful
    /// frame delivery. Capped to prevent an infinite re-arm loop when a
    /// seek target is persistently un-decodable.
    private var mediaDataRearmCount = 0
    private static let maxMediaDataRearmCount = 10

    /// Item time of the most recently delivered frame, or `.invalid` until
    /// the first frame and after every attach / flush. Used to detect a
    /// "playing but frozen" texture: when the player clock advances past this
    /// while `copyPixelBuffer` keeps returning `nil`, the output pull is
    /// wedged and needs an explicit re-prime (see `pullAndDeliverFrame`).
    private var lastDeliveredItemTime: CMTime = .invalid

    /// Throttle (monotonic `CACurrentMediaTime()`) gating how often the
    /// stalled-texture recovery may re-arm the output, so a persistently
    /// wedged frame can't spam `requestNotificationOfMediaDataChange` on
    /// every display-link tick.
    private var nextStallRecoveryTime: CFTimeInterval = 0

    /// How far the player clock must advance past `lastDeliveredItemTime`
    /// with no new frame before the texture counts as stalled. Comfortably
    /// above a normal between-tick frame gap so brief decode hiccups and the
    /// loop-boundary time reset don't trip it.
    private static let stalledTextureAdvanceSeconds = 0.25

    /// Minimum spacing between stalled-texture recovery re-arms.
    private static let stallRecoveryIntervalSeconds: CFTimeInterval = 0.3

    /// Serialises access to `latestPixelBuffer`, which is written on the
    /// display-link callback (main thread) and read on Flutter's render
    /// thread via `copyPixelBuffer()`.
    private var pixelBufferLock = os_unfair_lock()

    /// Gates every path that calls `registry.textureFrameAvailable`.
    /// Flipped to `false` while the app is backgrounded (and on
    /// `dispose`) so the display-link / AVFoundation-notification / preroll
    /// paths stop pushing frames the engine cannot render anyway.
    ///
    /// This is not what keeps the engine's shell safe: the shell is
    /// destroyed by `-[FlutterEngine destroyContext]`, which the view
    /// controller runs on scene disconnect and app termination while this
    /// output — and a player created after the last resign-active — can
    /// still be delivering. `DivineVideoPlayerPlugin` disposes every output
    /// of that engine from the matching lifecycle hooks before the shell
    /// goes (#9342). Read/written on the main thread only.
    private var isFrameDeliveryEnabled = true
    private var needsForegroundFrame = false

    /// Set once `dispose()` has run. Guards `resumeFrameDelivery()` so a
    /// foreground notification that races a teardown-driven dispose can never
    /// re-arm delivery on an output whose texture is already unregistered.
    /// Read/written on the main thread only.
    private var isDisposed = false

    /// Fired when the force window expires without a frame; caller should
    /// retry the seek with tolerance. Suppressed for retry windows, and when
    /// the queue holds no item to retry it on. Always a numeric time.
    var onSeekStuck: ((CMTime) -> Void)?

    /// Called on the main thread with the item time of each frame that
    /// reaches the texture.
    var onFrameDelivered: ((CMTime) -> Void)?

    init(
        registry: FlutterTextureRegistry,
        onFirstFrame: (() -> Void)? = nil
    ) {
        self.registry = registry
        self.onFirstFrame = onFirstFrame

        super.init()

        // Register after super.init() so `self` is fully initialised
        // and `copyPixelBuffer()` can be called immediately.
        textureId = registry.register(self)
    }

    // MARK: - Public API

    /// Builds an output configured for Flutter's external-texture path.
    ///
    /// Request 32BGRA: Flutter's external-texture upload path expects a BGRA
    /// `CVPixelBuffer` and renders garbage / black on YpCbCr buffers.
    /// AVFoundation will color-convert 10-bit / HDR sources into BGRA for us —
    /// at the cost of HDR range, but that's the same tradeoff the official
    /// video_player plugin makes when it doesn't pass an explicit Metal
    /// renderer.
    private func makeVideoOutput() -> AVPlayerItemVideoOutput {
        let attrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String:
                kCVPixelFormatType_32BGRA,
            // Force IOSurface backing so the buffer can be uploaded to
            // the GPU as a Flutter texture without an extra copy.
            kCVPixelBufferIOSurfacePropertiesKey as String: [:],
        ]
        let output = AVPlayerItemVideoOutput(pixelBufferAttributes: attrs)
        output.setDelegate(self, queue: .main)
        return output
    }

    /// Gives every item in [items] an output before it becomes current.
    ///
    /// Pass `AVPlayerLooper.loopingPlayerItems`. The looper cycles that same
    /// small set, so after the first pass every lap finds its output already
    /// attached and [attach] has nothing to build at the seam. Items the
    /// looper no longer owns are dropped, so rebuilding the queue cannot pin
    /// an old item's decoder for the life of the player.
    func prewarm(items: [AVPlayerItem]) {
        for entry in warmOutputs
        where !items.contains(where: { $0 === entry.item }) && entry.item !== attachedItem {
            entry.item.remove(entry.output)
        }
        warmOutputs.removeAll { entry in
            !items.contains(where: { $0 === entry.item })
        }

        for item in items where !warmOutputs.contains(where: { $0.item === item }) {
            // The current item already has one; adopt it rather than adding a
            // second output to the same item.
            if item === attachedItem, let existing = videoOutput {
                warmOutputs.append((item: item, output: existing))
                continue
            }
            let output = makeVideoOutput()
            item.add(output)
            warmOutputs.append((item: item, output: output))
        }
    }

    /// Attaches the video output to a player item so frames can be
    /// pulled from it.
    func attach(to item: AVPlayerItem) {
        itemStatusObservation?.invalidate()
        itemStatusObservation = nil

        // The raster thread may keep showing the last lap across the seam.
        // Only a source decoded on this attachment may trigger a new paint.
        latestSourceBuffer = nil
        latestSourceTime = .invalid
        latestEffectsTimeUs = nil
        armedIdleNotification = false
        firstFramePollDeadline = CACurrentMediaTime() + Self.pausedSeekSettleInterval

        // Already warmed by [prewarm] — adopt it. Nothing is torn down: the
        // outgoing item keeps its own output so it is warm again when the
        // looper comes back around to it.
        if let warm = warmOutputs.first(where: { $0.item === item })?.output {
            videoOutput = warm
            attachedItem = item
            frameEffects.playerItem = item
            // Reset like the cold path below: a new clip set builds a new
            // looper whose items are prewarmed before this runs, so this is
            // the branch a second video takes. Leaving the flag set there
            // keeps `onFirstFrame` from ever firing again, and the texture
            // path has no other way to clear Flutter's loader.
            hasDeliveredFirstFrame = false
            finishRefresh()
            pausedFramePull.reset()
            pausedRedelivery.reset()
            mediaDataRearmCount = 0
            lastDeliveredItemTime = .invalid
            nextStallRecoveryTime = 0
            resumeFrameDriverIfNeeded()
            warm.requestNotificationOfMediaDataChange(withAdvanceInterval: 0)
            return
        }

        // Remove the old output from the item it was actually added to.
        if let old = videoOutput,
           let prev = attachedItem,
           !warmOutputs.contains(where: { $0.item === prev }) {
            prev.remove(old)
        }

        let output = makeVideoOutput()
        item.add(output)
        videoOutput = output
        attachedItem = item
        frameEffects.playerItem = item
        hasDeliveredFirstFrame = false
        finishRefresh()
        pausedFramePull.reset()
        pausedRedelivery.reset()
        mediaDataRearmCount = 0
        lastDeliveredItemTime = .invalid
        nextStallRecoveryTime = 0
        resumeFrameDriverIfNeeded()

        // The first `copyPixelBuffer` attempt right after attach often
        // races decoder init (especially on HEVC 10-bit / HDR), and
        // returns `nil` until something flushes the output sequence —
        // which normally only happens on the next loop or seek. Watch
        // for `.readyToPlay` and explicitly request a media-data-change
        // notification so the decoder is forced to hand over the first
        // frame as soon as it's available.
        if item.status == .readyToPlay {
            output.requestNotificationOfMediaDataChange(withAdvanceInterval: 0)
        } else {
            itemStatusObservation = item.observe(
                \.status,
                options: [.new]
            ) { [weak self, weak output] item, _ in
                guard let self, let output, item.status == .readyToPlay else {
                    return
                }
                output.requestNotificationOfMediaDataChange(withAdvanceInterval: 0)
                self.itemStatusObservation?.invalidate()
                self.itemStatusObservation = nil
            }
        }
    }

    /// Attaches the frame-driver polling loop to the player.
    /// Call once after the player is created.
    func attachPlayer(_ player: AVPlayer) {
        self.player = player
        startFrameDriver()
    }

    /// Opens a 600 ms force window after a seek and requests a delegate
    /// notification, so the texture updates even while paused. Pass the
    /// exact seek target — used directly in `outputMediaDataWillChange`.
    /// Pass `isRetry: true` for a tolerant-seek retry; suppresses
    /// `onSeekStuck` on expiry to break recovery loops.
    func forceRefresh(for seekTime: CMTime, isRetry: Bool = false) {
        mediaDataRearmCount = 0
        armedIdleNotification = false
        pendingSeekTime = seekTime
        pausedFramePull.hold(at: seekTime)
        pausedRedelivery.reset()
        forceRefreshDeadline = CACurrentMediaTime() + 0.6
        pausedSeekFastPollDeadline = forceRefreshDeadline + Self.pausedSeekSettleInterval
        forceWindowFailCount = 0
        forceWindowIsRetry = isRetry
        resumeFrameDriverIfNeeded()
        videoOutput?.requestNotificationOfMediaDataChange(withAdvanceInterval: 0)
    }

    /// Wakes the frame driver when playback begins so paused/warm players can
    /// idle at 0 Hz without missing the start of playback.
    func playbackDidStart() {
        armedIdleNotification = false
        resumeFrameDriverIfNeeded()
    }

    /// Synchronously attempts to pull a frame at `time` and push it into
    /// the Flutter texture. Returns `true` if a real `CVPixelBuffer` was
    /// delivered (which fires `onFirstFrame` on the first successful
    /// call) and resets the output's retry/refresh bookkeeping like a
    /// regular delivery would. Used by `safePreroll` to flip
    /// `DivineVideoPlayerInstance.firstFrameRendered` only when the
    /// texture actually has a buffer — otherwise Flutter would render
    /// the texture's initial empty state (black) until the async
    /// display-link path delivers one.
    @discardableResult
    func tryPullFrameNow(at time: CMTime) -> Bool {
        guard let output = videoOutput else { return false }
        var frameTime = CMTime.invalid
        guard let pixelBuffer = output.copyPixelBuffer(
            forItemTime: time,
            itemTimeForDisplay: &frameTime
        ) else {
            return false
        }
        return deliverFrame(pixelBuffer, at: time, frameTime: frameTime)
    }

    // MARK: - AVPlayerItemOutputPullDelegate

    /// Called after a seek flushes the output queue.
    ///
    /// Every warmed output reports here too, and a queued looper item is
    /// flushed when the looper prepares it. Its frames belong to a lap that
    /// has not started, so only the current output may reset the bookkeeping
    /// and re-arm; [attach] re-arms a warm output the moment it is adopted.
    func outputSequenceWasFlushed(_ output: AVPlayerItemOutput) {
        guard output === videoOutput else { return }
        frameEffects.reset()
        mediaDataRearmCount = 0
        lastDeliveredItemTime = .invalid
        (output as? AVPlayerItemVideoOutput)?
            .requestNotificationOfMediaDataChange(withAdvanceInterval: 0)
    }

    /// Fires even on a paused player — most reliable frame path after an
    /// exact seek on an `AVMutableComposition` with `AVVideoComposition`.
    ///
    /// A warmed output that is not current is ignored: copying from it at the
    /// player's time hands over the next lap's first frame while the current
    /// lap is still playing.
    func outputMediaDataWillChange(_ sender: AVPlayerItemOutput) {
        guard let videoOutput = sender as? AVPlayerItemVideoOutput,
              videoOutput === self.videoOutput else {
            return
        }
        // AVFoundation announces that frames *will* change. A slow decoder
        // may return nil on this callback and supply the buffer shortly after.
        if armedIdleNotification {
            let deadline = CACurrentMediaTime() + Self.pausedSeekSettleInterval
            if !hasDeliveredFirstFrame { firstFramePollDeadline = deadline }
            if pausedFramePull.needsTargetFrame { pausedSeekFastPollDeadline = deadline }
        }
        resumeFrameDriverIfNeeded()
        // Prefer the stored seek target; fall back to currentTime only when
        // there's no pending seek (e.g. notification from a flush).
        let targetTime: CMTime
        if pendingSeekTime.isValid {
            targetTime = pendingSeekTime
        } else if let p = player {
            targetTime = pausedFramePull.time(playing: p.timeControlStatus == .playing, clock: p.currentTime())
        } else {
            return
        }
        var frameTime = CMTime.invalid
        let pb = videoOutput.copyPixelBuffer(
            forItemTime: targetTime,
            itemTimeForDisplay: &frameTime
        )
        guard let pixelBuffer = pb else {
            mediaDataRearmCount += 1
            if mediaDataRearmCount < VideoTextureOutput.maxMediaDataRearmCount {
                videoOutput.requestNotificationOfMediaDataChange(withAdvanceInterval: 0)
            }
            return
        }
        deliverFrame(pixelBuffer, at: targetTime, frameTime: frameTime)
    }

    // MARK: - App lifecycle

    /// Pauses frame delivery into the Flutter texture while the app is
    /// backgrounded. The display link is paused so it stops polling, and
    /// `isFrameDeliveryEnabled` gates the AVFoundation-notification and
    /// preroll paths too — together they guarantee no `textureFrameAvailable`
    /// call reaches the engine while it may be tearing down its shell during
    /// suspension. Must be called on the main thread.
    func suspendFrameDelivery() {
        isFrameDeliveryEnabled = false
        needsForegroundFrame = true
        stopPausedSeekPolling()
        pauseFrameDriver()
    }

    /// Re-enables frame delivery when the app returns to the foreground.
    /// The retained `latestPixelBuffer` keeps the texture populated across
    /// the background period, so resuming does not flash black. Must be
    /// called on the main thread.
    func resumeFrameDelivery() {
        guard !isDisposed else { return }
        isFrameDeliveryEnabled = true
    }

    /// The engine may have dropped its texture while suspended. Re-publish
    /// the held buffer without waking the decoder. An unfinished seek or load
    /// still gets an opportunity to deliver the new frame.
    func restoreForegroundFrameIfNeeded() {
        guard needsForegroundFrame, isFrameDeliveryEnabled, !isDisposed else { return }
        needsForegroundFrame = false
        armedIdleNotification = false
        if latestSourceBuffer != nil {
            if hasDeliveredFirstFrame {
                registry.textureFrameAvailable(textureId)
            } else {
                publishDecodedFrame()
            }
            if !pausedFramePull.needsTargetFrame && player?.timeControlStatus != .playing { return }
        }
        firstFramePollDeadline = CACurrentMediaTime() + Self.pausedSeekSettleInterval
        if pausedFramePull.needsTargetFrame { pausedSeekFastPollDeadline = firstFramePollDeadline }
        videoOutput?.requestNotificationOfMediaDataChange(withAdvanceInterval: 0)
        pausedRedelivery.reset()
        resumeFrameDriverIfNeeded()
    }

    /// A pooled texture must stop serving the outgoing clip while the next
    /// item is still loading. Keep the registry entry and player attachment.
    func resetForReuse() {
        stopPausedSeekPolling()
        pauseFrameDriver()
        itemStatusObservation?.invalidate()
        itemStatusObservation = nil
        prewarm(items: [])
        if let videoOutput, let attachedItem {
            attachedItem.remove(videoOutput)
        }
        videoOutput = nil
        attachedItem = nil
        frameEffects.playerItem = nil
        frameEffects.reset()
        finishRefresh()
        pausedFramePull.reset()
        pausedRedelivery.reset()
        hasDeliveredFirstFrame = false
        // The outgoing clip's repaint must not hold back the next first frame.
        needsForegroundFrame = !isFrameDeliveryEnabled
        latestSourceBuffer = nil
        latestSourceTime = .invalid
        latestEffectsTimeUs = nil
        os_unfair_lock_lock(&pixelBufferLock)
        latestPixelBuffer = nil
        os_unfair_lock_unlock(&pixelBufferLock)
    }

    /// Cleans up the frame driver and unregisters the texture.
    ///
    /// Pass `unregisterTexture: false` when the owning engine is tearing
    /// down its shell (scene disconnect, app termination, view-controller
    /// dealloc). `-[FlutterEngine unregisterTexture:]` dereferences the
    /// shell exactly like `textureFrameAvailable:` does, so calling it on
    /// that path is the same EXC_BAD_ACCESS this class exists to prevent.
    /// The shell owns the texture registry and drops the entry with it, so
    /// nothing leaks by skipping the call.
    func dispose(unregisterTexture: Bool = true) {
        isDisposed = true
        isFrameDeliveryEnabled = false
        frameEffects.dispose()
        stopPausedSeekPolling()
        stopFrameDriver()
        itemStatusObservation?.invalidate()
        itemStatusObservation = nil
        if unregisterTexture {
            registry.unregisterTexture(textureId)
        }
        warmOutputs.removeAll()
        videoOutput = nil
        // The raster thread can still be calling `copyPixelBuffer()` while
        // this runs: on a teardown path `unregisterTexture` is skipped, so
        // the texture stays registered and the shell keeps calling in.
        // Every other access to the buffer takes the lock; releasing it
        // without one races that read.
        os_unfair_lock_lock(&pixelBufferLock)
        latestPixelBuffer = nil
        os_unfair_lock_unlock(&pixelBufferLock)
        onFirstFrame = nil
    }

    // MARK: - FlutterTexture

    func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
        os_unfair_lock_lock(&pixelBufferLock)
        let pixelBuffer = latestPixelBuffer
        os_unfair_lock_unlock(&pixelBufferLock)
        guard let pixelBuffer else { return nil }
        return Unmanaged.passRetained(pixelBuffer)
    }

    // MARK: - Frame driver

    #if os(iOS)
    private func startFrameDriver() {
        guard displayLink == nil else { return }
        let link = CADisplayLink(
            target: self,
            selector: #selector(onDisplayLink)
        )
        if #available(iOS 15.0, *) {
            // Short-form clips are 30-60 fps; capping below 120 Hz ProMotion
            // avoids redundant main-thread pixel-buffer polls on every vsync.
            link.preferredFrameRateRange = CAFrameRateRange(
                minimum: 30,
                maximum: 60,
                preferred: 60
            )
        }
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func pauseFrameDriver() {
        displayLink?.isPaused = true
    }

    private func stopFrameDriver() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func onDisplayLink() {
        pullAndDeliverFrame()
    }
    #elseif os(macOS)
    private func startFrameDriver() {
        guard pollTimer == nil else { return }
        // macOS < 14 has no CADisplayLink; poll at ~60 fps to match a
        // typical display refresh rate.
        pollTimer = Timer.scheduledTimer(
            withTimeInterval: 1.0 / 60.0,
            repeats: true
        ) { [weak self] _ in
            self?.pullAndDeliverFrame()
        }
    }

    private func pauseFrameDriver() {
        stopFrameDriver()
    }

    private func stopFrameDriver() {
        pollTimer?.invalidate()
        pollTimer = nil
    }
    #endif

    private func resumeFrameDriverIfNeeded() {
        guard !isDisposed, isFrameDeliveryEnabled, player != nil else { return }
        stopPausedSeekPolling()
        startFrameDriver()
        #if os(iOS)
        displayLink?.isPaused = false
        #endif
    }

    private func schedulePausedSeekPoll() {
        guard pausedSeekPollTimer == nil else { return }
        let timer = Timer(timeInterval: Self.pausedSeekProbeInterval, repeats: false) {
            [weak self] _ in
            guard let self else { return }
            self.pausedSeekPollTimer = nil
            self.pullAndDeliverFrame()
        }
        pausedSeekPollTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopPausedSeekPolling() {
        pausedSeekPollTimer?.invalidate()
        pausedSeekPollTimer = nil
    }

    /// Switches the frame effects to `configs` and, when the list changed,
    /// redraws the frame on screen with them, so a paused preview shows the
    /// change at once.
    func setFrameEffects(_ configs: [[String: Any]]) {
        frameEffects.playerItem = attachedItem
        frameEffects.onHistoryFilled = { [weak self] in self?.redrawWithEffects() }
        guard frameEffects.setEffects(configs) else { return }
        redrawWithEffects()
    }

    /// Tells the frame effects the size, in pixels, the texture shows at on
    /// screen (see `VideoFrameEffectProcessor.setShownSize`), and redraws a
    /// paused frame when that changes the size they are drawn at.
    func setFrameEffectsShownSize(_ size: CGSize?) {
        guard frameEffects.setShownSize(size) else { return }
        redrawWithEffects()
    }

    /// Draws the last decoded frame again with the current frame effects,
    /// where they were last drawn over it. Never at the frame's own time while
    /// it is held: earlier than the effects' newest frame, that counts as a
    /// jump back and throws their earlier frames away.
    private func redrawWithEffects() {
        guard let timeUs = latestEffectsTimeUs else { return }
        redrawWithEffects(atUs: timeUs)
    }

    /// Draws the last decoded frame again with the current frame effects at
    /// `timeUs`.
    private func redrawWithEffects(atUs timeUs: Int64) {
        guard !isDisposed, let source = latestSourceBuffer else { return }
        latestEffectsTimeUs = timeUs
        let shown = frameEffects.process(source, timeUs: timeUs)
        os_unfair_lock_lock(&pixelBufferLock)
        latestPixelBuffer = shown
        os_unfair_lock_unlock(&pixelBufferLock)
        guard isFrameDeliveryEnabled, !needsForegroundFrame else { return }
        registry.textureFrameAvailable(textureId)
    }

    /// Where each clip starts, in seconds, so frame effects that look back
    /// start over at every cut.
    func setClipOffsets(_ offsets: [Double]) {
        frameEffects.setClipOffsets(offsets)
    }

    /// Delivers `pixelBuffer`, the frame for `itemTime`. `frameTime` is the
    /// frame's own presentation time when known; the display tick that pulled
    /// it can lie after it. Frame effects are drawn at the time
    /// `HeldFrameEffects` picks: the frame's own, or `itemTime` once it is held
    /// or late.
    @discardableResult
    func deliverFrame(
        _ pixelBuffer: CVPixelBuffer, at itemTime: CMTime, frameTime: CMTime
    ) -> Bool {
        let time = frameTime.isValid ? frameTime : itemTime
        guard pausedFramePull.accepts(
            frameAt: frameTime, playing: player?.timeControlStatus == .playing)
        else { return false }
        mediaDataRearmCount = 0
        finishRefresh()
        // What was drawn before this frame, so read ahead of the updates below.
        let drawnUs = lastDeliveredItemTime.isValid ? latestEffectsTimeUs : nil
        let drawTimeUs = effectsTimeUs(forFrameAt: time, shownAt: itemTime, drawnUs: drawnUs)
        lastDeliveredItemTime = itemTime
        nextStallRecoveryTime = 0
        latestSourceBuffer = pixelBuffer
        latestSourceTime = time
        latestEffectsTimeUs = drawTimeUs
        var shown = pixelBuffer
        if frameEffects.isActive, let drawTimeUs {
            shown = frameEffects.process(pixelBuffer, timeUs: drawTimeUs)
        }
        os_unfair_lock_lock(&pixelBufferLock)
        latestPixelBuffer = shown
        os_unfair_lock_unlock(&pixelBufferLock)
        if isFrameDeliveryEnabled && !needsForegroundFrame { publishDecodedFrame() }
        return true
    }

    private func publishDecodedFrame() {
        PlaybackDiagnostics.shared.recordFrameDelivered()
        registry.textureFrameAvailable(textureId)
        onFrameDelivered?(latestSourceTime)
        if !hasDeliveredFirstFrame {
            hasDeliveredFirstFrame = true
            onFirstFrame?()
        }
    }

    private func finishRefresh() {
        pendingSeekTime = .invalid
        forceRefreshDeadline = 0
        forceWindowFailCount = 0
        forceWindowIsRetry = false
    }

    /// Pulls the current frame and pushes it into the Flutter texture.
    /// Driven by `CADisplayLink` on iOS and a `Timer` on macOS.
    private func pullAndDeliverFrame() {
        guard isFrameDeliveryEnabled, let output = videoOutput,
              let player, player.currentItem != nil else {
            pauseFrameDriver()
            return
        }

        let playing = player.timeControlStatus == .playing
        let itemTime = pausedFramePull.time(playing: playing, clock: player.currentTime())

        let now = CACurrentMediaTime()
        let withinForceWindow = now < forceRefreshDeadline
        defer {
            let cadence = pausedFramePull.frameCadence(
                playing: playing, hasFirstFrame: hasDeliveredFirstFrame, now: now,
                firstFrameUntil: firstFramePollDeadline, seekFastUntil: pausedSeekFastPollDeadline)
            if cadence != .displayRate {
                pauseFrameDriver()
                if cadence == .seekProbe {
                    schedulePausedSeekPoll()
                } else if !armedIdleNotification && (!hasDeliveredFirstFrame || pausedFramePull.needsTargetFrame) {
                    // A target may arrive after the final probe. Leave one
                    // wake-up with the output instead of keeping a timer alive.
                    armedIdleNotification = true
                    output.requestNotificationOfMediaDataChange(withAdvanceInterval: 0)
                }
            }
        }

        if !withinForceWindow && forceWindowFailCount > 0 {
            let stuckTime = itemTime
            let wasRetry = forceWindowIsRetry
            let stuckDeadline = forceRefreshDeadline
            forceWindowFailCount = 0
            forceWindowIsRetry = false
            // Only a queued item has a seek to retry. `stop` empties the
            // queue while a window can still be open, and an empty queue
            // reads an invalid time, which `AVPlayerItem` raises on.
            if !wasRetry, let stuckItem = player.currentItem, stuckTime.isNumeric {
                DispatchQueue.main.async { [weak self, weak stuckItem] in
                    // A frame delivery, newer seek, or reload can settle this first.
                    guard let self, let stuckItem,
                          self.forceRefreshDeadline == stuckDeadline,
                          self.player?.currentItem === stuckItem else { return }
                    self.onSeekStuck?(stuckTime)
                }
            }
        }

        // Skip `hasNewPixelBuffer(forItemTime:)` and just attempt the
        // copy. The predicate returns `false` indefinitely on some
        // sources (HEVC over `AVMutableComposition`, and progressive
        // MP4 under decode pressure) even while the player is actively
        // decoding — audio continues and time advances, but the texture
        // wedges on the last frame. `copyPixelBuffer(forItemTime:)` is
        // cheap when no new frame is ready (returns `nil`), so polling
        // it on every display-link tick costs only the call itself; a
        // sustained `nil` streak while playing triggers an explicit
        // re-prime via `recoverStalledTextureIfNeeded`.
        var frameTime = CMTime.invalid
        if let pixelBuffer = output.copyPixelBuffer(
            forItemTime: itemTime,
            itemTimeForDisplay: &frameTime
        ) {
            // The paused-frame rule first, so the redelivery check only
            // remembers a frame that reaches the texture.
            guard pausedFramePull.accepts(frameAt: frameTime, playing: playing),
                  pausedRedelivery.delivers(frameAt: frameTime, playing: playing)
            else { return }
            deliverFrame(pixelBuffer, at: itemTime, frameTime: frameTime)
        } else if withinForceWindow {
            forceWindowFailCount += 1
        } else {
            recoverStalledTextureIfNeeded(output, itemTime: itemTime)
            redrawEffectsOverHeldFrameIfNeeded(at: itemTime)
        }
    }

    /// The time frame effects are drawn at over the frame from `frameTime`,
    /// shown at `itemTime` (see `HeldFrameEffects`).
    private func effectsTimeUs(
        forFrameAt frameTime: CMTime, shownAt itemTime: CMTime, drawnUs: Int64?
    ) -> Int64? {
        guard let frameUs = frameTime.microseconds else { return nil }
        guard let itemUs = itemTime.microseconds else { return frameUs }
        return HeldFrameEffects.timeUs(frameUs: frameUs, itemUs: itemUs, drawnUs: drawnUs)
    }

    /// Keeps frame effects moving over a held frame while the output hands
    /// over nothing new, as it does on a device, at about the rate the export
    /// draws them.
    private func redrawEffectsOverHeldFrameIfNeeded(at itemTime: CMTime) {
        guard frameEffects.isActive, let player, player.rate > 0,
            lastDeliveredItemTime.isValid,
            let heldUs = latestSourceTime.microseconds,
            let drawnUs = latestEffectsTimeUs,
            let nowUs = itemTime.microseconds,
            let redrawUs = HeldFrameEffects.redrawTimeUs(
                heldUs: heldUs, drawnUs: drawnUs, nowUs: nowUs)
        else { return }
        redrawWithEffects(atUs: redrawUs)
    }

    /// Breaks the "playing but frozen" deadlock where `AVPlayerItemVideoOutput`
    /// keeps returning `nil` from `copyPixelBuffer` while the player clock
    /// keeps advancing — audio plays on, but the texture stays on the last
    /// delivered frame until the next flush (loop restart) clears it. Re-arms
    /// the output's media-data notification — the same unstick the loop flush
    /// performs in `outputSequenceWasFlushed` — as soon as the clock has
    /// demonstrably moved past `lastDeliveredItemTime`, so playback recovers
    /// mid-clip instead of only on the next loop.
    ///
    /// Gated so it can't fire spuriously: a paused player legitimately holds
    /// its last frame (`rate <= 0`), and a genuine buffer underrun freezes the
    /// player clock too (`itemTime` stops advancing), so neither trips it.
    /// Throttled to one re-arm per `stallRecoveryIntervalSeconds`.
    private func recoverStalledTextureIfNeeded(
        _ output: AVPlayerItemVideoOutput,
        itemTime: CMTime
    ) {
        guard let player, player.rate > 0, lastDeliveredItemTime.isValid
        else { return }
        let advanced = CMTimeGetSeconds(itemTime)
            - CMTimeGetSeconds(lastDeliveredItemTime)
        guard advanced > VideoTextureOutput.stalledTextureAdvanceSeconds
        else { return }
        let now = CACurrentMediaTime()
        guard now >= nextStallRecoveryTime else { return }
        nextStallRecoveryTime =
            now + VideoTextureOutput.stallRecoveryIntervalSeconds
        mediaDataRearmCount = 0
        output.requestNotificationOfMediaDataChange(withAdvanceInterval: 0)
    }
}
