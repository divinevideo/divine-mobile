import AVFoundation
import FlutterMacOS

@main
enum VideoTextureLifecycleTests {
    static func main() {
        let registry = CountingRegistry()
        let output = VideoTextureOutput(registry: registry)
        var buffer: CVPixelBuffer?
        precondition(CVPixelBufferCreate(nil, 2, 2, kCVPixelFormatType_32BGRA, nil, &buffer) == kCVReturnSuccess)
        precondition(output.deliverFrame(buffer!, at: .zero, frameTime: .zero))
        precondition(registry.frames == 1)

        output.suspendFrameDelivery()
        output.resumeFrameDelivery()
        precondition(registry.frames == 1, "a hidden surface must stay idle on foreground")
        output.restoreForegroundFrameIfNeeded()
        precondition(registry.frames == 2, "the visible surface gets its retained frame")
        output.restoreForegroundFrameIfNeeded()
        precondition(registry.frames == 2, "one repaint per suspension")

        output.suspendFrameDelivery()
        output.dispose()
        output.resumeFrameDelivery()
        output.restoreForegroundFrameIfNeeded()
        precondition(registry.frames == 2, "disposed textures must never repaint")
        print("Texture foreground delivery tests passed")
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
