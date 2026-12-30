part of 'private_videos_cubit.dart';

/// State for the [PrivateVideosCubit].
class PrivateVideosState extends Equatable {
  const PrivateVideosState({this.videos = const [], this.request = 0});

  /// The hidden videos, last hidden first. Empty until they were read.
  final List<PrivateVideo> videos;

  /// Counts reads from the start, so an overtaken answer is dropped. Zero
  /// before the first one.
  final int request;

  @override
  List<Object?> get props => [videos, request];
}
