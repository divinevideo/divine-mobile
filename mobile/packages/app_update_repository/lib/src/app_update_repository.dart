import 'package:app_update_repository/app_update_repository.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences keys for caching and dismissal tracking.
abstract class UpdatePrefsKeys {
  /// Update availability and prompts belong to the installation,
  /// not an account.
  static const List<String> deviceScopedPrefsKeys = [
    dismissedVersion,
    dismissedAt,
    lastChecked,
    latestVersion,
    appStoreLatestVersion,
    downloadUrl,
  ];

  /// Key for the dismissed version string.
  static const dismissedVersion = 'update_dismissed_version';

  /// Key for the dismissed-at timestamp.
  static const dismissedAt = 'update_dismissed_at';

  /// Key for the last-checked timestamp.
  static const lastChecked = 'update_last_checked';

  /// Key for the latest version found during the last successful check.
  static const latestVersion = 'update_latest_version';

  /// Key for the last App Store version verified by a store lookup.
  static const appStoreLatestVersion = 'update_app_store_latest_version';

  /// Key for the store URL resolved during the last successful check.
  static const downloadUrl = 'update_download_url';
}

/// Cooldown before showing the moderate dialog again after dismissal.
const moderateCooldown = Duration(days: 3);

/// Duration after which a release escalates from gentle to moderate.
const _moderateThreshold = Duration(days: 14);

/// Compares the current app version against the latest release,
/// manages caching, dismissal, and determines the update urgency.
class AppUpdateRepository {
  /// Creates an [AppUpdateRepository].
  ///
  /// [inAppUpdater] updates Google Play installs from inside the app; without
  /// it, every install opens its store listing through [openStoreLink].
  AppUpdateRepository({
    required AppVersionClient appVersionClient,
    required SharedPreferences sharedPreferences,
    required String currentVersion,
    required InstallSource installSource,
    required StoreLinkOpener openStoreLink,
    InAppUpdater? inAppUpdater,
  }) : _client = appVersionClient,
       _prefs = sharedPreferences,
       _currentVersion = currentVersion,
       _installSource = installSource,
       _openStoreLink = openStoreLink,
       _inAppUpdater = inAppUpdater;

  final AppVersionClient _client;
  final SharedPreferences _prefs;
  final String _currentVersion;
  final InstallSource _installSource;
  final StoreLinkOpener _openStoreLink;
  final InAppUpdater? _inAppUpdater;

  bool get _usesAppStore =>
      _installSource == InstallSource.appStore ||
      _installSource == InstallSource.testFlight;

  // Older iOS builds cached the GitHub version even when it wasn't in the
  // store. Only a version verified by the store may be restored on iOS.
  String get _latestVersionKey => _usesAppStore
      ? UpdatePrefsKeys.appStoreLatestVersion
      : UpdatePrefsKeys.latestVersion;

  /// Checks for updates, respecting the 24h cache TTL.
  ///
  /// Returns `null` when the check is skipped and no update is known:
  /// first install, or inside the 24h TTL window with nothing cached or with
  /// a cached update the store no longer offers.
  ///
  /// Inside the TTL window, and when the network fetch fails, a previously
  /// found update comes back with [UpdateUrgency.none] so Settings keeps
  /// offering it without replaying a transient banner or dialog.
  ///
  /// Returns [UpdateCheckResult] with the appropriate urgency otherwise.
  Future<UpdateCheckResult?> checkForUpdate() async {
    // Skip on first install.
    final lastChecked = _prefs.getString(UpdatePrefsKeys.lastChecked);
    if (lastChecked == null) {
      await _prefs.setString(
        UpdatePrefsKeys.lastChecked,
        DateTime.now().toIso8601String(),
      );
      return null;
    }

    // Respect 24h cache TTL.
    final lastCheckedAt = DateTime.tryParse(lastChecked);
    if (lastCheckedAt != null &&
        DateTime.now().difference(lastCheckedAt) <
            AppVersionConstants.cacheTtl) {
      return _restoreCachedUpdate();
    }

    final AppVersionInfo info;
    try {
      info = await _fetchAvailableRelease();
    } on AppVersionFetchException {
      // An offline launch must not retract an update the app already found.
      final cached = await _restoreCachedUpdate();
      return cached ?? const UpdateCheckResult.none();
    }

    await _prefs.setString(
      UpdatePrefsKeys.lastChecked,
      DateTime.now().toIso8601String(),
    );

    if (!isOlderThan(_currentVersion, info.latestVersion) ||
        !await _storeHasUpdate()) {
      await _clearCachedUpdate();
      return const UpdateCheckResult.none();
    }

    final downloadUrl = DownloadUrls.forSource(_installSource);
    final age = DateTime.now().difference(info.publishedAt);
    final rawUrgency = _determineUrgency(info, age);
    final urgency = _applyDismissalRules(rawUrgency, info.latestVersion);

    await Future.wait([
      _prefs.setString(_latestVersionKey, info.latestVersion),
      _prefs.setString(UpdatePrefsKeys.downloadUrl, downloadUrl),
    ]);

    return UpdateCheckResult(
      urgency: urgency,
      downloadUrl: downloadUrl,
      latestVersion: info.latestVersion,
      releaseHighlights: info.releaseHighlights,
      releaseNotesUrl: info.releaseNotesUrl,
    );
  }

