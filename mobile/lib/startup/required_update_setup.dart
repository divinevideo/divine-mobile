// ABOUTME: Wires RequiredUpdateRepository to this build: where the required
// ABOUTME: version is read from, and what a local build pretends to test it.

import 'package:app_update_repository/app_update_repository.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/services/play_in_app_update_service.dart';
import 'package:openvine/services/update_device_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where store builds read the required version from. The web app is deployed
/// from this repository, `web/required_app_version.json` included.
const _productionUrl = 'https://app.divine.video/required_app_version.json';

/// Another place to read it from, for trying the update screen locally.
const _urlOverride = String.fromEnvironment('REQUIRED_APP_VERSION_URL');

/// Creates the repository that knows whether this build may still run.
///
/// The web and desktop apps have no required version. Neither has a debug or
/// profile build, unless it names a document with
/// `--dart-define=REQUIRED_APP_VERSION_URL=...`.
RequiredUpdateRepository createRequiredUpdateRepository({
  required SharedPreferences sharedPreferences,
  required String currentVersion,
  required InstallSource installSource,
  @visibleForTesting String urlOverride = _urlOverride,
  @visibleForTesting bool isReleaseBuild = kReleaseMode,
  @visibleForTesting AppVersionClient? appVersionClient,
}) {
  final platform = switch (defaultTargetPlatform) {
    _ when kIsWeb => null,
    TargetPlatform.android => RequiredVersionPlatform.android,
    TargetPlatform.iOS => RequiredVersionPlatform.ios,
    _ => null,
  };
  final url = switch (urlOverride) {
    '' when isReleaseBuild => Uri.parse(_productionUrl),
    '' => null,
    final override => Uri.parse(override),
  };
  final client = appVersionClient ?? AppVersionClient();
  final device = UpdateDeviceService(deviceInfo: DeviceInfoPlugin());

  return RequiredUpdateRepository(
    appVersionClient: client,
    sharedPreferences: sharedPreferences,
    storeOfferChecker: StoreOfferChecker(
      appVersionClient: client,
      installSource: isReleaseBuild
          ? installSource
          : _pretendStoreInstall(installSource, platform),
      readDevice: isReleaseBuild
          ? device.read
          : () async => _pretendReleaseSignature(await device.read()),
      inAppUpdater: const PlayInAppUpdateService(),
    ),
    currentVersion: currentVersion,
    url: url,
    platform: platform,
  );
}

/// A local iOS build came from no store, which offers no update to it. It
/// asks the App Store instead, as the released app does.
InstallSource _pretendStoreInstall(
  InstallSource source,
  RequiredVersionPlatform? platform,
) => platform == RequiredVersionPlatform.ios && source == InstallSource.sideload
    ? InstallSource.appStore
    : source;

/// A local Android build is signed with a debug key, which no download can
/// update. It counts as signed like the APKs on GitHub instead.
UpdateDevice _pretendReleaseSignature(UpdateDevice device) => UpdateDevice(
  iosVersion: device.iosVersion,
  androidSdk: device.androidSdk,
  androidAbis: device.androidAbis,
  signingCertificateSha256: StoreOfferChecker.downloadCertificateSha256,
);
