// ABOUTME: Keeps the effects the video editor's effects picker shows first:
// ABOUTME: the creator's favourites and the effects they used last (#11694).

import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Per-[SharedPreferences] write queue and in-flight committed snapshots so
/// multiple [EffectShortcutsRepository] instances over the same preferences
/// cannot interleave writes or roll back another client's committed save.
class _EffectShortcutsStore {
  /// The last change started on this preferences instance, settled whether it
  /// failed or not; null when idle.
  Future<void>? lastChange;

  /// Committed values captured before an in-flight write mutates the
  /// [SharedPreferences] cache optimistically. Reads consult this map first
  /// while a write for a key is pending, so another client opening mid-write
  /// never observes an uncommitted value.
  final Map<String, List<String>> committedWhileWriting = {};
}

/// The effects the effects picker shows before its categories: the ones the
/// creator starred, and the ones they put on a video last.
///
/// Both lists are stored as effect names ([EditorEffectType.name]). A name
/// this build does not know, from a newer version or an effect since removed,
/// is left out of what is read, so the picker never meets it. A favourite it
/// does not know stays stored, so going back to a version that knows it
/// brings it back.
///
/// The lists describe how the person holding the phone edits, not the
/// account they post from: they hold nothing but effect names, so they are
/// declared [deviceScopedPrefsKeys] and stay across an account switch.
class EffectShortcutsRepository {
  /// Creates a repository over [prefs].
  EffectShortcutsRepository(this._prefs);

  /// The names of the favourite effects, in the order they were added.
  static const String favoritesKey = 'video_editor_favorite_effects';

  /// The names of the effects used last, the latest first.
  static const String recentKey = 'video_editor_recent_effects';

  /// Device-scoped, not account data. Declared beside the keys so the
  /// preference-key guard can classify them.
  static const List<String> deviceScopedPrefsKeys = [favoritesKey, recentKey];

  /// How many effects [recent] keeps: as many as a row of the picker shows on
  /// a wide screen.
  static const int maxRecent = 8;

  static final Expando<_EffectShortcutsStore> _stores =
      Expando<_EffectShortcutsStore>('EffectShortcutsStore');

  final SharedPreferences _prefs;

  _EffectShortcutsStore get _store =>
      _stores[_prefs] ??= _EffectShortcutsStore();

  List<String> _read(String key) =>
      _store.committedWhileWriting[key] ??
      _prefs.getStringList(key) ??
      const [];

  /// The favourite effects this build knows, in the order they were added.
  List<EditorEffectType> get favorites => _typesOf(_favoriteNames);

  /// The effects this build knows that were used last, the latest first, at
  /// most [maxRecent].
  List<EditorEffectType> get recent =>
      List.unmodifiable(_typesOf(_recentNames).take(maxRecent));

  List<String> get _favoriteNames => _read(favoritesKey);

  List<String> get _recentNames => _read(recentKey);

  /// Stars [type], adding it to the end of the favourites, or takes it out
  /// of them when it is one already. Completes with whether [type] is a
  /// favourite once the change is saved.
  ///
  /// Each change waits for the one before and decides from what that one
  /// saved, so two quick toggles of one effect star it and take it out again.
  /// Writes are serialized across every repository backed by the same
  /// [SharedPreferences].
  ///
  /// Throws [EffectShortcutsWriteException] when the platform does not save
  /// the change, and whatever [SharedPreferences] throws. Either way the
  /// favourites stay as they were.
  Future<bool> toggleFavorite(EditorEffectType type) => _inTurn(() async {
    final names = _favoriteNames;
    final starred = !names.contains(type.name);
    await _write(favoritesKey, names, [
      for (final name in names)
        if (name != type.name) name,
      if (starred) type.name,
    ]);
    return starred;
  });

  /// Records that [type] was used: it moves to the front of [recent], which
  /// drops its oldest effect past [maxRecent].
  ///
  /// Effects this build does not know are dropped rather than kept, as they
  /// would only take a known effect's place.
  ///
  /// Throws [EffectShortcutsWriteException] when the platform does not save
  /// the change, and whatever [SharedPreferences] throws. Either way the
  /// recent effects stay as they were.
  Future<void> recordUse(EditorEffectType type) => _inTurn(() {
    final previous = _recentNames;
    return _write(
      recentKey,
      previous,
      [
        type.name,
        for (final other in _typesOf(previous))
          if (other != type) other.name,
      ].take(maxRecent).toList(),
    );
  });

  /// Runs [change] once every change started before it on this
  /// [SharedPreferences] instance has finished, failed ones included.
  Future<T> _inTurn<T>(Future<T> Function() change) {
    final store = _store;
    final before = store.lastChange;
    final result = before == null ? change() : before.then((_) => change());
    late final Future<void> settled;
    settled = result.then<void>((_) {}, onError: (Object _) {}).whenComplete(
      () {
        if (identical(store.lastChange, settled)) {
          store.lastChange = null;
        }
      },
    );
    store.lastChange = settled;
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
    final store = _store;
    store.committedWhileWriting[key] = previous;
    var saved = false;
    try {
      saved = await _prefs.setStringList(key, next);
    } finally {
      try {
        if (!saved) await _putBack(key, previous);
      } finally {
        store.committedWhileWriting.remove(key);
      }
    }
    if (!saved) throw EffectShortcutsWriteException(key);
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

  /// The known effects named in [names], each once, in that order.
  static List<EditorEffectType> _typesOf(List<String> names) {
    final types = <EditorEffectType>{
      for (final name in names) ?EditorEffectType.byName(name),
    };
    return List.unmodifiable(types);
  }
}

/// Thrown when the platform does not save a change to the effect shortcuts.
class EffectShortcutsWriteException implements Exception {
  /// Creates the exception for the preference stored under [key].
  const EffectShortcutsWriteException(this.key);

  /// The preference that was not saved.
  final String key;

  @override
  String toString() => 'EffectShortcutsWriteException: $key was not saved';
}
