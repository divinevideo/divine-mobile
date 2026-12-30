// ABOUTME: Keeps a per-viewer invitation decision and a single optional
// ABOUTME: reminder for the current session. No draft contents leave the device.

import 'package:clock/clock.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Staff builds only. Independent from challenge discovery and enrollment.
const creationPromptEnabled = bool.fromEnvironment('DIVINE_CREATION_PROMPT');

typedef DraftReminder = ({String id, DateTime at});

class CreationPromptStore {
  const CreationPromptStore(this._prefs, this.owner);

  final SharedPreferences _prefs;
  final String owner;

  static const storagePrefix = 'creation_prompt_dismissed:';
  static const reminderKey = 'creation_draft_reminder';
  static String storageKey(String owner) => '$storagePrefix$owner';

  bool get dismissed => _prefs.getBool(storageKey(owner)) ?? false;

  bool get shouldOffer =>
      !dismissed && ClassicsWarmup.activeViews(_prefs, owner)?.length == 3;

  Future<bool> dismiss() => _prefs.setBool(storageKey(owner), true);

  DraftReminder? get reminder {
    final data = _prefs.getStringList(reminderKey);
    if (data == null || data.length != 3 || data.first != owner) return null;
    final at = DateTime.tryParse(data.last);
    if (at == null || data[1].isEmpty) return null;
    return (id: data[1], at: at);
  }

  Future<bool> schedule(String id) {
    final today = clock.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    return _prefs.setStringList(reminderKey, [
      owner,
      id,
      tomorrow.toIso8601String(),
    ]);
  }

  Future<bool> cancel(String id) async {
    if (reminder?.id != id) return false;
    return _prefs.remove(reminderKey);
  }
}
