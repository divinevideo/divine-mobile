// ABOUTME: Presents the same pending publications on avatars and profile cards.
// ABOUTME: The player underneath a card is excluded even before playback starts.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/repositories/new_profile_videos_repository.dart';

part 'new_profile_videos_state.dart';

/// The ID matches copies missing an address; the key also matches edits.
typedef PlayingVideoIdentity = ({String id, String key});

class NewProfileVideosCubit extends Cubit<NewProfileVideosState> {
  NewProfileVideosCubit({
    required NewProfileVideosRepository repository,
    required this.profilePubkey,
    this.playingVideo,
  }) : _repository = repository,
       super(const NewProfileVideosState()) {
    _subscription = repository.watch(profilePubkey).listen((videos) {
      if (!isClosed) {
        final playingId = playingVideo?.id.toLowerCase();
        final playingKey = playingId != null && playingVideo?.key == playingId
            ? repository.knownPublicationKey(profilePubkey, playingId)
            : playingVideo?.key;
        emit(
          NewProfileVideosState(
            videos: [
              for (final video in videos)
                if (video.feedDedupKey != playingKey &&
                    video.id.toLowerCase() != playingId)
                  video,
            ],
          ),
        );
      }
    }, onError: addError);
  }

  final NewProfileVideosRepository _repository;
  final String profilePubkey;

  final PlayingVideoIdentity? playingVideo;
  late final StreamSubscription<List<VideoEvent>> _subscription;

  void refresh() => _repository.refresh(profilePubkey);

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
