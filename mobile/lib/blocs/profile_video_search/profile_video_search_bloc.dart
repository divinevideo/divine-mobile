// ABOUTME: BLoC for searching the videos of one profile by title, caption
// ABOUTME: and hashtag, on the device, over the profile's whole video list.

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/utils/local_search.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/video_search_entry.dart';
import 'package:videos_repository/videos_repository.dart';

part 'profile_video_search_event.dart';
part 'profile_video_search_state.dart';

/// Searches the videos of one profile.
///
/// The search API cannot be held to an author, so
/// [ProfileVideoSearchStarted] loads the profile's whole video list and
/// queries are matched against it here. Matches show while the list is still
/// loading.
class ProfileVideoSearchBloc
    extends Bloc<ProfileVideoSearchEvent, ProfileVideoSearchState> {
  ProfileVideoSearchBloc({
    required VideosRepository videosRepository,
    required String authorPubkey,
  }) : _videosRepository = videosRepository,
       _authorPubkey = authorPubkey,
       super(const ProfileVideoSearchState()) {
    on<ProfileVideoSearchStarted>(_onStarted, transformer: restartable());
    on<ProfileVideoSearchQueryChanged>(
      _onQueryChanged,
      transformer: debounceRestartable(),
    );
    on<ProfileVideoSearchVisibilityChanged>(_onVisibilityChanged);
  }

  final VideosRepository _videosRepository;
  final String _authorPubkey;

  Future<void> _onStarted(
    ProfileVideoSearchStarted event,
    Emitter<ProfileVideoSearchState> emit,
  ) async {
    emit(state.copyWith(status: ProfileVideoSearchStatus.loading));
    try {
      await emit.forEach(
        _videosRepository.loadAuthorCatalog(_authorPubkey),
        onData: (videos) {
          final entries = _entriesFor(videos);
          return state.copyWith(
            entries: entries,
            results: _find(state.query, entries),
          );
        },
      );
      emit(state.copyWith(status: ProfileVideoSearchStatus.success));
    } on Exception catch (e, stackTrace) {
      // Matrix-NO: loadAuthorCatalog surfaces API failures (Network/IO).
      addError(e, stackTrace);
      emit(state.copyWith(status: ProfileVideoSearchStatus.failure));
    }
  }

  void _onQueryChanged(
    ProfileVideoSearchQueryChanged event,
    Emitter<ProfileVideoSearchState> emit,
  ) {
    final trimmed = event.query.trim();
    final query =
        trimmed.length < minSearchQueryLength ||
            NostrKeyUtils.containsPrivateKey(trimmed)
        ? ''
        : trimmed;
    emit(state.copyWith(query: query, results: _find(query, state.entries)));
  }

  void _onVisibilityChanged(
    ProfileVideoSearchVisibilityChanged event,
    Emitter<ProfileVideoSearchState> emit,
  ) => emit(state.copyWith(results: _find(state.query, state.entries)));

  /// The entries for [videos], reusing those of videos that did not change:
  /// the list arrives again, longer, with each step of the load.
  List<LocalSearchEntry<VideoEvent>> _entriesFor(List<VideoEvent> videos) {
    final known = {for (final entry in state.entries) entry.item.id: entry};
    return [
      for (final video in videos)
        switch (known[video.id]) {
          final entry? when identical(entry.item, video) => entry,
          _ => videoSearchEntry(video),
        },
    ];
  }

  List<VideoEvent> _find(
    String query,
    List<LocalSearchEntry<VideoEvent>> entries,
  ) => _videosRepository.applyContentPreferences(
    rankLocalSearch(
      videoSearchText(query),
      entries,
      nearMissesAsFallback: true,
    ),
    // As on the profile itself, which lists replies and every shape.
    includeFeedShape: false,
    includeReplyOnly: true,
  );
}
