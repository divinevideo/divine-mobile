import 'package:equatable/equatable.dart';

/// What decides whether a store's version installs on this device.
class UpdateDevice extends Equatable {
  /// Creates an [UpdateDevice].
  const UpdateDevice({
    this.iosVersion,
    this.androidSdk,
    this.androidAbis = const [],
    this.signingCertificateSha256,
  });

  /// The iOS version it runs (e.g. "18.1"). Null on Android.
  final String? iosVersion;

  /// The Android API level it runs. Null on iOS.
  final int? androidSdk;

  /// The Android ABIs it runs (e.g. "arm64-v8a").
  final List<String> androidAbis;

  /// SHA-256 of the certificate the installed app is signed with, in lower
  /// case hex. Android only replaces an app with one signed the same way.
  final String? signingCertificateSha256;

  @override
  List<Object?> get props => [
    iosVersion,
    androidSdk,
    androidAbis,
    signingCertificateSha256,
  ];
}

/// Reads the [UpdateDevice] this app runs on.
typedef UpdateDeviceReader = Future<UpdateDevice> Function();
