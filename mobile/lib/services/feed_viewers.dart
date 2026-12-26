// ABOUTME: Remembers which open screens show a hashtag or a profile.
// ABOUTME: The relay request they share ends with the last of them.

/// The open screens that show each hashtag or profile.
///
/// Keeps the screens rather than a count, because one may register more than
/// once.
class FeedViewers {
  final Map<String, Set<Object>> _viewers = {};

  /// Records that [viewer] shows [subject].
  void add(String subject, Object viewer) =>
      (_viewers[subject] ??= Set.identity()).add(viewer);

  /// Forgets [viewer]; returns whether it was the last to show [subject].
  bool remove(String subject, Object viewer) {
    final viewers = _viewers[subject];
    if (viewers == null || !viewers.remove(viewer) || viewers.isNotEmpty) {
      return false;
    }
    _viewers.remove(subject);
    return true;
  }
}
