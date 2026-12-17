part of 'new_profile_videos_cubit.dart';

/// What someone posted since the viewer's last visit.
class NewProfileVideosState extends Equatable {
  /// Creates the state; by default nothing new is known.
  const NewProfileVideosState({this.videos = const [], this.since});

  /// Videos posted after [since] and not watched yet, newest first.
  final List<VideoEvent> videos;

  /// The viewer's last visit, or null until one is found.
  final DateTime? since;

  @override
  List<Object?> get props => [videos, since];
}
