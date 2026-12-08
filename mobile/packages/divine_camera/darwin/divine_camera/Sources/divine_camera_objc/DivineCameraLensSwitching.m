// ABOUTME: Sets a multi-lens camera's lens switching behavior and returns an
// ABOUTME: error where the camera rejects it with NSInvalidArgumentException

#import "DivineCameraLensSwitching.h"

NSErrorDomain const DivineCameraLensSwitchingErrorDomain =
    @"DivineCameraLensSwitching";

@implementation DivineCameraLensSwitching

+ (BOOL)setSwitchingBehavior:
            (AVCapturePrimaryConstituentDeviceSwitchingBehavior)behavior
                  conditions:
                      (AVCapturePrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions)
                          conditions
                    onDevice:(AVCaptureDevice *)device
                       error:(NSError **)error {
    @try {
        [device setPrimaryConstituentDeviceSwitchingBehavior:behavior
                       restrictedSwitchingBehaviorConditions:conditions];
        return YES;
    } @catch (NSException *exception) {
        if (![exception.name isEqualToString:NSInvalidArgumentException]) {
            @throw;
        }
        if (error != NULL) {
            *error = [NSError
                errorWithDomain:DivineCameraLensSwitchingErrorDomain
                           code:DivineCameraLensSwitchingErrorCodeRejected
                       userInfo:@{
                           NSLocalizedDescriptionKey : exception.reason
                               ?: exception.name,
                       }];
        }
        return NO;
    }
}

@end
