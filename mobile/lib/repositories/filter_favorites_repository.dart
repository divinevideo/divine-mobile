// ABOUTME: Keeps the colour filters the creator starred, which the video
// ABOUTME: editor's filter picker shows first.

import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/repositories/saved_names_store.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show FilterModel;
import 'package:shared_preferences/shared_preferences.dart';

/// The filters the creator starred, which the filter picker shows before its
/// categories.
///
/// They are stored as filter names ([FilterModel.name]). A name this build
/// does not know, from a newer version or a filter since removed, is left out
/// of [favorites], so the picker never meets it, but stays stored, so going
/// back to a version that knows it brings it back.
///
/// The list describes how the person holding the phone edits, not the account
/// they post from: it holds nothing but filter names, so it is declared in
/// [deviceScopedPrefsKeys] and stays across an account switch.
class FilterFavoritesRepository {
  /// Creates a repository over [prefs].
  FilterFavoritesRepository(SharedPreferences prefs)
    : _store = SavedNamesStore(prefs);

  /// The names of the favourite filters, in the order they were added.
  static const String favoritesKey = 'video_editor_favorite_filters';

  /// Device-scoped, not account data. Declared beside the key so the
  /// preference-key guard can classify it.
  static const List<String> deviceScopedPrefsKeys = [favoritesKey];

  final SavedNamesStore _store;

  /// The favourite filters this build knows, each once, in the order they
  /// were added.
  List<FilterModel> get favorites => List.unmodifiable([
    for (final name in _store.read(favoritesKey).toSet())
      ?editorFilterNamed(name),
  ]);

  /// Stars the filter called [name], adding it to the end of the favourites,
  /// or takes it out of them when it is one already. Completes with whether
  /// it is a favourite once the change is saved.
  ///
  /// Each change waits for the one before and decides from what that one
  /// saved; see [SavedNamesStore].
  ///
  /// Throws [SavedNamesWriteException] when the platform does not save the
  /// change, and whatever [SharedPreferences] throws. Either way the
  /// favourites stay as they were.
  Future<bool> toggleFavorite(String name) => _store.toggle(favoritesKey, name);
}
