/// `PlatformException.code` values of `DivineCamera.initialize` that callers
/// tell apart. Every other code is a camera that failed to start.
abstract final class DivineCameraErrorCode {
  /// A Mac with neither its built-in camera nor an iPhone available. It
  /// records with no other camera, since a webcam can be a program that plays
  /// any video.
  static const noAllowedCamera = 'NO_ALLOWED_CAMERA';
}
