import AVFoundation
import CoreMedia
import CoreVideo
@preconcurrency import FlutterMacOS
import Foundation
import Network

@main
enum PlayerStartupTests {
    static func main() {
        // A stalled encoder or an unanswered call would hold the CI job open.
        Thread.detachNewThread {
            Thread.sleep(forTimeInterval: 30)
            print("Player startup tests timed out after 30 s")
            exit(1)
        }
        let mp4 = FileManager.default.temporaryDirectory
            .appendingPathComponent("player_startup_test_\(UUID().uuidString).mp4")
        try! makeTestMP4(at: mp4)

        Task { @MainActor in
            await configuresLoopingAndVolumeBeforeSetClips(mp4: mp4)
            await prerollsEveryLoadExceptALoopingFeedClip(mp4: mp4)
            await resetForReusePreservesPlayerAndUpdatesSourceEpoch(mp4: mp4)
            await truncatedLoopingMP4ReportsErrorInsteadOfFreezing(validMP4: mp4)
            await droppedLoadsStopWaitingForTheServer(mp4: mp4)
            // exit(0) would skip a defer.
            try? FileManager.default.removeItem(at: mp4)
            print("Player startup tests passed")
            exit(0)
        }
        RunLoop.main.run()
    }

    @MainActor
    static func configuresLoopingAndVolumeBeforeSetClips(mp4: URL) async {
        let messenger = TestBinaryMessenger()
        let instance = DivineVideoPlayerInstance(
            messenger: messenger,
            playerId: 101,
            debugLabel: "startup-test",
            bufferProfile: .feed,
            requiresExplicitPlayback: false
        )
        defer { instance.dispose() }

        let channel = "divine_video_player/player_101"
        _ = await messenger.invoke(channel: channel, method: "setLooping", arguments: ["looping": true])
        _ = await messenger.invoke(channel: channel, method: "setVolume", arguments: ["volume": 0.25])
        let setClipsReply = await messenger.invoke(
            channel: channel,
            method: "setClips",
            arguments: [
                "clips": [[
                    "uri": mp4.path,
                    "trimToCommonTrackEnd": true,
                ]],
            ]
        )
        precondition(!(setClipsReply is FlutterError), "setClips failed: \(String(describing: setClipsReply))")
        precondition(instance.playbackDiagnosticState.hasPlayer, "player should be created")
        precondition(
            instance.debugQueueConfigurationCount == 1,
            "setting looping before setClips should configure the queue once, got \(instance.debugQueueConfigurationCount)"
        )
        precondition(
            ((instance.getPlayer() as? AVQueuePlayer)?.items().count ?? 0) > 1,
            "looping set before setClips should queue the clip's next laps"
        )
        let lapEnd = try? await instance.getPlayer()?.currentItem?.asset.load(.duration).seconds
        precondition(
            abs((lapEnd ?? 0) - 1) < 0.01,
            "a lap should end with the shorter track, got \(String(describing: lapEnd)) s"
        )
        let volume = instance.getPlayer()?.volume
        precondition(
            abs((volume ?? -1) - 0.25) < 0.001,
            "pre-setClips volume should be applied to the created player, got \(String(describing: volume))"
        )
        precondition(
            instance.playbackDiagnosticState.pendingLoads == 0,
            "pendingLoads should settle to 0"
        )
        precondition(
            instance.debugPrerollCount == 0,
            "a looping feed clip should load without a preroll, got \(instance.debugPrerollCount)"
        )
        _ = await messenger.invoke(channel: channel, method: "seekTo", arguments: ["positionMs": 500])
        precondition(
            instance.debugPrerollCount == 1,
            "a paused seek should still preroll once, got \(instance.debugPrerollCount)"
        )
    }

