// ABOUTME: Sets a multi-lens camera's lens switching behavior and returns an
// ABOUTME: error where the camera rejects it with NSInvalidArgumentException

#import <AVFoundation/AVFoundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Error domain of `DivineCameraLensSwitching`.
FOUNDATION_EXPORT NSErrorDomain const DivineCameraLensSwitchingErrorDomain;

/// Error codes of `DivineCameraLensSwitchingErrorDomain`.
typedef NS_ERROR_ENUM(DivineCameraLensSwitchingErrorDomain,
                      DivineCameraLensSwitchingErrorCode){
    /// The device raised `NSInvalidArgumentException` for the behavior.
    DivineCameraLensSwitchingErrorCodeRejected = 1,
};

/// Sets the switching behavior of a multi-lens camera.
///
/// A camera can report a switching behavior other than `.unsupported` and
/// still raise `NSInvalidArgumentException` for the one asked for, which
/// Swift cannot catch (#11860). This returns that exception as an error;
/// any other exception still terminates the app.
@interface DivineCameraLensSwitching : NSObject

/// Calls `-[AVCaptureDevice setPrimaryConstituentDeviceSwitchingBehavior:
/// restrictedSwitchingBehaviorConditions:]` on `device`.
///
/// The caller holds the device's configuration lock.
+ (BOOL)setSwitchingBehavior:
            (AVCapturePrimaryConstituentDeviceSwitchingBehavior)behavior
                  conditions:
                      (AVCapturePrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions)
                          conditions
                    onDevice:(AVCaptureDevice *)device
                       error:(NSError **)error
    NS_SWIFT_NAME(setSwitchingBehavior(_:conditions:on:));

- (instancetype)init NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
