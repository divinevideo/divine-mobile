// ABOUTME: Service for managing age verification status across app sessions
// ABOUTME: Stores verification status per account in SharedPreferences

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/widgets/age_verification_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

class AgeVerificationService {
  AgeVerificationService({
    required SharedPreferences preferences,
    required bool Function() hasProtectedMinorClearance,
    AccountPreferenceStore? accountPreferences,
    bool Function()? isProtectedMinor,
    Future<void> Function()? askForAccountStatus,
    String? Function()? currentPubkeyHex,
    Future<void> Function()? onAdultMediaAccessRevoked,
    VoidCallback? onAdultContentVerificationChanged,
  }) : _preferences = preferences,
       _accountPreferences = accountPreferences,
       _isProtectedMinor = isProtectedMinor ?? _notProtected,
       _hasProtectedMinorClearance = hasProtectedMinorClearance,
       _askForAccountStatus = askForAccountStatus ?? _noAsk,
       _currentPubkeyHex = currentPubkeyHex ?? _noPubkey,
       _onAdultMediaAccessRevoked = onAdultMediaAccessRevoked,
       _onAdultContentVerificationChanged = onAdultContentVerificationChanged {
    _lastEffectiveAdultVerified = isAdultContentVerified;
    _lastEffectiveMatureVerified = isMatureContentVerified;
    _accountSubscription = _accountPreferences?.changes.listen(
      (_) => refreshEffectiveVerification(),
      onDone: refreshEffectiveVerification,
    );
  }

  static bool _notProtected() => false;
  static Future<void> _noAsk() async {}
  static String? _noPubkey() => null;

  final SharedPreferences _preferences;
  final AccountPreferenceStore? _accountPreferences;
  StreamSubscription<void>? _accountSubscription;
  bool _disposed = false;
  bool _lastEffectiveAdultVerified = false;
  bool _lastEffectiveMatureVerified = false;

  /// Whether the current account is a protected minor. When true, adult content
  /// is force-locked off and the self-attestation bypass is unavailable (#175).
  final bool Function() _isProtectedMinor;

  /// Whether the account is known not to be a protected minor, or is one whose
  /// status can never be looked up. Until it is, an 18+ confirmation is neither
  /// honored nor accepted. An unknown status is not [isProtectedMinor].
  final bool Function() _hasProtectedMinorClearance;

  final Future<void> Function() _askForAccountStatus;

  /// The active account's pubkey hex, or null when unauthenticated.
  /// Verification is scoped per account (#7816); a null pubkey resolves to
  /// unverified and makes writes a no-op.
  final String? Function() _currentPubkeyHex;

  final Future<void> Function()? _onAdultMediaAccessRevoked;
  final VoidCallback? _onAdultContentVerificationChanged;

  static const String _ageVerifiedKey = 'age_verified';
  static const String _verificationDateKey = 'age_verification_date';
  static const String _adultContentVerifiedKey = 'adult_content_verified';
  static const String _adultContentVerificationDateKey =
      'adult_content_verification_date';
  static const String _matureContentVerifiedKey = 'mature_content_verified';
  static const String _matureContentVerificationDateKey =
      'mature_content_verification_date';

  /// Base names of the per-account keys. Their unscoped forms are legacy
  /// device-global keys, pre-#7816, whose account ownership cannot be
  /// recovered safely, so they are deleted during initialization.
  static const List<String> _globalBaseKeys = [
    _ageVerifiedKey,
    _verificationDateKey,
    _adultContentVerifiedKey,
    _adultContentVerificationDateKey,
    _matureContentVerifiedKey,
    _matureContentVerificationDateKey,
  ];

  /// Every per-account preference key for [pubkeyHex].
  static List<String> accountKeys(String pubkeyHex) =>
      _globalBaseKeys.map((base) => '${base}_$pubkeyHex').toList();

  Future<void>? _initializeFuture;

  bool get isAgeVerified => _readBool(_ageVerifiedKey);

  /// Whether the account is known to be a protected minor, independently of
  /// whether an ordinary account has completed adult self-attestation.
  bool get isProtectedMinor => _isProtectedMinor();

  /// Whether an 18+ confirmation may be given or honored for this account.
  bool get _mayConfirmAdult =>
      !_isProtectedMinor() && _hasProtectedMinorClearance();

  /// Whether a signed-in account cannot confirm 18+ yet because it is not known
  /// whether it is a protected minor. Never true for a known protected minor.
  bool get isAwaitingAccountStatus =>
      (_currentPubkeyHex()?.isNotEmpty ?? false) &&
      !_isProtectedMinor() &&
      !_hasProtectedMinorClearance();

  /// Asks for the account's status now instead of at the next scheduled check,
  /// and completes once it is known or the ask stops waiting for it.
  Future<void> askForAccountStatus() => _askForAccountStatus();

  DateTime? get verificationDate => _readDate(_verificationDateKey);