    @MainActor
    static func prerollsEveryLoadExceptALoopingFeedClip(mp4: URL) async {
        for (profile, looping) in [(PlayerBufferProfile.feed, false), (.full, true)] {
            let messenger = TestBinaryMessenger()
            let instance = DivineVideoPlayerInstance(
                messenger: messenger,
                playerId: 102,
                debugLabel: "startup-test",
                bufferProfile: profile,
                requiresExplicitPlayback: false
            )
            defer { instance.dispose() }

            let channel = "divine_video_player/player_102"
            _ = await messenger.invoke(channel: channel, method: "setLooping", arguments: ["looping": looping])
            _ = await messenger.invoke(channel: channel, method: "setClips", arguments: ["clips": [["uri": mp4.path]]])
            precondition(
                instance.debugPrerollCount == 1,
                "a load should preroll once (\(profile), looping \(looping)), got \(instance.debugPrerollCount)"
            )
        }
    }

    @MainActor
    static func resetForReusePreservesPlayerAndUpdatesSourceEpoch(mp4: URL) async {
        let messenger = TestBinaryMessenger()
        let instance = DivineVideoPlayerInstance(
            messenger: messenger,
            playerId: 103,
            debugLabel: "reuse-test",
            bufferProfile: .feed,
            requiresExplicitPlayback: false
        )
        defer { instance.dispose() }

        let channel = "divine_video_player/player_103"
        let registry = TestTextureRegistry()
        let textureId = instance.enableTextureOutput(registry: registry)
        _ = await messenger.invoke(channel: channel, method: "setLooping", arguments: ["looping": true])
        let firstReply = await messenger.invoke(
            channel: channel,
            method: "setClips",
            arguments: [
                "clips": [["uri": mp4.path, "trimToCommonTrackEnd": true]],
                "sourceEpoch": 0,
            ]
        )
        precondition(!(firstReply is FlutterError), "first setClips failed: \(String(describing: firstReply))")
        let initialPlayer = instance.getPlayer()
        precondition(initialPlayer != nil, "player should exist after initial load")
        let outgoing = (initialPlayer as! AVQueuePlayer).items()
        let texture = instance.textureOutput!
        var buffer: CVPixelBuffer?
        precondition(CVPixelBufferCreate(nil, 2, 2, kCVPixelFormatType_32BGRA, nil, &buffer) == kCVReturnSuccess)
        precondition(texture.deliverFrame(buffer!, at: .zero, frameTime: .invalid))
        precondition(texture.copyPixelBuffer()?.takeRetainedValue() != nil)
        precondition(outgoing.contains { !$0.outputs.isEmpty })

        var emittedEvents: [[String: Any]] = []
        _ = instance.onListen(withArguments: nil) { event in
            if let dict = event as? [String: Any] {
                emittedEvents.append(dict)
            }
        }

        _ = await messenger.invoke(channel: channel, method: "resetForReuse", arguments: nil)
        precondition(texture.copyPixelBuffer() == nil, "reset must discard the outgoing frame")
        precondition(outgoing.allSatisfy { $0.outputs.isEmpty }, "reset must detach the old outputs")
        precondition(instance.textureOutput?.textureId == textureId && !registry.unregistered)
        precondition(
            instance.getPlayer() === initialPlayer,
            "resetForReuse must keep the AVQueuePlayer alive for reuse"
        )
        precondition(
            ((instance.getPlayer() as? AVQueuePlayer)?.items().isEmpty ?? false),
            "resetForReuse must drain queued items from the outgoing clip"
        )

        let secondReply = await messenger.invoke(
            channel: channel,
            method: "setClips",
            arguments: [
                "clips": [["uri": mp4.path, "trimToCommonTrackEnd": true]],
                "sourceEpoch": 2,
            ]
        )
        precondition(!(secondReply is FlutterError), "second setClips failed: \(String(describing: secondReply))")
        precondition(
            instance.getPlayer() === initialPlayer,
            "reused load must keep the same AVQueuePlayer instance"
        )
        let latestEpoch = emittedEvents.last?["sourceEpoch"] as? Int
        precondition(
            latestEpoch == 2,
            "reused load must echo sourceEpoch=2 in state updates, got \(String(describing: latestEpoch))"
        )
        _ = await messenger.invoke(channel: channel, method: "resetForReuse", arguments: nil)
        let failure = await messenger.invoke(
            channel: channel,
            method: "setClips",
            arguments: [
                "clips": [["uri": mp4.path + ".missing"]],
                "sourceEpoch": 3,
            ]
        )
        precondition(failure is FlutterError)
        precondition(emittedEvents.last?["status"] as? String == "error")
        precondition(emittedEvents.last?["sourceEpoch"] as? Int == 3, "the failed load must report its own epoch")
    }