  /// The newest release this install can get.
  ///
  /// The App Store often trails GitHub, so installs that update from it are
  /// only offered the version it has. GitHub still says which versions are no
  /// longer supported.
  Future<AppVersionInfo> _fetchAvailableRelease() async {
    final release = await _client.fetchLatestRelease();
    if (!_usesAppStore) return release;

    final store = await _client.fetchAppStoreVersion();
    final sameVersion =
        compareVersions(store.version, release.latestVersion) == 0;
    return AppVersionInfo(
      latestVersion: store.version,
      publishedAt: store.releasedAt,
      releaseNotesUrl: sameVersion ? release.releaseNotesUrl : null,
      releaseHighlights: sameVersion ? release.releaseHighlights : const [],
      minimumVersion: release.minimumVersion,
    );
  }

  Future<UpdateCheckResult?> _restoreCachedUpdate() async {
    final latestVersion = _prefs.getString(_latestVersionKey);
    final cachedDownloadUrl = _prefs.getString(UpdatePrefsKeys.downloadUrl);
    if (latestVersion == null || cachedDownloadUrl == null) return null;
    // Play may have just installed the newest version it offers, which can
    // still be older than the cached GitHub release.
    if (!isOlderThan(_currentVersion, latestVersion) ||
        !await _storeHasUpdate()) {
      await _clearCachedUpdate();
      return null;
    }

    // The cache keeps Settings useful between network checks without replaying
    // a transient banner or dialog on every app launch.
    // The current install source may have changed since the update was cached.
    return UpdateCheckResult(
      urgency: UpdateUrgency.none,
      downloadUrl: DownloadUrls.forSource(_installSource),
      latestVersion: latestVersion,
    );
  }

  Future<void> _clearCachedUpdate() async {
    await Future.wait([
      _prefs.remove(_latestVersionKey),
      _prefs.remove(UpdatePrefsKeys.downloadUrl),
    ]);
  }

  /// Records that the user dismissed the nudge for [version].
  Future<void> dismissUpdate(String version) async {
    await _prefs.setString(UpdatePrefsKeys.dismissedVersion, version);
    await _prefs.setString(
      UpdatePrefsKeys.dismissedAt,
      DateTime.now().toIso8601String(),
    );
  }

  /// Starts the update the user asked for.
  ///
  /// A Google Play install updates inside the app, through Play's full-screen
  /// update. Every other install, and a Play install whose in-app update
  /// cannot start or fails, opens its store listing instead.
  Future<void> startUpdate() async {
    final updater = _inAppUpdater;
    if (_installSource == InstallSource.playStore && updater != null) {
      switch (await updater.startImmediateUpdate()) {
        case InAppUpdateOutcome.accepted || InAppUpdateOutcome.canceled:
          return;
        case InAppUpdateOutcome.unavailable || InAppUpdateOutcome.failed:
          break;
      }
    }
    await _openStoreLink(Uri.parse(DownloadUrls.forSource(_installSource)));
  }

  /// Whether the store this install updates from has a newer version yet.
  ///
  /// Google Play trails GitHub while a release is in review or rolling out in
  /// stages, so a Play install is only told about an update once Play has one
  /// for it. Play reports only that it has an update, not which version, so
  /// the GitHub release still names it. When Play cannot be asked, the GitHub
  /// release decides, as it does for every other install.
  Future<bool> _storeHasUpdate() async {
    final updater = _inAppUpdater;
    if (_installSource != InstallSource.playStore || updater == null) {
      return true;
    }
    try {
      return await updater.isUpdateAvailable();
    } on InAppUpdaterException {
      return true;
    }
  }

  UpdateUrgency _determineUrgency(AppVersionInfo info, Duration age) {
    if (info.minimumVersion != null &&
        isBelowMinimum(_currentVersion, info.minimumVersion!)) {
      return UpdateUrgency.urgent;
    }
    if (age >= _moderateThreshold) {
      return UpdateUrgency.moderate;
    }
    return UpdateUrgency.gentle;
  }

  UpdateUrgency _applyDismissalRules(
    UpdateUrgency urgency,
    String latestVersion,
  ) {
    // Urgent: always show, ignore dismissal.
    if (urgency == UpdateUrgency.urgent) return urgency;

    final dismissedVersion = _prefs.getString(UpdatePrefsKeys.dismissedVersion);
    final dismissedAtStr = _prefs.getString(UpdatePrefsKeys.dismissedAt);

    // Different version: reset, show nudge.
    if (dismissedVersion != latestVersion) return urgency;

    // Same version was dismissed.
    final dismissedAt = dismissedAtStr != null
        ? DateTime.tryParse(dismissedAtStr)
        : null;

    // Gentle: once per version.
    if (urgency == UpdateUrgency.gentle) return UpdateUrgency.none;

    // Moderate: 3-day cooldown.
    if (urgency == UpdateUrgency.moderate && dismissedAt != null) {
      if (DateTime.now().difference(dismissedAt) < moderateCooldown) {
        return UpdateUrgency.none;
      }
    }

    return urgency;
  }
}
