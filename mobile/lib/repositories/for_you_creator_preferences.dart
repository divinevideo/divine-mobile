// ABOUTME: Stores local For You frequency choices independently for each viewer.
// ABOUTME: Reduces repeat appearances on new pages without blocking a creator.

import 'package:models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The platform refused to store a For You choice, for example because the disk
/// is full. An expected failure, not a bug.
class ForYouCreatorSaveException implements Exception {
  const ForYouCreatorSaveException();

  @override
  String toString() => 'ForYouCreatorSaveException: the choice was not saved';
}

/// The creators that one viewer chose to see less of in For You, on this device.
class ForYouCreatorPreferences {
  const ForYouCreatorPreferences(this._prefs, this._viewer);

  final SharedPreferences _prefs;
  final String _viewer;

  /// One in this many of a chosen creator's videos stays on a page.
  static const _keepOneIn = 3;

  static const storagePrefix = 'for_you_show_less:';
  static String storageKey(String viewer) => '$storagePrefix$viewer';

  Set<String> get _creators {
    final stored = _prefs.get(storageKey(_viewer));
    return stored is List ? stored.whereType<String>().toSet() : <String>{};
  }

  bool contains(String creator) => _creators.contains(creator);

  /// Shows fewer videos of [creator] on new For You pages, or all of them again.
  ///
  /// Throws, and keeps the previous choice:
  ///
  /// * [ForYouCreatorSaveException] if the platform refuses the write.
  /// * The platform's own error if the write fails.
  /// * [ArgumentError] if there is no viewer or [creator] is the viewer.
  Future<void> setReduced(String creator, {required bool reduced}) async {
    if (_viewer.isEmpty || creator.isEmpty || creator == _viewer) {
      throw ArgumentError('A viewer can only choose another account');
    }
    final wasReduced = contains(creator);
    var saved = false;
    try {
      saved = await _write(creator, reduced: reduced);
    } finally {
      if (!saved) await _putBack(creator, reduced: wasReduced);
    }
    if (!saved) throw const ForYouCreatorSaveException();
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

  /// Drops some videos of the creators that [viewer] chose to see less of.
  ///
  /// Of each page it keeps such a creator's 1st, 4th, 7th, ... video. The count
  /// starts again on every page. The first [keepPrefix] videos were loaded
  /// before: they stay and do not count, so loading more never removes a video
  /// that is playing or thins out an older page twice.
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
        if (count % _keepOneIn != 0) continue;
      }
      kept.add(video);
    }
    return kept;
  }
}
