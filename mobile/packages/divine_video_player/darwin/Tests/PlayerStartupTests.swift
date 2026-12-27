import AVFoundation
import CoreMedia
import CoreVideo
@preconcurrency import FlutterMacOS
import Foundation

@main
enum PlayerStartupTests {
    static func main() {
        let mp4 = FileManager.default.temporaryDirectory
            .appendingPathComponent("player_startup_test_\(UUID().uuidString).mp4")
        try! makeTestMP4(at: mp4)

        Task { @MainActor in
            defer { try? FileManager.default.removeItem(at: mp4) }
            await configuresLoopingAndVolumeBeforeSetClips(mp4: mp4)
            await repeatedSetLoopingIsANoOp(mp4: mp4)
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
            abs((instance.debugPlayerVolume ?? -1) - 0.25) < 0.001,
            "pre-setClips volume should be applied to the created player, got \(String(describing: instance.debugPlayerVolume))"
        )
        precondition(
            instance.playbackDiagnosticState.pendingLoads == 0,
            "pendingLoads should settle to 0"
        )
    }

    @MainActor
    static func repeatedSetLoopingIsANoOp(mp4: URL) async {
        let messenger = TestBinaryMessenger()
        let instance = DivineVideoPlayerInstance(
            messenger: messenger,
            playerId: 102,
            debugLabel: "idempotent-loop-test",
            bufferProfile: .feed,
            requiresExplicitPlayback: false
        )
        defer { instance.dispose() }

        let channel = "divine_video_player/player_102"
        _ = await messenger.invoke(channel: channel, method: "setLooping", arguments: ["looping": true])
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
        precondition(instance.debugQueueConfigurationCount == 1)

        // A redundant setLooping(true) must be a no-op without rebuilding the
        // AVPlayerLooper queue, while toggling to false must rebuild it once.
        _ = await messenger.invoke(channel: channel, method: "setLooping", arguments: ["looping": true])
        precondition(
            instance.debugQueueConfigurationCount == 1,
            "redundant setLooping(true) rebuilt the queue (\(instance.debugQueueConfigurationCount) times)"
        )

        _ = await messenger.invoke(channel: channel, method: "setLooping", arguments: ["looping": false])
        precondition(
            instance.debugQueueConfigurationCount == 2,
            "toggling looping to false should rebuild the queue once, got \(instance.debugQueueConfigurationCount)"
        )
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

        var offset = 0
        while offset < 44100 {
            while !audioInput.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.001) }
            let count = min(1024, 44100 - offset)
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
