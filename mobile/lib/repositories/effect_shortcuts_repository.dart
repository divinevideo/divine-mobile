// ABOUTME: Keeps the effects the video editor's effects picker shows first:
// ABOUTME: the creator's favourites and the effects they used last (#11694).

import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/repositories/saved_names_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  EffectShortcutsRepository(SharedPreferences prefs)
    : _store = SavedNamesStore(prefs);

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

  final SavedNamesStore _store;

  /// The favourite effects this build knows, in the order they were added.
  List<EditorEffectType> get favorites => _typesOf(_store.read(favoritesKey));

  /// The effects this build knows that were used last, the latest first, at
  /// most [maxRecent].
  List<EditorEffectType> get recent =>
      List.unmodifiable(_typesOf(_store.read(recentKey)).take(maxRecent));

  /// Stars [type], adding it to the end of the favourites, or takes it out
  /// of them when it is one already. Completes with whether [type] is a
  /// favourite once the change is saved.
  ///
  /// Each change waits for the one before and decides from what that one
  /// saved; see [SavedNamesStore].
  ///
  /// Throws [SavedNamesWriteException] when the platform does not save the
  /// change, and whatever [SharedPreferences] throws. Either way the
  /// favourites stay as they were.
  Future<bool> toggleFavorite(EditorEffectType type) =>
      _store.toggle(favoritesKey, type.name);

  /// Records that [type] was used: it moves to the front of [recent], which
  /// drops its oldest effect past [maxRecent].
  ///
  /// Effects this build does not know are dropped rather than kept, as they
  /// would only take a known effect's place.
  ///
  /// Throws [SavedNamesWriteException] when the platform does not save the
  /// change, and whatever [SharedPreferences] throws. Either way the recent
  /// effects stay as they were.
  Future<void> recordUse(EditorEffectType type) => _store.update(
    recentKey,
    (names) => [
      type.name,
      for (final other in _typesOf(names))
        if (other != type) other.name,
    ].take(maxRecent).toList(),
  );

  /// The known effects named in [names], each once, in that order.
  static List<EditorEffectType> _typesOf(List<String> names) {
    final types = <EditorEffectType>{
      for (final name in names) ?EditorEffectType.byName(name),
    };
    return List.unmodifiable(types);
  }
}
