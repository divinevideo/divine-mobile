// ABOUTME: Short-lived For You preferences scoped to one feed session.
// ABOUTME: Leaves the active player, its neighbours and new creators in place.
import 'dart:math' as math;

import 'package:models/models.dart';

class HomeSessionTaste {
  int? _revision;
  int _frontier = -1;
  final _signals = <String, ({String? topic, String? sound, bool positive})>{};

  static final _allowed = RegExp(r'^[a-z0-9_-]{1,64}$');

  Iterable<String> _topics(VideoEvent video) => [
    ...video.categories,
    ...video.hashtags,
  ].map((s) => s.toLowerCase()).where(_allowed.hasMatch);

  String? headerFor(int revision) {
    if (revision != _revision || _signals.isEmpty) return null;
    final header = _signals.values
        .where((signal) => signal.topic != null)
        .map((s) => "${s.positive ? '+' : '-'}${s.topic}")
        .join(',');
    return header.isEmpty ? null : header;
  }

  String? seedFor(int revision) => revision == _revision
      ? _signals.entries.where((s) => s.value.positive).lastOrNull?.key
      : null;

  void record(
    VideoEvent video,
    Duration watched,
    int revision, {
    bool liked = false,
  }) {
    if (revision != _revision) {
      _signals.clear();
      _revision = revision;
      _frontier = -1;
    }
    final ms = watched.inMilliseconds;
    final duration = video.duration ?? 0;
    final positive = liked || (duration > 0 && ms >= duration * 1500);
    if (!positive && (ms <= 0 || ms >= 1000)) return;
    final topic = _topics(video).firstOrNull;
    // A positive seed can still surface item neighbours and the same sound
    // even when the upload has no topic labels.
    final sound = video.audioEventId;
    if (topic == null && sound == null && !positive) return;
    _signals.remove(video.id);
    _signals[video.id] = (topic: topic, sound: sound, positive: positive);
    if (_signals.length > 3) _signals.remove(_signals.keys.first);
  }

  List<VideoEvent>? rank(List<VideoEvent> videos, int ended, int active) {
    _frontier = math.max(_frontier, math.max(ended + 1, active));
    if (_signals.isEmpty) return null;
    final indices = [
      for (
        var i = math.max(5, _frontier + 2);
        i < math.min(20, videos.length);
        i++
      )
        if (videos[i].homePlacement?.cold == true &&
            videos[i].homePlacement?.runway == false)
          i,
    ];
    int score(int i) {
      final topics = _topics(videos[i]).toSet();
      return _signals.values
          .where(
            (s) =>
                topics.contains(s.topic) ||
                (s.sound != null && videos[i].audioEventId == s.sound),
          )
          .fold<int>(0, (sum, s) => sum + (s.positive ? 1 : -1));
    }

    final ranked = [...indices]
      ..sort((a, b) {
        final diff = score(b).compareTo(score(a));
        return diff == 0 ? a.compareTo(b) : diff;
      });
    if (indices.indexed.every((pair) => pair.$2 == ranked[pair.$1])) {
      return null;
    }
    final result = [...videos];
    for (final (i, slot) in indices.indexed) {
      result[slot] = videos[ranked[i]];
    }
    return result;
  }
}
