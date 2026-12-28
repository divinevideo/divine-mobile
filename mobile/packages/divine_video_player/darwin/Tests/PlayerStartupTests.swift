import AVFoundation
import CoreMedia
import CoreVideo
@preconcurrency import FlutterMacOS
import Foundation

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
