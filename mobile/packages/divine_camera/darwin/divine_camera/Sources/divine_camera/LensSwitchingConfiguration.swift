// ABOUTME: Applies zoom-only lens switching after checking device capability.
// ABOUTME: Keeps the configuration lock balanced on unsupported devices.

import AVFoundation

protocol LensSwitchingDevice {
    var activePrimaryConstituentDeviceSwitchingBehavior: AVCaptureDevice.PrimaryConstituentDeviceSwitchingBehavior { get }
    func lockForConfiguration() throws
    func unlockForConfiguration()
    func setPrimaryConstituentDeviceSwitchingBehavior(
        _ switchingBehavior: AVCaptureDevice.PrimaryConstituentDeviceSwitchingBehavior,
        restrictedSwitchingBehaviorConditions: AVCaptureDevice.PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions
    )
}

extension AVCaptureDevice: LensSwitchingDevice {}

enum LensSwitchingConfiguration {
    /// Returns false when the device cannot configure constituent switching.
    static func restrictToZoom(device: some LensSwitchingDevice) throws -> Bool {
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        // AVFoundation documents the active behavior as the capability check.
        // The configured preference alone does not establish setter support;
        // an unsupported receiver raises NSException, not a catchable Error.
        guard device.activePrimaryConstituentDeviceSwitchingBehavior != .unsupported else { return false }
        device.setPrimaryConstituentDeviceSwitchingBehavior(
            .restricted,
            restrictedSwitchingBehaviorConditions: .videoZoomChanged
        )
        return true
    }
}