    @MainActor
    static func truncatedLoopingMP4ReportsErrorInsteadOfFreezing(validMP4: URL) async {
        let fullMP4 = FileManager.default.temporaryDirectory
            .appendingPathComponent("player_startup_full_\(UUID().uuidString).mp4")
        let truncatedMP4 = FileManager.default.temporaryDirectory
            .appendingPathComponent("player_startup_truncated_\(UUID().uuidString).mp4")
        defer {
            try? FileManager.default.removeItem(at: fullMP4)
            try? FileManager.default.removeItem(at: truncatedMP4)
        }
        try! makeFastStartTestMP4(at: fullMP4, durationSeconds: 6)
        let fullBytes = try! Data(contentsOf: fullMP4)
        // Keep the moov index at the front and only the first 40% of media data
        // so the asset opens cleanly but AVPlayerLooper fails mid-playback.
        try! fullBytes.prefix((fullBytes.count * 2) / 5).write(to: truncatedMP4)

        let messenger = TestBinaryMessenger()
        let instance = DivineVideoPlayerInstance(
            messenger: messenger,
            playerId: 104,
            debugLabel: "truncated-looper-test",
            bufferProfile: .feed,
            requiresExplicitPlayback: false
        )
        instance.hostAllowsPlayback = { true }
        defer { instance.dispose() }

        var emittedEvents: [[String: Any]] = []
        _ = instance.onListen(withArguments: nil) { event in
            if let dict = event as? [String: Any] {
                emittedEvents.append(dict)
            }
        }

        let channel = "divine_video_player/player_104"
        _ = await messenger.invoke(channel: channel, method: "setLooping", arguments: ["looping": true])
        let loadReply = await messenger.invoke(
            channel: channel,
            method: "setClips",
            arguments: ["clips": [["uri": truncatedMP4.path]]]
        )
        // Truncated fast-start MP4 opens cleanly in setClips (moov is intact)
        // and then fails mid-playback on AVPlayerLooper (-11880).
        precondition(
            !(loadReply is FlutterError),
            "truncated fast-start MP4 should open cleanly before failing on playback, got \(String(describing: loadReply))"
        )
        _ = await messenger.invoke(channel: channel, method: "play", arguments: nil)
        let deadline = Date().addingTimeInterval(8)
        while Date() < deadline {
            if emittedEvents.last?["status"] as? String == "error" { break }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }

        let errorEvent = emittedEvents.last(where: { ($0["status"] as? String) == "error" })
        precondition(
            errorEvent != nil,
            "truncated looping MP4 must emit status=error, last event: \(String(describing: emittedEvents.last))"
        )
        precondition(
            (emittedEvents.last?["status"] as? String) == "error",
            "status must stay error after looper failure, got \(String(describing: emittedEvents.last))"
        )
        precondition(
            !((errorEvent?["errorMessage"] as? String) ?? "").isEmpty,
            "looper failure must report a non-empty errorMessage"
        )
        precondition(
            !((errorEvent?["errorCode"] as? String) ?? "").isEmpty,
            "looper failure must report a non-empty errorCode"
        )

        // Loading a valid clip afterwards must clear the error and recover.
        let recoverReply = await messenger.invoke(
            channel: channel,
            method: "setClips",
            arguments: ["clips": [["uri": validMP4.path]]]
        )
        precondition(!(recoverReply is FlutterError), "recovery setClips failed: \(String(describing: recoverReply))")
        precondition(
            emittedEvents.last?["status"] as? String != "error",
            "valid replacement clip must clear previous looper error, got \(String(describing: emittedEvents.last))"
        )

        // Stopping right after loading a truncated clip must suppress any late
        // looper failure queued from the stopped clip.
        let stopInstance = DivineVideoPlayerInstance(
            messenger: messenger,
            playerId: 105,
            debugLabel: "truncated-looper-stop-test",
            bufferProfile: .feed,
            requiresExplicitPlayback: false
        )
        stopInstance.hostAllowsPlayback = { true }
        defer { stopInstance.dispose() }
        var stopEvents: [[String: Any]] = []
        _ = stopInstance.onListen(withArguments: nil) { event in
            if let dict = event as? [String: Any] {
                stopEvents.append(dict)
            }
        }
        let stopChannel = "divine_video_player/player_105"
        _ = await messenger.invoke(channel: stopChannel, method: "setLooping", arguments: ["looping": true])
        _ = await messenger.invoke(
            channel: stopChannel,
            method: "setClips",
            arguments: ["clips": [["uri": truncatedMP4.path]]]
        )
        _ = await messenger.invoke(channel: stopChannel, method: "stop", arguments: nil)
        try? await Task.sleep(nanoseconds: 500_000_000)
        precondition(
            stopEvents.last?["status"] as? String == "idle",
            "stop must not be overwritten by a stale looper failure, got \(String(describing: stopEvents.last))"
        )
    }

