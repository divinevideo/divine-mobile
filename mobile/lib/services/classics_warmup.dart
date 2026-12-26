// ABOUTME: Stores a new account's device-local progress from Classics to For You.

import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// Tracks a new account's progress through the Classics-first Home default.
///
/// Home starts in Classics until the account has watched 100 distinct
/// videos, then switches to For You. Completion leaves only a marker, so
/// [isEnrolled] stays true afterwards.
final class ClassicsWarmup {
  ClassicsWarmup(this._prefs, this._viewer);

  final SharedPreferences _prefs;
  final String _viewer;
  final _progress = StreamController<void>.broadcast();

  /// Successful writes to this account's warmup history.
  Stream<void> get progress => _progress.stream;

  Future<void> _writes = Future<void>.value();
  bool _closed = false;

  static const storagePrefix = 'classics_warmup_';
  static const _viewTarget = 100;
  static const _completed = 'complete';

  static String storageKey(String pubkey) => '$storagePrefix$pubkey';

  /// Whether [pubkey] has a warmup record. Stays true after completion.
  static bool isEnrolled(SharedPreferences? prefs, String? pubkey) =>
      pubkey != null && (prefs?.containsKey(storageKey(pubkey)) ?? false);

  /// Whether [pubkey] is enrolled and has not reached the completion marker.
  static bool startsInClassics(SharedPreferences? prefs, String? pubkey) =>
      activeViews(prefs, pubkey) != null;

  /// The logical video keys watched during an active warmup.
  static List<String>? activeViews(SharedPreferences? prefs, String? pubkey) {
    if (pubkey == null) return null;
    final views = prefs?.getStringList(storageKey(pubkey));
    return views != null && !views.contains(_completed) ? views : null;
  }

  static Future<void> enroll(SharedPreferences prefs, String pubkey) async {
    if (isEnrolled(prefs, pubkey)) return;
    await _save(prefs, pubkey, []);
  }

  /// Records a logical video once and serializes the native writes.
  ///
  /// A failure reaches only this call's caller. It never fails later views or
  /// [close], which account cleanup awaits.
  Future<void> recordView(String videoKey) {
    if (_closed) return Future<void>.value();
    final write = _writes.then((_) async {
      final views = _prefs.getStringList(storageKey(_viewer));
      if (views == null ||
          views.contains(_completed) ||
          views.contains(videoKey)) {
        return;
      }
      final saved = await _save(
        _prefs,
        _viewer,
        views.length + 1 >= _viewTarget ? [_completed] : [...views, videoKey],
        previous: views,
      );
      if (saved) _progress.add(null);
    });
    _writes = write.then<void>(
      (_) {},
      onError: (Object _) {
        // The caller of this view receives the failure through [write].
      },
    );
    return write;
  }

  /// Prevents new writes and waits for any native write before account cleanup.
  Future<void> close() async {
    _closed = true;
    await _writes;
    await _progress.close();
  }

  static Future<bool> _save(
    SharedPreferences prefs,
    String pubkey,
    List<String> views, {
    List<String>? previous,
  }) async {
    final key = storageKey(pubkey);
    if (await _write(prefs, key, views)) return true;

    // A refused write leaves the optimistic value in the preferences cache.
    // Restore the previous progress so a retry starts from the accepted value.
    final restored = await _write(prefs, key, previous);
    Log.warning(
      restored
          ? 'Could not save Classics progress'
          : 'Could not save or restore Classics progress',
      name: 'ClassicsWarmup',
      category: LogCategory.storage,
    );
    return false;
  }

  static Future<bool> _write(
    SharedPreferences prefs,
    String key,
    List<String>? views,
  ) async {
    try {
      return views == null
          ? await prefs.remove(key)
          : await prefs.setStringList(key, views);
    } on Exception {
      // This device preference must never prevent sign-in or playback.
      return false;
    }
  }
}
