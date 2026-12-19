part of 'new_profile_videos_cubit.dart';

/// What someone posted since the viewer's last visit.
class NewProfileVideosState extends Equatable {
  /// Creates the state; by default nothing new is known.
  const NewProfileVideosState({this.videos = const [], this.since});

  /// Videos posted after [since] and not watched yet, newest first.
  final List<VideoEvent> videos;

  /// The viewer's last visit, or null until one is found.
  final DateTime? since;

  /// Midnights between [moment] and [now], so last night is yesterday.
  ///
  /// Never negative: a device clock set back puts [moment] in the future.
  static int calendarDaysSince(DateTime moment, {required DateTime now}) {
    // UTC dates, so a clock change never shortens a day.
    final days = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(moment.year, moment.month, moment.day)).inDays;
    return math.max(0, days);
  }

  @override
  List<Object?> get props => [videos, since];
}
