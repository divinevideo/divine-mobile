// ABOUTME: Lists of names in SharedPreferences that read back only what the
// ABOUTME: platform saved: changes take turns, and a failed one is undone.

import 'package:shared_preferences/shared_preferences.dart';

/// The changes under way on one [SharedPreferences] instance, shared by every
/// [SavedNamesStore] over it, so they cannot interleave writes or roll back
/// each other's committed save.
class _PendingChanges {
  /// The last change started on this preferences instance, settled whether it
  /// failed or not; null when idle.
  Future<void>? last;

  /// Committed values captured before an in-flight write mutates the
  /// [SharedPreferences] cache optimistically. Reads consult this map first
  /// while a write for a key is pending, so another client opening mid-write
  /// never observes an uncommitted value.
  final Map<String, List<String>> committedWhileWriting = {};
}

/// Lists of names, each stored in [SharedPreferences] under a key of its own,
/// as the video editor keeps a creator's favourites.
///
/// What is read is always what is saved. Changes are serialized across every
/// store over the same [SharedPreferences], each deciding from what the one
/// before it saved.
class SavedNamesStore {
  /// Creates a store over [prefs].
  SavedNamesStore(this._prefs);

  static final Expando<_PendingChanges> _pendingByPrefs =
      Expando<_PendingChanges>('SavedNamesStore');

  final SharedPreferences _prefs;

  _PendingChanges get _pending => _pendingByPrefs[_prefs] ??= _PendingChanges();

  /// The names saved under [key], none when nothing is.
  List<String> read(String key) =>
      _pending.committedWhileWriting[key] ??
      _prefs.getStringList(key) ??
      const [];

  /// Adds [name] to the end of the names under [key], or takes it out when it
  /// is there already. Completes with whether [name] is there once the change
  /// is saved.
  ///
  /// Two quick toggles of one name add it and take it out again.
  ///
  /// Throws [SavedNamesWriteException] when the platform does not save the
  /// change, and whatever [SharedPreferences] throws. Either way the names
  /// stay as they were.
  Future<bool> toggle(String key, String name) => _inTurn(() async {
    final names = read(key);
    final added = !names.contains(name);
    await _write(key, names, [
      for (final other in names)
        if (other != name) other,
      if (added) name,
    ]);
    return added;
  });

  /// Saves what [change] makes of the names under [key].
  ///
  /// Throws [SavedNamesWriteException] when the platform does not save the
  /// change, and whatever [SharedPreferences] throws. Either way the names
  /// stay as they were.
  Future<void> update(
    String key,
    List<String> Function(List<String> names) change,
  ) => _inTurn(() {
    final names = read(key);
    return _write(key, names, change(names));
  });

  /// Runs [change] once every change started before it on this
  /// [SharedPreferences] instance has finished, failed ones included.
  Future<T> _inTurn<T>(Future<T> Function() change) {
    final pending = _pending;
    final before = pending.last;
    final result = before == null ? change() : before.then((_) => change());
    late final Future<void> settled;
    settled = result.then<void>((_) {}, onError: (Object _) {}).whenComplete(
      () {
        if (identical(pending.last, settled)) pending.last = null;
      },
    );
    pending.last = settled;
    return result;
  }

  /// Stores [next] under [key] in place of [previous].
  ///
  /// [SharedPreferences] serves a new value from its cache before the
  /// platform has saved it, and keeps serving it when the platform then
  /// fails. So while the write is in flight, reads return [previous], and when
  /// the write fails, [previous] goes back into the cache so what is read
  /// stays what is saved.
  Future<void> _write(
    String key,
    List<String> previous,
    List<String> next,
  ) async {
    final pending = _pending;
    pending.committedWhileWriting[key] = previous;
    var saved = false;
    try {
      saved = await _prefs.setStringList(key, next);
    } finally {
      try {
        if (!saved) await _putBack(key, previous);
      } finally {
        pending.committedWhileWriting.remove(key);
      }
    }
    if (!saved) throw SavedNamesWriteException(key);
  }

  /// Puts [previous] back into the cache under [key].
  ///
  /// [SharedPreferences.setStringList] fills its cache before it asks the
  /// platform, so the cache holds [previous] again whatever the platform
  /// answers.
  Future<void> _putBack(String key, List<String> previous) async {
    try {
      await _prefs.setStringList(key, previous);
    } on Exception {
      // The cache is back already; the platform keeps what it had saved.
    }
  }
}

/// Thrown when the platform does not save a change to a [SavedNamesStore].
class SavedNamesWriteException implements Exception {
  /// Creates the exception for the preference stored under [key].
  const SavedNamesWriteException(this.key);

  /// The preference that was not saved.
  final String key;

  @override
  String toString() => 'SavedNamesWriteException: $key was not saved';
}