  bool get isAdultContentVerified {
    if (!_mayConfirmAdult) return false;
    final pubkey = _currentPubkeyHex();
    if (pubkey == null || pubkey.isEmpty) return false;
    final accountPreferences = _accountPreferences;
    // Settings still loaded for another account say nothing about this one.
    if (accountPreferences != null &&
        accountPreferences.isBound &&
        accountPreferences.boundPubkey == pubkey) {
      final synced = accountPreferences.read(
        AccountPreferenceRegistry.adultContentVerified,
      );
      if (synced is bool) return synced;
    }
    if (usesWebOnlyNsfwControls) return false;
    return _readBool(_adultContentVerifiedKey);
  }

  /// Whether the viewer may change the non-NSFW 18+ categories: alcohol,
  /// tobacco, drugs, profanity and gambling.
  ///
  /// Everywhere but Apple storefronts this is [isAdultContentVerified]. There,
  /// NSFW access is confirmed on divine.video only (Guideline 1.2), so the app
  /// keeps its own 18+ confirmation that never unlocks NSFW categories (#12046).
  bool get isMatureContentVerified {
    if (isAdultContentVerified) return true;
    if (!usesWebOnlyNsfwControls || !_mayConfirmAdult) return false;
    return _readBool(_matureContentVerifiedKey);
  }

  /// Announces a change in [isAdultContentVerified] or
  /// [isMatureContentVerified] that happened outside this service: in the
  /// synced settings, or in what is known about the account.
  void refreshEffectiveVerification() {
    if (_disposed) return;
    final currentAdult = isAdultContentVerified;
    final currentMature = isMatureContentVerified;
    if (currentAdult == _lastEffectiveAdultVerified &&
        currentMature == _lastEffectiveMatureVerified) {
      return;
    }
    final wasAdultVerified = _lastEffectiveAdultVerified;
    _lastEffectiveAdultVerified = currentAdult;
    _lastEffectiveMatureVerified = currentMature;
    _onAdultContentVerificationChanged?.call();
    if (wasAdultVerified && !currentAdult) {
      unawaited(_notifyAdultMediaAccessRevoked());
    }
  }

  void dispose() {
    _disposed = true;
    unawaited(_accountSubscription?.cancel());
  }

  DateTime? get adultContentVerificationDate =>
      _readDate(_adultContentVerificationDateKey);

  /// Completes after unsafe legacy device-global verification has been removed.
  Future<void> get initialized => _initializeFuture ??= _initialize();

  /// The scoped key for [base] under the active account, or null when no
  /// account is active.
  static String? _scopedKey(String base, String? pubkey) {
    if (pubkey == null || pubkey.isEmpty) return null;
    return '${base}_$pubkey';
  }

  bool _readBool(String base) {
    final key = _scopedKey(base, _currentPubkeyHex());
    return key != null && (_preferences.getBool(key) ?? false);
  }