    /// A swipe drops a player whose video may still be opening. That load has
    /// to end there: left running, it takes bandwidth from the video the viewer
    /// stopped on, and a server that never answers keeps it for a minute.
    @MainActor
    static func droppedLoadsStopWaitingForTheServer(mp4: URL) async {
        let server = SilentServer()
        defer { server.stop() }
        // The .mp4 loads through CachingAssetLoader, the .m3u8 straight from
        // its asset.
        for file in ["clip.mp4", "clip.m3u8"] {
            for drop in ["dispose", "resetForReuse", "stop", "setClips"] {
                let messenger = TestBinaryMessenger()
                let instance = DivineVideoPlayerInstance(
                    messenger: messenger,
                    playerId: 106,
                    debugLabel: "dropped-load-test",
                    bufferProfile: .feed,
                    requiresExplicitPlayback: false
                )
                defer { instance.dispose() }
                let channel = "divine_video_player/player_106"
                let path = "/\(drop)/\(file)"
                var reply: Any?
                Task { @MainActor in
                    reply = await messenger.invoke(
                        channel: channel,
                        method: "setClips",
                        arguments: ["clips": [[
                            "uri": "http://127.0.0.1:\(server.port)\(path)",
                            "trimToCommonTrackEnd": true,
                        ]]]
                    )
                }
                await wait("\(path) is requested") { server.isWaiting(for: path) }
                precondition(instance.playbackDiagnosticState.pendingLoads == 1)

                switch drop {
                case "dispose":
                    instance.dispose()
                case "setClips":
                    let next = await messenger.invoke(
                        channel: channel, method: drop, arguments: ["clips": [["uri": mp4.path]]]
                    )
                    precondition(!(next is FlutterError), "the newer load failed: \(String(describing: next))")
                default:
                    _ = await messenger.invoke(channel: channel, method: drop, arguments: nil)
                }

                await wait("the load dropped by \(drop) is answered (\(file))") { reply != nil }
                precondition(
                    (reply as? FlutterError)?.code == "CANCELLED",
                    "a load dropped by \(drop) should answer CANCELLED, got \(String(describing: reply))"
                )
                precondition(instance.playbackDiagnosticState.pendingLoads == 0)
                // AVFoundation closes the connections of its own loads later.
                if file == "clip.mp4" {
                    await wait("the download dropped by \(drop) closes") { !server.isWaiting(for: path) }
                }
            }
        }
    }

