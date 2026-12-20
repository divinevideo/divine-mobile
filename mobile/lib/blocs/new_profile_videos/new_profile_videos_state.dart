part of 'new_profile_videos_cubit.dart';

/// Unwatched publications since the first playback, newest first.
class NewProfileVideosState extends Equatable {
  const NewProfileVideosState({this.videos = const []});

  final List<VideoEvent> videos;

  // VideoEvent compares only the ID. A relay can enrich the API copy
  // while the card is open, changing its playback key or deadline.
  @override
  List<Object?> get props => [
    for (final video in videos)
      (video.id, video.feedDedupKey, video.expirationTimestamp),
  ];
}
