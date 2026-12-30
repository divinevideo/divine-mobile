// ABOUTME: One owner's previous Monday-to-Monday UTC engagement.
// ABOUTME: People are distinct across the whole period, not added by day.

/// The verified counters in a closed week of the creator rollup.
class CreatorWeek {
  /// Creates a report for the week beginning at [start].
  const CreatorWeek({
    required this.start,
    required this.views,
    required this.viewers,
    required this.loops,
    required this.reactors,
    required this.commenters,
    required this.reposters,
  });

  /// First day of the closed UTC week.
  final DateTime start;

  /// Views on all the creator's posts during the period.
  final int views;

  /// Distinct viewers in the period.
  final int viewers;

  /// Playback loops, including partial loops.
  final double loops;

  /// Distinct people who reacted positively in the period.
  final int reactors;

  /// Distinct people who commented in the period.
  final int commenters;

  /// Distinct people who reposted in the period.
  final int reposters;
}