    @MainActor
    private static func wait(_ description: String, until condition: () -> Bool) async {
        let deadline = Date().addingTimeInterval(5)
        while !condition() {
            precondition(Date() < deadline, "timed out: \(description)")
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
    }

    static func makeFastStartTestMP4(at url: URL, durationSeconds: Int) throws {
        try? FileManager.default.removeItem(at: url)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        writer.shouldOptimizeForNetworkUse = true
        let videoInput = AVAssetWriterInput(
            mediaType: .video,
            outputSettings: [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: 160,
                AVVideoHeightKey: 160,
                AVVideoCompressionPropertiesKey: [
                    AVVideoAverageBitRateKey: 300_000,
                    AVVideoMaxKeyFrameIntervalKey: 30,
                ],
            ]
        )
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: videoInput,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: 160,
                kCVPixelBufferHeightKey as String: 160,
            ]
        )
        let audioInput = AVAssetWriterInput(
            mediaType: .audio,
            outputSettings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderBitRateKey: 64000,
            ]
        )
        writer.add(videoInput)
        writer.add(audioInput)
        precondition(writer.startWriting())
        writer.startSession(atSourceTime: .zero)

        var pb: CVPixelBuffer?
        precondition(CVPixelBufferCreate(nil, 160, 160, kCVPixelFormatType_32BGRA, nil, &pb) == kCVReturnSuccess)
        let frameBuffer = pb!

        var asbd = AudioStreamBasicDescription(
            mSampleRate: 44100,
            mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked,
            mBytesPerPacket: 2,
            mFramesPerPacket: 1,
            mBytesPerFrame: 2,
            mChannelsPerFrame: 1,
            mBitsPerChannel: 16,
            mReserved: 0
        )
        var formatDesc: CMAudioFormatDescription?
        precondition(CMAudioFormatDescriptionCreate(
            allocator: nil,
            asbd: &asbd,
            layoutSize: 0,
            layout: nil,
            magicCookieSize: 0,
            magicCookie: nil,
            extensions: nil,
            formatDescriptionOut: &formatDesc
        ) == noErr)

        let totalFrames = durationSeconds * 30
        let totalAudioSamples = durationSeconds * 44100
        var videoIndex = 0
        var audioOffset = 0
        var lcg: UInt32 = 0x12345678
        while videoIndex < totalFrames || audioOffset < totalAudioSamples {
            var wrote = false
            if videoIndex < totalFrames && videoInput.isReadyForMoreMediaData {
                // Pseudo-random pixels keep H.264 bitrate spread across the full
                // file so truncating to 40% removes real sample data and
                // triggers AVPlayerLooper -11880.
                CVPixelBufferLockBaseAddress(frameBuffer, [])
                if let base = CVPixelBufferGetBaseAddress(frameBuffer)?
                    .assumingMemoryBound(to: UInt32.self)
                {
                    let count = CVPixelBufferGetDataSize(frameBuffer) / 4
                    for j in 0..<count {
                        lcg = lcg &* 1664525 &+ 1013904223
                        base[j] = lcg | 0xFF000000
                    }
                }
                CVPixelBufferUnlockBaseAddress(frameBuffer, [])
                adaptor.append(
                    frameBuffer,
                    withPresentationTime: CMTime(value: CMTimeValue(videoIndex), timescale: 30)
                )
                videoIndex += 1
                if videoIndex == totalFrames { videoInput.markAsFinished() }
                wrote = true
            }
            if audioOffset < totalAudioSamples && audioInput.isReadyForMoreMediaData {
                let count = min(1024, totalAudioSamples - audioOffset)
                let byteLen = count * 2
                var blockBuf: CMBlockBuffer?
                precondition(CMBlockBufferCreateWithMemoryBlock(
                    allocator: nil, memoryBlock: nil, blockLength: byteLen,
                    blockAllocator: nil, customBlockSource: nil, offsetToData: 0,
                    dataLength: byteLen, flags: 0, blockBufferOut: &blockBuf
                ) == noErr)
                precondition(CMBlockBufferFillDataBytes(
                    with: 0, blockBuffer: blockBuf!, offsetIntoDestination: 0, dataLength: byteLen
                ) == noErr)
                var sampleBuf: CMSampleBuffer?
                var timing = CMSampleTimingInfo(
                    duration: CMTime(value: 1, timescale: 44100),
                    presentationTimeStamp: CMTime(value: CMTimeValue(audioOffset), timescale: 44100),
                    decodeTimeStamp: .invalid
                )
                precondition(CMSampleBufferCreate(
                    allocator: nil, dataBuffer: blockBuf, dataReady: true,
                    makeDataReadyCallback: nil, refcon: nil, formatDescription: formatDesc,
                    sampleCount: count, sampleTimingEntryCount: 1, sampleTimingArray: &timing,
                    sampleSizeEntryCount: 0, sampleSizeArray: nil, sampleBufferOut: &sampleBuf
                ) == noErr)
                audioInput.append(sampleBuf!)
                audioOffset += count
                if audioOffset == totalAudioSamples { audioInput.markAsFinished() }
                wrote = true
            }
            if !wrote {
                Thread.sleep(forTimeInterval: 0.001)
            }
        }
        let sem = DispatchSemaphore(value: 0)
        writer.finishWriting { sem.signal() }
        sem.wait()
        precondition(writer.status == .completed, "fast-start writer failed: \(String(describing: writer.error))")
    }

    static func makeTestMP4(at url: URL) throws {
        try? FileManager.default.removeItem(at: url)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let videoInput = AVAssetWriterInput(
            mediaType: .video,
            outputSettings: [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: 160,
                AVVideoHeightKey: 160,
            ]
        )
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: videoInput,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: 160,
                kCVPixelBufferHeightKey as String: 160,
            ]
        )
        writer.add(videoInput)

        let audioInput = AVAssetWriterInput(
            mediaType: .audio,
            outputSettings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1,
                AVEncoderBitRateKey: 64000,
            ]
        )
        writer.add(audioInput)

        precondition(writer.startWriting())
        writer.startSession(atSourceTime: .zero)

        var pb: CVPixelBuffer?
        precondition(CVPixelBufferCreate(nil, 160, 160, kCVPixelFormatType_32BGRA, nil, &pb) == kCVReturnSuccess)
        let frameBuffer = pb!
        for i in 0..<30 {
            while !videoInput.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.001) }
            adaptor.append(frameBuffer, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: 30))
        }
        videoInput.markAsFinished()

        var asbd = AudioStreamBasicDescription(
            mSampleRate: 44100,
            mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked,
            mBytesPerPacket: 2,
            mFramesPerPacket: 1,
            mBytesPerFrame: 2,
            mChannelsPerFrame: 1,
            mBitsPerChannel: 16,
            mReserved: 0
        )
        var formatDesc: CMAudioFormatDescription?
        precondition(CMAudioFormatDescriptionCreate(
            allocator: nil,
            asbd: &asbd,
            layoutSize: 0,
            layout: nil,
            magicCookieSize: 0,
            magicCookie: nil,
            extensions: nil,
            formatDescriptionOut: &formatDesc
        ) == noErr)

        // Longer than the 1 s picture, so the lap has to be trimmed.
        let audioSamples = 48_000
        var offset = 0
        while offset < audioSamples {
            while !audioInput.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.001) }
            let count = min(1024, audioSamples - offset)
            let byteLen = count * 2
            var blockBuf: CMBlockBuffer?
            precondition(CMBlockBufferCreateWithMemoryBlock(
                allocator: nil, memoryBlock: nil, blockLength: byteLen,
                blockAllocator: nil, customBlockSource: nil, offsetToData: 0,
                dataLength: byteLen, flags: 0, blockBufferOut: &blockBuf
            ) == noErr)
            precondition(CMBlockBufferFillDataBytes(with: 0, blockBuffer: blockBuf!, offsetIntoDestination: 0, dataLength: byteLen) == noErr)
            var sampleBuf: CMSampleBuffer?
            var timing = CMSampleTimingInfo(
                duration: CMTime(value: 1, timescale: 44100),
                presentationTimeStamp: CMTime(value: CMTimeValue(offset), timescale: 44100),
                decodeTimeStamp: .invalid
            )
            precondition(CMSampleBufferCreate(
                allocator: nil, dataBuffer: blockBuf, dataReady: true,
                makeDataReadyCallback: nil, refcon: nil, formatDescription: formatDesc,
                sampleCount: count, sampleTimingEntryCount: 1, sampleTimingArray: &timing,
                sampleSizeEntryCount: 0, sampleSizeArray: nil, sampleBufferOut: &sampleBuf
            ) == noErr)
            audioInput.append(sampleBuf!)
            offset += count
        }
        audioInput.markAsFinished()

        let sem = DispatchSemaphore(value: 0)
        writer.finishWriting { sem.signal() }
        sem.wait()
        precondition(writer.status == .completed, "writer failed: \(String(describing: writer.error))")
    }
}

