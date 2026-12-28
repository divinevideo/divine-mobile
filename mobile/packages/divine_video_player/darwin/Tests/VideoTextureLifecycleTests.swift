import AVFoundation
import FlutterMacOS

@main
enum VideoTextureLifecycleTests {
    static func main() {
        restoresAnAlreadyPublishedFrame()
        restoresTheFirstFrameDecodedWhileHidden(afterResume: false)
        restoresTheFirstFrameDecodedWhileHidden(afterResume: true)
        ignoresThePreviousAttachmentOnRestore(prewarmed: false)
        ignoresThePreviousAttachmentOnRestore(prewarmed: true)
        publishesTheFirstFrameOfAReusedHiddenTexture()
        print("Texture foreground delivery tests passed")
    }

    static func restoresAnAlreadyPublishedFrame() {
        let registry = CountingRegistry()
        var firstFrames = 0
        let output = VideoTextureOutput(registry: registry) { firstFrames += 1 }
        output.attach(to: AVPlayerItem(asset: AVMutableComposition()))
        precondition(output.deliverFrame(buffer(), at: .zero, frameTime: .zero))
        precondition(registry.frames == 1 && firstFrames == 1)

        output.suspendFrameDelivery()
        output.resumeFrameDelivery()
        precondition(registry.frames == 1, "a hidden surface must stay idle on foreground")
        output.restoreForegroundFrameIfNeeded()
        precondition(registry.frames == 2 && firstFrames == 1, "repaint the frame already announced")
        output.restoreForegroundFrameIfNeeded()
        precondition(registry.frames == 2, "one repaint per suspension")

        output.suspendFrameDelivery()
        output.dispose()
        output.resumeFrameDelivery()
        output.restoreForegroundFrameIfNeeded()
        precondition(registry.frames == 2, "disposed textures must never repaint")
    }

    static func restoresTheFirstFrameDecodedWhileHidden(afterResume: Bool) {
        let registry = CountingRegistry()
        var firstFrames = 0
        let output = VideoTextureOutput(registry: registry) { firstFrames += 1 }
        defer { output.dispose() }
        let item = AVPlayerItem(asset: AVMutableComposition())
        let player = AVPlayer(playerItem: item)
        output.attachPlayer(player)
        output.attach(to: item)
        output.suspendFrameDelivery()
        if afterResume { output.resumeFrameDelivery() }
        precondition(output.deliverFrame(buffer(), at: .zero, frameTime: .zero))
        if !afterResume { output.resumeFrameDelivery() }
        precondition(registry.frames == 0 && firstFrames == 0)

        output.restoreForegroundFrameIfNeeded()
        precondition(registry.frames == 1 && firstFrames == 1, "publish the retained first frame on activation")
        output.restoreForegroundFrameIfNeeded()
        precondition(registry.frames == 1 && firstFrames == 1)
    }

    static func ignoresThePreviousAttachmentOnRestore(prewarmed: Bool) {
        let registry = CountingRegistry()
        var firstFrames = 0
        let output = VideoTextureOutput(registry: registry) { firstFrames += 1 }
        defer { output.dispose() }
        let prior = AVPlayerItem(asset: AVMutableComposition())
        let replacement = AVPlayerItem(asset: AVMutableComposition())
        if prewarmed { output.prewarm(items: [prior, replacement]) }
        output.attach(to: prior)
        output.suspendFrameDelivery()
        precondition(output.deliverFrame(buffer(), at: .zero, frameTime: .zero))
        output.attach(to: replacement)
        output.resumeFrameDelivery()
        output.restoreForegroundFrameIfNeeded()
        precondition(registry.frames == 0 && firstFrames == 0, "the replaced attachment cannot clear the loader")
        let current = buffer()
        precondition(output.deliverFrame(current, at: .zero, frameTime: .zero))
        precondition(registry.frames == 1 && firstFrames == 1)
        precondition(output.copyPixelBuffer()?.takeRetainedValue() === current)
    }

    static func publishesTheFirstFrameOfAReusedHiddenTexture() {
        let registry = CountingRegistry()
        var firstFrames = 0
        let output = VideoTextureOutput(registry: registry) { firstFrames += 1 }
        defer { output.dispose() }
        output.attach(to: AVPlayerItem(asset: AVMutableComposition()))
        precondition(output.deliverFrame(buffer(), at: .zero, frameTime: .zero))
        output.suspendFrameDelivery()
        output.resumeFrameDelivery()

        output.resetForReuse()
        precondition(output.copyPixelBuffer() == nil, "reuse must drop the outgoing picture")
        output.attach(to: AVPlayerItem(asset: AVMutableComposition()))
        precondition(output.deliverFrame(buffer(), at: .zero, frameTime: .zero))
        precondition(registry.frames == 2 && firstFrames == 2, "a preload must announce its first frame")

        output.suspendFrameDelivery()
        output.resetForReuse()
        output.attach(to: AVPlayerItem(asset: AVMutableComposition()))
        precondition(output.deliverFrame(buffer(), at: .zero, frameTime: .zero))
        precondition(registry.frames == 2 && firstFrames == 2, "reuse must stay silent in the background")
    }

    static func buffer() -> CVPixelBuffer {
        var buffer: CVPixelBuffer?
        precondition(CVPixelBufferCreate(nil, 2, 2, kCVPixelFormatType_32BGRA, nil, &buffer) == kCVReturnSuccess)
        return buffer!
    }
}

private final class CountingRegistry: NSObject, FlutterTextureRegistry {
    var frames = 0
    func register(_ texture: FlutterTexture) -> Int64 { 7 }
    func textureFrameAvailable(_ textureId: Int64) {
        precondition(textureId == 7)
        frames += 1
    }
    func unregisterTexture(_ textureId: Int64) {}
}
