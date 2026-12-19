part of 'new_profile_videos_cubit.dart';

/// Unwatched publications since the first playback, newest first.
class NewProfileVideosState extends Equatable {
  const NewProfileVideosState({this.videos = const []});

  final List<VideoEvent> videos;

  @override
  List<Object?> get props => [videos];
}
