// ABOUTME: Presents the same pending publications on avatars and profile cards.
// ABOUTME: The player underneath a card is excluded even before playback starts.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/repositories/new_profile_videos_repository.dart';

part 'new_profile_videos_state.dart';

class NewProfileVideosCubit extends Cubit<NewProfileVideosState> {
  NewProfileVideosCubit({
    required NewProfileVideosRepository repository,
    required this.profilePubkey,
    this.playingVideoId,
  }) : _repository = repository,
       super(const NewProfileVideosState()) {
    _subscription = repository.watch(profilePubkey).listen((videos) {
      if (!isClosed) {
        emit(
          NewProfileVideosState(
            videos: [
              for (final video in videos)
                if (video.feedDedupKey != playingVideoId &&
                    video.id != playingVideoId)
                  video,
            ],
          ),
        );
      }
    }, onError: addError);
  }

  final NewProfileVideosRepository _repository;
  final String profilePubkey;

  /// The playing publication's feed key, or the event ID for legacy callers.
  final String? playingVideoId;
  late final StreamSubscription<List<VideoEvent>> _subscription;

  void refresh() => _repository.refresh(profilePubkey);

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
