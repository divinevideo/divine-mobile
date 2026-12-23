import 'package:equatable/equatable.dart';

/// The mobile platforms a required version can be set for.
enum RequiredVersionPlatform {
  /// Android, whichever store the app came from.
  android,

  /// iOS and iPadOS.
  ios,
}

/// The oldest version one platform may still run, and what its stores must
/// offer before the app acts on it.
class RequiredAppVersion extends Equatable {
  /// Creates a [RequiredAppVersion].
  const RequiredAppVersion({
    required this.minimumVersion,
    this.googlePlayVersionCode,
    this.minimumAndroidSdk,
  });

  /// The oldest version that may still run (e.g. "1.0.45").
  final String minimumVersion;

  /// The version code [minimumVersion] has on Google Play, which names its
  /// updates by code only. Always set for [RequiredVersionPlatform.android].
  final int? googlePlayVersionCode;

  /// The oldest Android API level the current release installs on, which an
  /// APK's listing does not say. Always set for
  /// [RequiredVersionPlatform.android].
  final int? minimumAndroidSdk;

  @override
  List<Object?> get props => [
    minimumVersion,
    googlePlayVersionCode,
    minimumAndroidSdk,
  ];
}