/// Accepts every request and never answers it.
private final class SilentServer: @unchecked Sendable {
    private(set) var port: UInt16 = 0
    private let listener: NWListener
    private let queue = DispatchQueue(label: "SilentServer")
    private var waiting: [(path: String, connection: NWConnection)] = []

    init() {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        listener = try! NWListener(using: parameters)
        let ready = DispatchSemaphore(value: 0)
        listener.stateUpdateHandler = { if case .ready = $0 { ready.signal() } }
        listener.newConnectionHandler = { [weak self] in self?.hold($0) }
        listener.start(queue: queue)
        ready.wait()
        port = listener.port!.rawValue
    }

    func isWaiting(for path: String) -> Bool {
        queue.sync { waiting.contains { $0.path == path } }
    }

    func stop() {
        listener.cancel()
        queue.sync { waiting.forEach { $0.connection.cancel() } }
    }

    private func hold(_ connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] data, _, _, _ in
            guard let self, let data else { return }
            let path = String(decoding: data, as: UTF8.self).split(separator: " ").dropFirst().first
            waiting.append((String(path ?? ""), connection))
            // Returns once the client hangs up.
            connection.receive(minimumIncompleteLength: 1, maximumLength: 1) { [weak self] _, _, _, _ in
                self?.waiting.removeAll { $0.connection === connection }
                connection.cancel()
            }
        }
    }
}

