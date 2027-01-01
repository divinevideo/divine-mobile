// ABOUTME: Wires the optional update check and its store action for this build.
// ABOUTME: Required updates have separate availability and device checks.

import 'package:app_update_repository/app_update_repository.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/services/play_in_app_update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// The repository shared by update banners, dialogs and Settings.
AppUpdateRepository createAppUpdateRepository({
  required SharedPreferences sharedPreferences,
  required String currentVersion,
  required InstallSource installSource,
  @visibleForTesting bool isWeb = kIsWeb,
  @visibleForTesting AppVersionClient? appVersionClient,
  @visibleForTesting StoreLinkOpener? openStoreLink,
}) {
  // macOS has no installer channel. iOS can also report a sideload when
  // its receipt lookup fails. Both use Divine's shared App Store listing.
  // Resolve this before checking versions so a GitHub-only release cannot
  // be offered, including from an older build's cache.
  final useAppleFallback =
      !isWeb &&
      installSource == InstallSource.sideload &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.iOS);

  return AppUpdateRepository(
    appVersionClient: appVersionClient ?? AppVersionClient(),
    sharedPreferences: sharedPreferences,
    currentVersion: currentVersion,
    installSource: useAppleFallback ? InstallSource.appStore : installSource,
    inAppUpdater: const PlayInAppUpdateService(),
    openStoreLink:
        openStoreLink ??
        (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
  );
}
