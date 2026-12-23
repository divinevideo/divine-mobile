import 'package:app_update_repository/src/store_offer_checker.dart';
import 'package:app_update_repository/src/version_comparator.dart';
import 'package:app_version_client/app_version_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences keys for the last confirmed required update.
abstract class RequiredUpdatePrefsKeys {
  /// Which version may run belongs to the installation, not an account.
  static const List<String> deviceScopedPrefsKeys = [
    minimumVersion,
    confirmedAt,
    hasUpdate,
  ];

  /// Key for the required version this install does not satisfy.
  static const minimumVersion = 'required_update_minimum_version';

  /// Key for when that was last confirmed.
  static const confirmedAt = 'required_update_confirmed_at';

  /// Key for whether the store had an update for this device then.
  static const hasUpdate = 'required_update_has_update';
}

/// How a required-version check ended.
enum RequiredUpdateCheck {
  /// The last check is still recent enough, or this build never checks.
  skipped,

  /// The installed version may run.
  notRequired,

  /// The installed version is too old, but its store has no update for this
  /// device and the requirement is [RequiredVersionEnforcement.soft], so it
  /// may run.
  notOffered,

  /// The installed version is too old. Either its store has the update, or the
  /// requirement is [RequiredVersionEnforcement.hard].
  required,

  /// The requirement or the store's offer could not be read. What was known
  /// before still counts.
  failed,
}

/// Knows whether the installed version is too old to keep running.
///
/// It fails open: an unreadable requirement never makes an update required.
/// A [RequiredVersionEnforcement.soft] one also needs the store this app came
/// from to offer a version that satisfies it. A
/// [RequiredVersionEnforcement.hard] one counts either way.
///
/// A required update stays known across restarts and while offline, but only
/// for [_confirmationLifetime] after it was last confirmed. So an old answer
/// cannot keep the app closed for good.
class RequiredUpdateRepository {
  /// Creates a [RequiredUpdateRepository].
  ///
  /// The requirement is read from [url] for [platform]. When either is null,
  /// this app has no requirement and never asks for one.
  RequiredUpdateRepository({
    required AppVersionClient appVersionClient,
    required SharedPreferences sharedPreferences,
    required StoreOfferChecker storeOfferChecker,
    required String currentVersion,
    required Uri? url,
    required RequiredVersionPlatform? platform,
    DateTime Function() now = DateTime.now,
  }) : _client = appVersionClient,
       _prefs = sharedPreferences,
       _storeOfferChecker = storeOfferChecker,
       _currentVersion = currentVersion,
       _url = url,
       _platform = platform,
       _now = now;

  /// How long a required update stays known without being confirmed again.
  static const _confirmationLifetime = Duration(hours: 24);

  /// How long an answer is good for while the app may run.
  static const _checkInterval = Duration(minutes: 15);

  /// The shorter wait while an update is required, so lifting the requirement
  /// gives the app back quickly, and after a failed check.
  static const _shortCheckInterval = Duration(minutes: 5);

  /// How long a store may take to say what it offers.
  static const _storeTimeout = Duration(seconds: 15);

  static final _readableVersion = RegExp(r'^\d+\.\d+\.\d+$');

  final AppVersionClient _client;
  final SharedPreferences _prefs;
  final StoreOfferChecker _storeOfferChecker;
  final String _currentVersion;
  final Uri? _url;
  final RequiredVersionPlatform? _platform;
  final DateTime Function() _now;

  ({DateTime at, Duration validFor})? _lastCheck;

  /// Whether the installed version is known to be too old to keep running.
  ///
  /// Reads only what an earlier [check] stored, so it can decide the first
  /// frame.
  bool get isUpdateRequired {
    if (_url == null || _platform == null) return false;

    final minimumVersion = _prefs.getString(
      RequiredUpdatePrefsKeys.minimumVersion,
    );
    final confirmedAt = DateTime.tryParse(
      _prefs.getString(RequiredUpdatePrefsKeys.confirmedAt) ?? '',
    );
    if (minimumVersion == null || confirmedAt == null) return false;

    return _isTooOld(minimumVersion) &&
        _isWithin(_confirmationLifetime, since: confirmedAt);
  }

