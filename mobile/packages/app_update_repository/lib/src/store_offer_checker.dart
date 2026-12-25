import 'package:app_update_repository/src/in_app_updater.dart';
import 'package:app_update_repository/src/models/install_source.dart';
import 'package:app_update_repository/src/models/update_device.dart';
import 'package:app_update_repository/src/version_comparator.dart';
import 'package:app_version_client/app_version_client.dart';

/// Thrown when it cannot be told whether a store offers a version.
class StoreOfferUnknownException implements Exception {
  /// Creates a [StoreOfferUnknownException] with the given [message].
  const StoreOfferUnknownException(this.message);

  /// What went wrong.
  final String message;

  @override
  String toString() => 'StoreOfferUnknownException: $message';
}

/// Tells whether this install can update to a required version right now.
class StoreOfferChecker {
  /// Creates a [StoreOfferChecker].
  ///
  /// [inAppUpdater] asks Google Play. Without it, a Play install cannot be
  /// told whether its store offers a version.
  const StoreOfferChecker({
    required AppVersionClient appVersionClient,
    required InstallSource installSource,
    required UpdateDeviceReader readDevice,
    InAppUpdater? inAppUpdater,
  }) : _client = appVersionClient,
       _installSource = installSource,
       _readDevice = readDevice,
       _inAppUpdater = inAppUpdater;

  /// SHA-256 of the certificate the APKs on GitHub and Zapstore are signed
  /// with. Google Play signs with its own key, and Android does not install
  /// one over the other.
  static const downloadCertificateSha256 =
      'ed9da6bf1ad15bd102af0cdb4e90f03c1b8c7febaa9cc8f11597eb9c2c41b175';

  final AppVersionClient _client;
  final InstallSource _installSource;
  final UpdateDeviceReader _readDevice;
  final InAppUpdater? _inAppUpdater;

  /// Whether the store this app came from offers a version that satisfies
  /// [required] and installs on this device.
  ///
  /// Throws an [Exception] when the store or the device does not say.
  Future<bool> offers(
    RequiredAppVersion required, {
    required RequiredVersionPlatform platform,
  }) => switch ((platform, _installSource)) {
    (_, InstallSource.appStore || InstallSource.testFlight) => _appStoreOffers(
      required,
    ),
    (_, InstallSource.playStore) => _playOffers(required),
    (_, InstallSource.zapstore) => _zapstoreOffers(required),
    (RequiredVersionPlatform.android, InstallSource.sideload) => _gitHubOffers(
      required,
    ),
    // There is no download an iPhone could update such an install from.
    (RequiredVersionPlatform.ios, InstallSource.sideload) => Future.value(
      false,
    ),
  };

  Future<bool> _appStoreOffers(RequiredAppVersion required) async {
    final store = await _client.fetchAppStoreVersion();
    if (isBelowMinimum(store.version, required.minimumVersion)) return false;

    final minimumOsVersion = store.minimumOsVersion;
    final iosVersion = (await _readDevice()).iosVersion;
    if (minimumOsVersion == null || iosVersion == null) {
      throw const StoreOfferUnknownException('iOS version is unknown');
    }
    return !isBelowMinimum(iosVersion, minimumOsVersion);
  }

  Future<bool> _playOffers(RequiredAppVersion required) async {
    final requiredCode = required.googlePlayVersionCode;
    final updater = _inAppUpdater;
    if (requiredCode == null || updater == null) {
      throw const StoreOfferUnknownException('Google Play cannot be asked');
    }
    final offeredCode = await updater.availableVersionCode();
    return offeredCode != null && offeredCode >= requiredCode;
  }

  Future<bool> _zapstoreOffers(RequiredAppVersion required) async {
    final device = await _readDevice();
    if (!_canReplaceInstalledApp(device, required)) return false;

    final releases = await _client.fetchZapstoreReleases();
    return releases.any(
      (release) =>
          !isBelowMinimum(release.version, required.minimumVersion) &&
          device.androidAbis.any(
            (abi) => release.platforms.contains('android-$abi'),
          ),
    );
  }

  Future<bool> _gitHubOffers(RequiredAppVersion required) async {
    final device = await _readDevice();
    if (!_canReplaceInstalledApp(device, required)) return false;

    final release = await _client.fetchLatestRelease();
    return !isBelowMinimum(release.latestVersion, required.minimumVersion) &&
        device.androidAbis.any(
          (abi) => release.assetNames.contains('app-$abi-release.apk'),
        );
  }

  /// Whether Android would install a downloaded APK of [required] over the
  /// app on [device].
  bool _canReplaceInstalledApp(
    UpdateDevice device,
    RequiredAppVersion required,
  ) {
    final sdk = device.androidSdk;
    final minimumSdk = required.minimumAndroidSdk;
    final certificate = device.signingCertificateSha256;
    if (sdk == null || minimumSdk == null || certificate == null) {
      throw const StoreOfferUnknownException('Android install is unknown');
    }
    return sdk >= minimumSdk && certificate == downloadCertificateSha256;
  }
}
