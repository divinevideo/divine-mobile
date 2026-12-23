// ABOUTME: Reads what decides whether a store's version installs on this device:
// ABOUTME: OS version, Android ABIs, and the certificate the app is signed with.

import 'package:app_update_repository/app_update_repository.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Reads the [UpdateDevice] this app runs on.
class UpdateDeviceService {
  /// Creates an [UpdateDeviceService].
  const UpdateDeviceService({
    required DeviceInfoPlugin deviceInfo,
    MethodChannel? channel,
  }) : _deviceInfo = deviceInfo,
       _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'divine/install_source';

  final DeviceInfoPlugin _deviceInfo;
  final MethodChannel _channel;

  /// Reads the device on Android and iOS. Every other platform is an empty
  /// [UpdateDevice].
  ///
  /// Throws a [PlatformException] or [MissingPluginException] when the
  /// platform does not answer.
  Future<UpdateDevice> read() async {
    if (kIsWeb) return const UpdateDevice();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final android = await _deviceInfo.androidInfo;
        return UpdateDevice(
          androidSdk: android.version.sdkInt,
          androidAbis: android.supportedAbis,
          signingCertificateSha256: await _channel.invokeMethod<String>(
            'getSigningCertificateSha256',
          ),
        );
      case TargetPlatform.iOS:
        final ios = await _deviceInfo.iosInfo;
        return UpdateDevice(iosVersion: ios.systemVersion);
      case TargetPlatform.fuchsia ||
          TargetPlatform.linux ||
          TargetPlatform.macOS ||
          TargetPlatform.windows:
        return const UpdateDevice();
    }
  }
}
