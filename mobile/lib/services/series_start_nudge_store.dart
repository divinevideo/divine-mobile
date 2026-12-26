// ABOUTME: Remembers, per account, which series already offered to start
// ABOUTME: from episode 1, so that nudge shows once per series.

import 'package:shared_preferences/shared_preferences.dart';

/// The series for which [owner] was already offered to start from the first
/// episode, kept in [SharedPreferences].
///
/// Retention policy: capped at [maxEntries] series per account, keeping the
/// most recently nudged. Account keys are deleted on account removal or
/// erasure by `UserDataCleanupService` through [storagePrefix].
class SeriesStartNudgeStore {
  /// Creates a [SeriesStartNudgeStore] for [owner]'s nudges.
  const SeriesStartNudgeStore(this._preferences, {required this.owner});

  final SharedPreferences _preferences;

  /// The account the nudges were shown to.
  final String owner;

  /// Most series remembered per account.
  static const maxEntries = 200;

  /// The start of every account's key.
  static const storagePrefix = 'series_start_nudge_v1:';

  /// The key holding [owner]'s nudged series.
  static String storageKey(String owner) => '$storagePrefix$owner';

  /// Whether the series with [seriesId] already showed its nudge.
  bool wasShown(String seriesId) =>
      _preferences.getStringList(storageKey(owner))?.contains(seriesId) ??
      false;

  /// Remembers that the series with [seriesId] showed its nudge.
  Future<void> markShown(String seriesId) async {
    final previous =
        _preferences.getStringList(storageKey(owner)) ?? const <String>[];
    final shown = [
      for (final id in previous)
        if (id != seriesId) id,
      seriesId,
    ];
    await _preferences.setStringList(
      storageKey(owner),
      shown.length <= maxEntries
          ? shown
          : shown.sublist(shown.length - maxEntries),
    );
  }
}
