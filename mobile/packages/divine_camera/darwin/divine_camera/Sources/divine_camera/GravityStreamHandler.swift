// ABOUTME: Streams the direction of gravity to Dart for the viewfinder level
// ABOUTME: Core Motion device motion, mapped onto the interface orientation

#if os(iOS)
import CoreMotion
import Flutter
import UIKit

/// Sends gravity as `[x, y, z]` in screen coordinates (x right, y up, z out
/// of the screen) over the `divine_camera/gravity` event channel.
///
/// Device motion runs only while Dart listens and the app is active: iOS
/// stops delivering it to a suspended app anyway, and stopping it on
/// resign-active keeps the sensors off behind Control Center or a call.
final class GravityStreamHandler: NSObject, FlutterStreamHandler {
    /// About 30 readings a second, the camera's frame rate.
    private static let updateInterval: TimeInterval = 1.0 / 30.0

    private let motionManager = CMMotionManager()
    private var eventSink: FlutterEventSink?
    private var observers: [NSObjectProtocol] = []

    func onListen(
        withArguments arguments: Any?,
        eventSink events: @escaping FlutterEventSink
    ) -> FlutterError? {
        guard motionManager.isDeviceMotionAvailable else {
            return FlutterError(
                code: "unavailable",
                message: "Device motion is not available",
                details: nil
            )
        }
        eventSink = events
        let center = NotificationCenter.default
        observers = [
            center.addObserver(
                forName: UIApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in self?.startUpdates() },
            center.addObserver(
                forName: UIApplication.willResignActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in self?.motionManager.stopDeviceMotionUpdates() },
        ]
        if UIApplication.shared.applicationState == .active {
            startUpdates()
        }
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        motionManager.stopDeviceMotionUpdates()
        eventSink = nil
        return nil
    }

    private func startUpdates() {
        guard eventSink != nil, !motionManager.isDeviceMotionActive else { return }
        motionManager.deviceMotionUpdateInterval = Self.updateInterval
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let sink = self.eventSink, let gravity = motion?.gravity else {
                return
            }
            let (x, y) = Self.screenAxes(
                x: gravity.x,
                y: gravity.y,
                orientation: Self.interfaceOrientation()
            )
            sink([x, y, gravity.z])
        }
    }

    /// Core Motion reports gravity against the device held in portrait. On
    /// an iPad the interface can be turned, so the screen's axes are the
    /// device's rotated by the interface orientation.
    static func screenAxes(
        x: Double,
        y: Double,
        orientation: UIInterfaceOrientation
    ) -> (Double, Double) {
        switch orientation {
        case .portraitUpsideDown:
            return (-x, -y)
        case .landscapeLeft:
            // The device turned clockwise: its top points right.
            return (y, -x)
        case .landscapeRight:
            // The device turned counterclockwise: its top points left.
            return (-y, x)
        default:
            return (x, y)
        }
    }

    private static func interfaceOrientation() -> UIInterfaceOrientation {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        return scene?.interfaceOrientation ?? .portrait
    }
}
#endif
