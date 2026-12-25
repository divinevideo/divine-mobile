// ABOUTME: One account's choice to share typing indicators in direct
// ABOUTME: messages (#11817), kept on this device and off by default.

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether this account shares typing indicators in direct messages, for one
/// account on this device.
///
/// Off by default. The choice is stored under the account's own key, so
/// switching back to an account restores it; account deletion removes it.
class DmTypingPreferenceService extends ChangeNotifier {
  /// Reads [account]'s stored choice from [prefs].
  DmTypingPreferenceService(this._prefs, {required String account})
    : _account = account,
      _sharesTyping = isShared(_prefs, account) {
    _savedSharesTyping = _sharesTyping;
  }

  /// Preference key for [account]; account deletion removes it.
  ///
  /// The pubkey is lower-cased, so every spelling of one account shares one
  /// key.
  static String storageKey(String account) =>
      'dm_share_typing_${account.toLowerCase()}';

  /// Whether [account] shares typing, read synchronously from [prefs].
  ///
  /// False for an account that never chose.
  static bool isShared(SharedPreferences prefs, String account) =>
      prefs.getBool(storageKey(account)) ?? false;

  final SharedPreferences _prefs;
  final String _account;
  bool _sharesTyping;
  late bool _savedSharesTyping;
  int _saveVersion = 0;
  bool _disposed = false;

  /// Whether this account shares typing indicators.
  bool get sharesTyping => _sharesTyping;

  /// Makes [value] this account's choice and stores it.
  ///
  /// The choice takes effect at once, so of two quick changes the later one
  /// wins. If the save fails, the last successfully saved choice is back in
  /// effect unless a newer choice is pending.
  ///
  /// Throws:
  ///
  /// * [DmTypingPreferenceSaveException] when the platform refuses the save.
  /// * Whatever the platform save itself throws, such as a
  ///   `PlatformException`, unchanged.
  Future<void> setSharesTyping(bool value) async {
    if (_sharesTyping == value) return;
    final version = ++_saveVersion;
    _sharesTyping = value;
    notifyListeners();
    try {
      if (await _prefs.setBool(storageKey(_account), value)) {
        _savedSharesTyping = value;
        return;
      }
      throw const DmTypingPreferenceSaveException();
    } catch (_) {
      // An older write can finish after a newer choice was already saved.
      if (version == _saveVersion) {
        _sharesTyping = _savedSharesTyping;
        // An account switch can dispose this service while its save is
        // pending; there is nobody left to notify.
        if (!_disposed) notifyListeners();
        await _restoreStoredChoice();
      }
      rethrow;
    }
  }

  /// Puts the stored choice back in the preferences cache, which keeps a
  /// value the platform refused, so a policy read later sees what is stored.
  Future<void> _restoreStoredChoice() async {
    try {
      await _prefs.setBool(storageKey(_account), _savedSharesTyping);
    } on Object {
      // The cache is restored before this write starts, and the platform
      // already holds this value, so a failed write changes nothing.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The platform refused to store the typing indicator choice, for example
/// because the disk is full. An expected failure, not a bug.
class DmTypingPreferenceSaveException implements Exception {
  /// Creates a [DmTypingPreferenceSaveException].
  const DmTypingPreferenceSaveException();

  @override
  String toString() =>
      'DmTypingPreferenceSaveException: the choice could not be saved';
}
