// ABOUTME: Lists the account's hidden videos for its own profile.
// ABOUTME: Reads the list again whenever a video is hidden or made public.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/repositories/private_videos_repository.dart';

part 'private_videos_state.dart';

class PrivateVideosCubit extends Cubit<PrivateVideosState>
    with CloseGuardedEmit<PrivateVideosState> {
  PrivateVideosCubit({required PrivateVideosRepository repository})
    : _repository = repository,
      super(const PrivateVideosState()) {
    _changes = repository.changes.listen((_) {
      // A list nobody opened yet is read when it is opened.
      if (state.request > 0) unawaited(load());
    });
  }

  final PrivateVideosRepository _repository;
  late final StreamSubscription<void> _changes;

  /// Reads the hidden videos, keeping the ones on screen meanwhile and when
  /// it fails.
  ///
  /// Without [allowUserInteraction], an account whose signer app would ask for
  /// approval keeps the list it has.
  Future<void> load({bool allowUserInteraction = true}) async {
    if (isClosed) return;
    final request = state.request + 1;
    emit(PrivateVideosState(videos: state.videos, request: request));
    try {
      final videos = await _repository.fetchAll(
        allowUserInteraction: allowUserInteraction,
      );
      if (isClosed || state.request != request) return;
      emit(PrivateVideosState(videos: videos, request: request));
    } on PrivateVideoException catch (error, stackTrace) {
      if (isClosed || state.request != request) return;
      addError(error, stackTrace);
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
