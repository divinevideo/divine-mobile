// ABOUTME: BLoC backing the search field on the followers/following screens
// ABOUTME: Owns the query and lazily resolves display names for matching

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:profile_repository/profile_repository.dart';

part 'follow_list_search_event.dart';
part 'follow_list_search_state.dart';

/// BLoC that filters a follower/following list by a search query.
///
/// The list itself stays owned by the screen's list BLoC — this one only
/// holds the query plus the display names needed to match against it, and
/// exposes the filter through [FollowListSearchState.visibleFrom]. That keeps
/// the two lists from drifting apart: there is exactly one source of pubkeys.
///
/// Matches come from two sides:
///
///  * **Server-side.** [FollowRepository.searchFollowList] asks the API which
///    members of this list match, best match first. Its answer is shown as it
///    is, in its order.
///  * **On-device.** Names already cached on this device are read in one
///    local pass, alongside the API request. They find the list members the
///    API does not index, which go after the API's matches. Only when the API
///    cannot answer are the remaining names requested from the network, in
///    chunks, re-emitting after each one so late names still land. A pubkey
///    whose profile never resolves matches on its generated fallback name —
///    the same name the list tile renders. Those matches are ranked by
///    [FollowListMatchStrength].
///
/// The screen keeps showing the last results until the cached names are read
/// and the API has answered, then switches once. A name that resolves later
/// goes below the rows already shown ([FollowListSearchState.matchOrder]), and
/// [FollowListSearchState.isSearching] tells the screen whether more can still
/// arrive.
class FollowListSearchBloc
    extends Bloc<FollowListSearchEvent, FollowListSearchState> {
  /// Creates the search BLoC.
  ///
  /// [subjectPubkey] is whose list this is, and [listKind] which side of it —
  /// together they address the server-side search. An empty [subjectPubkey]
  /// runs on-device matching only. Once the real key resolves, the own-list
  /// screens build a replacement from this BLoC's state, which reruns an
  /// active query.
  ///
  /// [profileRepository] is nullable because `profileRepositoryProvider` is
  /// gated on Nostr readiness and hands over the real instance after cold
  /// start. The late instance arrives via
  /// [FollowListSearchProfileRepositoryChanged].
  FollowListSearchBloc({
    required FollowRepository followRepository,
    required String subjectPubkey,
    required FollowListKind listKind,
    ProfileRepository? profileRepository,
    FollowListSearchState initialState = const FollowListSearchState(),
  }) : _followRepository = followRepository,
       _subjectPubkey = subjectPubkey,
       _listKind = listKind,
       _profileRepository = profileRepository,
       super(
         initialState.copyWith(
           candidatePubkeys: List.unmodifiable(initialState.candidatePubkeys),
           searchTerms: Map.unmodifiable(initialState.searchTerms),
           remoteMatches: List.unmodifiable(initialState.remoteMatches),
           matchOrder: List.unmodifiable(initialState.matchOrder),
           lookedUpPubkeys: Set.unmodifiable(initialState.lookedUpPubkeys),
         ),
       ) {
    on<FollowListSearchQueryChanged>(
      _onQueryChanged,
      transformer: debounceRestartable(),
    );
    on<FollowListSearchProfileRepositoryChanged>(
      _onProfileRepositoryChanged,
      transformer: restartable(),
    );
    if (initialState.isActive) {
      add(
        FollowListSearchQueryChanged(
          initialState.query,
          initialState.candidatePubkeys,
        ),
      );
    }
  }

  final FollowRepository _followRepository;
  final FollowListKind _listKind;

  final String _subjectPubkey;

  /// Swappable rather than final for the same reason as
  /// `ConversationListBloc._profileRepository`: re-pointing this one field is
  /// cheaper than re-keying the `BlocProvider`, which would tear down the
  /// screen subtree and the user's in-flight query with it.
  ProfileRepository? _profileRepository;

  int _resolveGeneration = 0;

  /// Whether the API answered the active query; names are requested from the
  /// network only once it could not.
  Future<bool> _remoteAnswered = Future.value(false);

  Future<void> _onQueryChanged(
    FollowListSearchQueryChanged event,
    Emitter<FollowListSearchState> emit,
  ) async {
    final trimmed = event.query.trim();
    // A single character matches almost everything and would fan out a
    // profile fetch per list entry, so treat it as "not searching". Text
    // holding a private key is never sent, so it is "not searching" too.
    final query =
        trimmed.length < minSearchQueryLength ||
            NostrKeyUtils.containsPrivateKey(trimmed)
        ? ''
        : trimmed;

    // Remote matches answer one query, so they carry over only when it is
    // unchanged, as when a replacement bloc re-runs it. The rows on screen stay
    // until the new results are ready.
    final sameQuery = state.query == query;
    _emitOrdered(
      emit,
      state.copyWith(
        query: query,
        candidatePubkeys: event.candidatePubkeys,
        remoteMatches: sameQuery ? state.remoteMatches : const [],
        nameLookup: query.isNotEmpty && _profileRepository != null
            ? FollowListNameLookup.cache
            : FollowListNameLookup.done,
        remoteSearch: query.isNotEmpty && _subjectPubkey.isNotEmpty
            ? FollowListRemoteSearch.pending
            : FollowListRemoteSearch.none,
      ),
    );

    final remoteAnswered = _remoteAnswered = _searchRemotely(
      emit,
      query: query,
    );
    await Future.wait([_resolveSearchTerms(emit), remoteAnswered]);
  }

  /// Ask the API which members of this list match [query], and return whether
  /// it answered.
  ///
  /// Silent on failure by contract — [FollowRepository.searchFollowList]
  /// returns `null` when the search cannot be answered, and the on-device
  /// pass below then requests the names it is missing.
  Future<bool> _searchRemotely(
    Emitter<FollowListSearchState> emit, {
    required String query,
  }) async {
    if (query.isEmpty || _subjectPubkey.isEmpty) return false;

    List<String>? matches;
    try {
      matches = await _followRepository.searchFollowList(
        pubkey: _subjectPubkey,
        query: query,
        kind: _listKind,
      );
    } catch (error, stackTrace) {
      // The contract says this never throws. If it does, the on-device pass
      // still answers, and the search must not stay pending forever.
      addError(error, stackTrace);
    }

    if (emit.isDone) return false;
    // Guard against a slow response landing after the user retyped.
    if (state.query != query) return false;
    _emitOrdered(
      emit,
      state.copyWith(
        remoteMatches: matches == null ? null : List.unmodifiable(matches),
        remoteSearch: matches == null
            ? FollowListRemoteSearch.none
            : FollowListRemoteSearch.answered,
      ),
    );
    return matches != null;
  }

  Future<void> _onProfileRepositoryChanged(
    FollowListSearchProfileRepositoryChanged event,
    Emitter<FollowListSearchState> emit,
  ) async {
    if (identical(event.repository, _profileRepository)) return;
    _profileRepository = event.repository;
    _resolveGeneration++;
    // Drop the terms resolved through the previous repository: a pubkey it
    // could not reach was pinned to its fallback name, and the resolve pass
    // skips anything already in the map. Without this, "the repository just
    // improved" could never actually improve a name. What it already asked
    // for goes too, so the new repository's first answers count as pending.
    _emitOrdered(
      emit,
      state.copyWith(
        searchTerms: const {},
        lookedUpPubkeys: const {},
        nameLookup: state.isActive && event.repository != null
            ? FollowListNameLookup.cache
            : FollowListNameLookup.done,
      ),
    );
    // A query typed before the repository resolved matched on fallback names
    // only; complete it now that real profiles are reachable.
    await _resolveSearchTerms(emit);
  }

  /// Fill [FollowListSearchState.searchTerms] for candidates that have none.
  ///
  /// No-ops unless a query is active, so an untouched search field never
  /// triggers profile traffic. Moves [FollowListSearchState.nameLookup] from
  /// the cache to the network, and on to done once the API has answered or
  /// every name has been requested at least once; requesting again the names
  /// that did not come back carries on after that.
  Future<void> _resolveSearchTerms(Emitter<FollowListSearchState> emit) async {
    final repository = _profileRepository;
    final query = state.query;
    if (query.isEmpty || repository == null) return;

    final generation = ++_resolveGeneration;
    // Sorted before chunking: the own lists arrive in Smart order, which comes
    // from message history, and lookups must not reveal it chunk by chunk.
    final unresolved =
        state.candidatePubkeys
            .where((pubkey) => !state.searchTerms.containsKey(pubkey))
            .toSet()
            .toList()
          ..sort();

    // Names on this device need no network, so every cached match is known
    // before the first results show, instead of trickling in behind each
    // chunk's network request.
    final cached = await _cachedSearchTerms(repository, unresolved);
    if (!_canEmitResolve(emit, generation, repository, query)) return;
    _emitOrdered(
      emit,
      state.copyWith(
        searchTerms: cached.isEmpty ? null : {...state.searchTerms, ...cached},
        nameLookup: FollowListNameLookup.network,
      ),
    );

    // The API's answer covers every member it indexes, so the network could
    // only add one it does not, at the cost of a request per list member.
    final remoteAnswered = await _remoteAnswered;
    if (!_canEmitResolve(emit, generation, repository, query)) return;
    if (remoteAnswered) {
      emit(state.copyWith(nameLookup: FollowListNameLookup.done));
      return;
    }

    final lookedUp = state.lookedUpPubkeys;
    final uncached = unresolved.where((pubkey) => !cached.containsKey(pubkey));
    final firstRequests = uncached
        .where((pubkey) => !lookedUp.contains(pubkey))
        .toList();
    final retries = uncached.where(lookedUp.contains).toList();

    final isCurrent = await _requestNames(
      emit,
      firstRequests,
      generation: generation,
      repository: repository,
      query: query,
    );
    if (!isCurrent) return;
    emit(state.copyWith(nameLookup: FollowListNameLookup.done));

    await _requestNames(
      emit,
      retries,
      generation: generation,
      repository: repository,
      query: query,
    );
  }

  /// Search terms for whichever of [pubkeys] have a profile on this device.
  Future<Map<String, FollowListSearchTerm>> _cachedSearchTerms(
    ProfileRepository repository,
    List<String> pubkeys,
  ) async {
    final terms = <String, FollowListSearchTerm>{};
    for (var i = 0; i < pubkeys.length; i += searchCachedProfileReadChunkSize) {
      final chunk = pubkeys
          .skip(i)
          .take(searchCachedProfileReadChunkSize)
          .toSet();
      try {
        final profiles = await repository.getCachedProfiles(
          pubkeys: chunk.toList(),
        );
        for (final profile in profiles) {
          if (chunk.contains(profile.pubkey)) {
            terms[profile.pubkey] = FollowListSearchTerm.fromProfile(profile);
          }
        }
      } catch (error, stackTrace) {
        // The network pass still requests this chunk.
        addError(error, stackTrace);
      }
    }
    return terms;
  }

  /// Request [pubkeys] from the network in chunks and merge the names found.
  ///
  /// Returns false once this pass has been superseded.
  Future<bool> _requestNames(
    Emitter<FollowListSearchState> emit,
    List<String> pubkeys, {
    required int generation,
    required ProfileRepository repository,
    required String query,
  }) async {
    for (var i = 0; i < pubkeys.length; i += searchProfileResolveChunkSize) {
      if (!_canEmitResolve(emit, generation, repository, query)) return false;
      final chunk = pubkeys
          .skip(i)
          .take(searchProfileResolveChunkSize)
          .toList();

      var fetched = const <String, UserProfile>{};
      try {
        fetched = await repository.fetchBatchProfiles(pubkeys: chunk);
      } catch (error, stackTrace) {
        // Expected offline and on relay timeouts. Record no name: the chunk
        // still matches on generated names through [visibleFrom], and leaving
        // it out of the map is what lets the next pass retry it. Writing
        // fallbacks here would pin these rows to a generated name for the
        // lifetime of the screen.
        addError(error, stackTrace);
      }

      if (!_canEmitResolve(emit, generation, repository, query)) return false;
      final resolved = {
        for (final entry in fetched.entries)
          if (chunk.contains(entry.key))
            entry.key: FollowListSearchTerm.fromProfile(entry.value),
      };
      final newlyLookedUp = !state.lookedUpPubkeys.containsAll(chunk);
      if (resolved.isEmpty && !newlyLookedUp) continue;
      _emitOrdered(
        emit,
        state.copyWith(
          searchTerms: resolved.isEmpty
              ? null
              : {...state.searchTerms, ...resolved},
          lookedUpPubkeys: newlyLookedUp
              ? {...state.lookedUpPubkeys, ...chunk}
              : null,
        ),
      );
    }
    return _canEmitResolve(emit, generation, repository, query);
  }

  /// Emit [next] with the results to show for it.
  ///
  /// Until its results are ready, the rows on screen stay as they are. The
  /// first results for a query are ranked by [FollowListMatchStrength]; after
  /// that, rows already in [FollowListSearchState.matchOrder] keep their place
  /// and new matches go after them, so a late name never moves a row the user
  /// is looking at.
  void _emitOrdered(
    Emitter<FollowListSearchState> emit,
    FollowListSearchState next,
  ) {
    if (!next.isActive) {
      emit(next.copyWith(shownQuery: '', matchOrder: const []));
      return;
    }
    if (!next._resultsReady) {
      emit(next);
      return;
    }
    final shown = next.shownQuery == next.query
        ? next
        : next.copyWith(shownQuery: next.query, matchOrder: const []);
    emit(
      shown.copyWith(
        matchOrder: List.unmodifiable(
          shown.visibleFrom(shown.candidatePubkeys),
        ),
      ),
    );
  }

  bool _canEmitResolve(
    Emitter<FollowListSearchState> emit,
    int generation,
    ProfileRepository repository,
    String query,
  ) {
    return !emit.isDone &&
        generation == _resolveGeneration &&
        identical(repository, _profileRepository) &&
        state.query == query;
  }
}