  /// Whether the store had an update for this device when it was last asked.
  ///
  /// Only a [RequiredVersionEnforcement.hard] requirement leaves this false
  /// while [isUpdateRequired]. A store that could not be asked counts as having
  /// one, because the update may well be there.
  bool get hasUpdate =>
      _prefs.getBool(RequiredUpdatePrefsKeys.hasUpdate) ?? true;

  /// Reads the requirement again, unless the last check is recent enough.
  ///
  /// [isUpdateRequired] and [hasUpdate] hold the result.
  Future<RequiredUpdateCheck> check() async {
    final url = _url;
    final platform = _platform;
    if (url == null || platform == null || !_isDue) {
      return RequiredUpdateCheck.skipped;
    }

    final result = await _check(url, platform);
    _lastCheck = (
      at: _now(),
      validFor: switch (result) {
        RequiredUpdateCheck.required ||
        RequiredUpdateCheck.failed => _shortCheckInterval,
        _ => _checkInterval,
      },
    );
    return result;
  }

  Future<RequiredUpdateCheck> _check(
    Uri url,
    RequiredVersionPlatform platform,
  ) async {
    final RequiredAppVersion? required;
    try {
      required = await _client.fetchRequiredVersion(url, platform: platform);
    } on Exception {
      return RequiredUpdateCheck.failed;
    }
    if (required == null || !_isTooOld(required.minimumVersion)) {
      await _forget();
      return RequiredUpdateCheck.notRequired;
    }

    final offered = await _storeOffers(required, platform);
    if (required.enforcement == RequiredVersionEnforcement.soft) {
      if (offered == null) return RequiredUpdateCheck.failed;
      if (!offered) {
        await _forget();
        return RequiredUpdateCheck.notOffered;
      }
    }
    await _remember(required.minimumVersion, hasUpdate: offered ?? true);
    return RequiredUpdateCheck.required;
  }

  /// Whether the store has an update that satisfies [required], or null when
  /// it does not say.
  Future<bool?> _storeOffers(
    RequiredAppVersion required,
    RequiredVersionPlatform platform,
  ) async {
    try {
      return await _storeOfferChecker
          .offers(required, platform: platform)
          .timeout(_storeTimeout);
    } on Exception {
      return null;
    }
  }

  bool get _isDue {
    final lastCheck = _lastCheck;
    return lastCheck == null ||
        !_isWithin(lastCheck.validFor, since: lastCheck.at);
  }

  /// Whether the installed version is below [minimumVersion]. An installed
  /// version that cannot be read never is.
  bool _isTooOld(String minimumVersion) =>
      _readableVersion.hasMatch(_currentVersion) &&
      isBelowMinimum(_currentVersion, minimumVersion);

  /// Whether less than [duration] passed since [since]. A clock that was set
  /// back counts as more.
  bool _isWithin(Duration duration, {required DateTime since}) {
    final elapsed = _now().difference(since);
    return !elapsed.isNegative && elapsed < duration;
  }

  Future<void> _remember(
    String minimumVersion, {
    required bool hasUpdate,
  }) async {
    await _prefs.setBool(RequiredUpdatePrefsKeys.hasUpdate, hasUpdate);
    await _prefs.setString(
      RequiredUpdatePrefsKeys.minimumVersion,
      minimumVersion,
    );
    await _prefs.setString(
      RequiredUpdatePrefsKeys.confirmedAt,
      _now().toUtc().toIso8601String(),
    );
  }

  Future<void> _forget() async {
    await _prefs.remove(RequiredUpdatePrefsKeys.minimumVersion);
    await _prefs.remove(RequiredUpdatePrefsKeys.confirmedAt);
    await _prefs.remove(RequiredUpdatePrefsKeys.hasUpdate);
  }
}
