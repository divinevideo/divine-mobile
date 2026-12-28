// ABOUTME: Keeps the photographic stickers the creator last put on a video,
// ABOUTME: which the video editor's sticker sheet shows first.

import 'package:openvine/repositories/saved_names_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The stickers of the bundled catalog the creator used last, newest first.
///
/// They are stored as asset paths. One this build does not bundle, from a
/// newer version or a sticker since removed, stays stored and is for the
/// caller to skip.
///
/// The list describes how the person holding the phone edits, not the account
/// they post from: it holds nothing but names of bundled files, so it is
/// declared in [deviceScopedPrefsKeys] and stays across an account switch.
class RecentStickersRepository {
  /// Creates a repository over [prefs].
  RecentStickersRepository(SharedPreferences prefs)
    : _store = SavedNamesStore(prefs);

  /// The asset paths of the stickers used last, newest first.
  static const String recentKey = 'video_editor_recent_stickers';

  /// Device-scoped, not account data. Declared beside the key so the
  /// preference-key guard can classify it.
  static const List<String> deviceScopedPrefsKeys = [recentKey];

  /// How many stickers are kept: one row of the sheet on a phone.
  static const int maxCount = 5;

  final SavedNamesStore _store;

  /// The asset paths of the stickers used last, newest first.
  List<String> get assetPaths => List.unmodifiable(_store.read(recentKey));

  /// Puts the sticker at [assetPath] first, and forgets the oldest once there
  /// are more than [maxCount].
  ///
  /// Throws [SavedNamesWriteException] when the platform does not save the
  /// change, and whatever [SharedPreferences] throws. Either way the list
  /// stays as it was.
  Future<void> remember(String assetPath) => _store.update(
    recentKey,
    (paths) => [
      assetPath,
      ...paths.where((path) => path != assetPath),
    ].take(maxCount).toList(),
  );
}