  DateTime? _readDate(String base) {
    final key = _scopedKey(base, _currentPubkeyHex());
    final millis = key == null ? null : _preferences.getInt(key);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> _initialize() async {
    for (final base in _globalBaseKeys) {
      await _preferences.remove(base);
    }
    _onAdultContentVerificationChanged?.call();
  }

  Future<void> initialize() => initialized;

  Future<bool> setAgeVerified(bool verified) async {
    try {
      final written = await _writeVerification(
        verified: verified,
        valueBase: _ageVerifiedKey,
        dateBase: _verificationDateKey,
      );
      if (!written) return false;

      Log.debug(
        'Age verification status updated: $verified',
        name: 'AgeVerificationService',
        category: LogCategory.system,
      );
      return true;
    } catch (e) {
      Log.error(
        'Error saving age verification status: $e',
        name: 'AgeVerificationService',
        category: LogCategory.system,
      );
      rethrow;
    }
  }

  Future<bool> checkAgeVerification() async {
    await initialized;
    return isAgeVerified;
  }

  /// Saves the viewer's 18+ confirmation for the signed-in account, and
  /// returns whether it was saved.
  ///
  /// Returns false without saving where the storefront manages it on the web,
  /// when the account's status does not allow confirming, when the synced
  /// settings belong to another account, with no account signed in, or when
  /// the account changes while it saves. A failed write is logged and
  /// rethrown.
  Future<bool> setAdultContentVerified(bool verified) async {
    if (usesWebOnlyNsfwControls) {
      Log.warning(
        'Adult content verification is managed on the web for this storefront',
        name: 'AgeVerificationService',
        category: LogCategory.system,
      );
      return false;
    }
    if (verified && !_mayConfirmAdult) {
      Log.warning(
        'Adult-content verification is unavailable until the account status '
        'allows it',
        name: 'AgeVerificationService',
        category: LogCategory.system,
      );
      return false;
    }
    final settingsPubkey = _accountPreferences?.boundPubkey;
    if (settingsPubkey != null && settingsPubkey != _currentPubkeyHex()) {
      Log.warning(
        'Account settings belong to another account; skipping adult-content '
        'verification write',
        name: 'AgeVerificationService',
        category: LogCategory.system,
      );
      return false;
    }
    try {
      final written = await _writeVerification(
        verified: verified,
        valueBase: _adultContentVerifiedKey,
        dateBase: _adultContentVerificationDateKey,
      );
      if (!written) return false;
      if (_accountPreferences != null && _accountPreferences.isBound) {
        await _accountPreferences.write(
          AccountPreferenceRegistry.adultContentVerified,
          verified,
        );
      }
      _lastEffectiveAdultVerified = isAdultContentVerified;
      _lastEffectiveMatureVerified = isMatureContentVerified;
      _onAdultContentVerificationChanged?.call();
      if (!verified) {
        await _notifyAdultMediaAccessRevoked();
      }

      Log.debug(
        'Adult content verification status updated: $verified',
        name: 'AgeVerificationService',
        category: LogCategory.system,
      );
      return true;
    } catch (e) {
      Log.error(
        'Error saving adult content verification status: $e',
        name: 'AgeVerificationService',
        category: LogCategory.system,
      );
      rethrow;
    }
  }

  /// Saves the viewer's 18+ confirmation for the non-NSFW age-restricted
  /// categories, and returns whether it was saved.
  ///
  /// Everywhere but Apple storefronts this is [setAdultContentVerified]. There
  /// it saves a confirmation that unlocks only [isMatureContentVerified], and
  /// returns false without saving for a protected minor, while the account's
  /// status is unknown, or with no account signed in.
  Future<bool> setMatureContentVerified(bool verified) async {
    if (!usesWebOnlyNsfwControls) return setAdultContentVerified(verified);
    if (verified && !_mayConfirmAdult) return false;
    final written = await _writeVerification(
      verified: verified,
      valueBase: _matureContentVerifiedKey,
      dateBase: _matureContentVerificationDateKey,
    );
    if (written) {
      _lastEffectiveMatureVerified = isMatureContentVerified;
      _onAdultContentVerificationChanged?.call();
    }
    return written;
  }

  Future<bool> checkAdultContentVerification() async {
    await initialized;
    return isAdultContentVerified;
  }

  Future<bool> _writeVerification({
    required bool verified,
    required String valueBase,
    required String dateBase,
  }) async {
    final pubkey = _currentPubkeyHex();
    final valueKey = _scopedKey(valueBase, pubkey);
    final dateKey = _scopedKey(dateBase, pubkey);
    if (valueKey == null || dateKey == null) {
      Log.warning(
        'No active account; skipping verification write',
        name: 'AgeVerificationService',
        category: LogCategory.system,
      );
      return false;
    }

    final previousValue = _preferences.getBool(valueKey);
    final previousDate = _preferences.getInt(dateKey);
    await _preferences.setBool(valueKey, verified);
    if (verified) {
      await _preferences.setInt(dateKey, DateTime.now().millisecondsSinceEpoch);
    } else {
      await _preferences.remove(dateKey);
    }

    if (_currentPubkeyHex() == pubkey) return true;

    await _restoreBool(valueKey, previousValue);
    await _restoreInt(dateKey, previousDate);
    return false;
  }

  Future<void> _restoreBool(String key, bool? value) => value == null
      ? _preferences.remove(key)
      : _preferences.setBool(key, value);

  Future<void> _restoreInt(String key, int? value) => value == null
      ? _preferences.remove(key)
      : _preferences.setInt(key, value);

  /// Whether the viewer can see adult content, showing the 18+ dialog if
  /// needed. The dialog is never shown to a protected minor or while the
  /// account's status is unknown; both return false.
  Future<bool> verifyAdultContentAccess(BuildContext context) async {
    // Protected minors can never unlock adult content, and an answer given
    // before the account status is known would be discarded; no dialog.
    if (!_mayConfirmAdult) return false;
    // First check if already verified
    if (await checkAdultContentVerification()) {
      return true;
    }

    // Apple Guideline 1.2: enabling/disabling NSFW access is web-only.
    if (usesWebOnlyNsfwControls) return false;

    if (!context.mounted) return false;

    // Show verification dialog
    final pubkey = _currentPubkeyHex();
    if (pubkey == null || pubkey.isEmpty) return false;
    final verified = await AgeVerificationDialog.show(
      context,
      type: AgeVerificationType.adultContent,
    );

    if (verified && _currentPubkeyHex() == pubkey) {
      return setAdultContentVerified(true);
    }

    return false;
  }

  Future<void> _notifyAdultMediaAccessRevoked() async {
    final callback = _onAdultMediaAccessRevoked;
    if (callback == null) return;
    try {
      await callback();
    } catch (e) {
      Log.error(
        'Error clearing adult media access caches: $e',
        name: 'AgeVerificationService',
        category: LogCategory.system,
      );
    }
  }
}
