// ABOUTME: Stores local For You frequency choices independently for each viewer.
// ABOUTME: Reduces repeat appearances on new pages without blocking a creator.

import 'package:models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ForYouCreatorPreferences {
  const ForYouCreatorPreferences(this._prefs, this._viewer);

  final SharedPreferences _prefs;
  final String _viewer;

  static const storagePrefix = 'for_you_show_less:';
  static String storageKey(String viewer) => '$storagePrefix$viewer';

  Set<String> get _creators {
    final stored = _prefs.get(storageKey(_viewer));
    return stored is List ? stored.whereType<String>().toSet() : <String>{};
  }

  bool contains(String creator) => _creators.contains(creator);

  Future<bool> setReduced(String creator, {required bool reduced}) async {
    if (_viewer.isEmpty || creator.isEmpty || creator == _viewer) return false;
    final wasReduced = contains(creator);
    var saved = false;
    try {
      saved = await _write(creator, reduced: reduced);
    } finally {
      if (!saved) await _putBack(creator, reduced: wasReduced);
    }
    return saved;
  }

  Future<bool> _write(String creator, {required bool reduced}) {
    final creators = _creators;
    if (reduced) {
      creators.add(creator);
    } else {
      creators.remove(creator);
    }
    final key = storageKey(_viewer);
    return creators.isEmpty
        ? _prefs.remove(key)
        : _prefs.setStringList(key, creators.toList());
  }

  /// Undoes a write that was not saved.
  ///
  /// SharedPreferences keeps the unsaved value in memory, and so does Android,
  /// so reloading would read it again. A reload also replaces every cached
  /// setting, including one that is being saved right now.
  Future<void> _putBack(String creator, {required bool reduced}) async {
    try {
      await _write(creator, reduced: reduced);
    } on Object {
      // Memory holds the old choice before this write can fail.
    }
  }

  /// Keep the first and every third subsequent appearance per selected creator.
  /// Count only newly appended results so pagination cannot remove a playing
  /// video or filter a previously reduced page a second time.
  static List<VideoEvent> applyToPage(
    List<VideoEvent> videos,
    SharedPreferences? prefs,
    String? viewer, {
    int keepPrefix = 0,
  }) {
    if (prefs == null || viewer == null || viewer.isEmpty) return videos;
    final creators = ForYouCreatorPreferences(prefs, viewer)._creators;
    if (creators.isEmpty) return videos;
    final counts = <String, int>{};
    final kept = videos.take(keepPrefix).toList();
    for (final video in videos.skip(keepPrefix)) {
      if (creators.contains(video.pubkey)) {
        final count = counts[video.pubkey] ?? 0;
        counts[video.pubkey] = count + 1;
        if (count % 3 != 0) continue;
      }
      kept.add(video);
    }
    return kept;
  }
}