private final class TestTextureRegistry: NSObject, FlutterTextureRegistry {
    var unregistered = false
    func register(_ texture: FlutterTexture) -> Int64 { 7 }
    func textureFrameAvailable(_ textureId: Int64) {}
    func unregisterTexture(_ textureId: Int64) { unregistered = true }
}

private final class TestBinaryMessenger: NSObject, FlutterBinaryMessenger {
    private var handlers: [String: FlutterBinaryMessageHandler] = [:]

    func send(onChannel channel: String, message: Data?) {}
    func send(
        onChannel channel: String,
        message: Data?,
        binaryReply callback: FlutterBinaryReply? = nil
    ) {
        callback?(nil)
    }
    func setMessageHandlerOnChannel(
        _ channel: String,
        binaryMessageHandler handler: FlutterBinaryMessageHandler? = nil
    ) -> FlutterBinaryMessengerConnection {
        if let handler {
            handlers[channel] = handler
        } else {
            handlers.removeValue(forKey: channel)
        }
        return 0
    }
    func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {}

    func invoke(channel: String, method: String, arguments: Any?) async -> Any? {
        guard let handler = handlers[channel] else { return nil }
        let codec = FlutterStandardMethodCodec.sharedInstance()
        let encoded = codec.encode(FlutterMethodCall(methodName: method, arguments: arguments))
        return await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                handler(encoded) { reply in
                    let decoded = reply.map { codec.decodeEnvelope($0) }
                    continuation.resume(returning: decoded as Any?)
                }
            }
        }
    }
}
