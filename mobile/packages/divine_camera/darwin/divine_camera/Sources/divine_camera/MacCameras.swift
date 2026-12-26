// ABOUTME: Finds the cameras a Mac may record with: its own and an iPhone.
// ABOUTME: Rejects webcams, capture cards and virtual cameras.

#if os(macOS)
import AVFoundation
import CoreMediaIO
import IOKit.audio

/// The cameras a Mac may record with: the one built into it, and an iPhone
/// through Continuity Camera.
///
/// Divine promises that a video was filmed in Divine. A virtual camera, or a
/// capture card, can feed any picture to an app as if it were filming it. The
/// built-in camera cannot, and iOS sends an iPhone's picture straight from
/// its lens, so a Mac records with these two and no other.
enum MacCameras {
    /// Bundle identifier prefix used by Apple's camera providers.
    ///
    /// This refuses virtual cameras, not webcams: Apple's own host runs a USB
    /// webcam, so `isBuiltIn` is what keeps those out.
    private static let systemProviderPrefix = "com.apple."

    /// The cameras to record with, the built-in one first. Empty on a Mac
    /// with neither, such as a MacBook with its lid closed and no iPhone near.
    static func allowed() -> [AVCaptureDevice] {
        // Which type an iPhone reports depends on the macOS version and the
        // app's Info.plist, so the type finds it and does not identify it.
        let deviceTypes: [AVCaptureDevice.DeviceType]
        if #available(macOS 14.0, *) {
            deviceTypes = [.builtInWideAngleCamera, .external, .continuityCamera]
        } else {
            deviceTypes = [.builtInWideAngleCamera, .externalUnknown]
        }
        let cameras = AVCaptureDevice.DiscoverySession(
            deviceTypes: deviceTypes,
            mediaType: .video,
            position: .unspecified
        ).devices.filter {
            !$0.isSuspended && isProvidedBySystem(uniqueID: $0.uniqueID)
        }
        return cameras.filter(isBuiltIn) + cameras.filter(\.isContinuityCamera)
    }

    /// Whether `camera` is the one built into this Mac.
    ///
    /// The transport type is what refuses a USB webcam or any other hardware
    /// that Apple provides a driver for. It counts only after
    /// `isProvidedBySystem`, because a virtual camera chooses its own.
    private static func isBuiltIn(_ camera: AVCaptureDevice) -> Bool {
        !camera.isContinuityCamera
            && camera.transportType == Int32(kIOAudioDeviceTransportTypeBuiltIn)
    }

    /// Whether every camera known as `uniqueID` comes from macOS itself.
    ///
    /// A camera extension declares its own transport type and identifier, so
    /// a virtual camera can call itself built-in, or copy the identifier of
    /// one that is. Core Media I/O reports the provider's bundle identifier
    /// separately from the camera's own properties.
    private static func isProvidedBySystem(uniqueID: String) -> Bool {
        let providers = deviceIDs()
            .filter { string(kCMIODevicePropertyDeviceUID, of: $0) == uniqueID }
            .map { device in
                plugIn(of: device).flatMap {
                    string(kCMIOPlugInPropertyBundleID, of: $0)
                }
            }
        return !providers.isEmpty
            && providers.allSatisfy {
                $0?.hasPrefix(systemProviderPrefix) ?? false
            }
    }

    private static func deviceIDs() -> [CMIOObjectID] {
        let system = CMIOObjectID(kCMIOObjectSystemObject)
        var address = address(of: kCMIOHardwarePropertyDevices)
        var size: UInt32 = 0
        guard
            CMIOObjectGetPropertyDataSize(system, &address, 0, nil, &size)
                == kCMIOHardwareNoError
        else { return [] }
        var ids = [CMIOObjectID](
            repeating: 0,
            count: Int(size) / MemoryLayout<CMIOObjectID>.size
        )
        var used: UInt32 = 0
        guard
            CMIOObjectGetPropertyData(
                system, &address, 0, nil, size, &used, &ids
            ) == kCMIOHardwareNoError
        else { return [] }
        return Array(ids.prefix(Int(used) / MemoryLayout<CMIOObjectID>.size))
    }

    private static func plugIn(of device: CMIOObjectID) -> CMIOObjectID? {
        var address = address(of: kCMIODevicePropertyPlugIn)
        var plugIn = CMIOObjectID(kCMIOObjectUnknown)
        var used: UInt32 = 0
        guard
            CMIOObjectGetPropertyData(
                device, &address, 0, nil,
                UInt32(MemoryLayout<CMIOObjectID>.size), &used, &plugIn
            ) == kCMIOHardwareNoError,
            plugIn != CMIOObjectID(kCMIOObjectUnknown)
        else { return nil }
        return plugIn
    }

    private static func string(
        _ property: Int,
        of object: CMIOObjectID
    ) -> String? {
        var address = address(of: property)
        // The caller owns the returned string.
        var value: Unmanaged<CFString>?
        var used: UInt32 = 0
        guard
            CMIOObjectGetPropertyData(
                object, &address, 0, nil,
                UInt32(MemoryLayout<CFString?>.size), &used, &value
            ) == kCMIOHardwareNoError
        else { return nil }
        return value?.takeRetainedValue() as String?
    }

    private static func address(of property: Int) -> CMIOObjectPropertyAddress {
        CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(property),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain)
        )
    }
}
#endif
