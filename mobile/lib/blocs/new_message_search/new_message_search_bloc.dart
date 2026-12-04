// ABOUTME: BLoC for the new message recipient search sheet.
// ABOUTME: Loads followed contacts and merges them with network search results.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/dm/dm_peer_name.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/user_ranking/user_ranking_signals_loader.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:user_ranking/user_ranking.dart';

part 'new_message_search_event.dart';
part 'new_message_search_state.dart';

/// BLoC for the new message sheet that loads followed contacts and searches
/// for users to start a DM conversation.
class NewMessageSearchBloc
    extends Bloc<NewMessageSearchEvent, NewMessageSearchState>
    with CloseGuardedEmit<NewMessageSearchState> {
  NewMessageSearchBloc({
    required ProfileRepository? profileRepository,
    required FollowRepository followRepository,
    required UserRankingSignalsLoader rankingSignalsLoader,
    required String currentUserPubkey,
    required ModerationPresentationResolver moderationPresentation,
    required bool Function(String pubkey) isRetiredRecipient,
    NewMessageSearchState? initialState,
  }) : _profileRepository = profileRepository,
       _followRepository = followRepository,
       _rankingSignalsLoader = rankingSignalsLoader,
       _currentUserPubkey = currentUserPubkey,
       _moderationPresentation = moderationPresentation,
       _isRetiredRecipient = isRetiredRecipient,
       super(
         _retained(
           initialState,
           rankingSignalsLoader,
           currentUserPubkey,
           isRetiredRecipient,
         ),
       ) {
    on<NewMessageSearchStarted>(_onStarted);
    on<NewMessageSearchQueryChanged>(
      _onQueryChanged,
      transformer: debounceRestartable(),
    );
    on<NewMessageSearchCleared>(_onCleared);
    on<NewMessageSearchPeerLabelsChanged>(_onPeerLabelsChanged);
    on<NewMessageSearchGroupModeChanged>(_onGroupModeChanged);
    on<NewMessageSearchRecipientToggled>(_onRecipientToggled);
    on<_NewMessageSearchVanishedPubkeysChanged>(_onVanishedPubkeysChanged);
    _subscribeToVanishedPubkeys();
  }

  static NewMessageSearchState _retained(
    NewMessageSearchState? snapshot,
    UserRankingSignalsLoader loader,
    String owner,
    bool Function(String pubkey) isRetiredRecipient,
  ) {
    if (snapshot == null) {
      return const NewMessageSearchState(isLoadingContacts: true);
    }
    // The viewer stays a search result, for a note to self, but is neither a
    // contact nor a group member.
    bool isOwner(String key) => pubkeysEqual(key, owner);
    bool eligible(String key) =>
        !isRetiredRecipient(key) && (isOwner(key) || loader.isEligible(key));
    List<UserProfile> keep(List<UserProfile> profiles) =>
        List.unmodifiable(profiles.where((p) => eligible(p.pubkey)));
    List<UserProfile> keepOthers(List<UserProfile> profiles) =>
        List.unmodifiable(
          profiles.where((p) => !isOwner(p.pubkey) && eligible(p.pubkey)),
        );
    return snapshot.copyWith(
      contacts: keepOthers(snapshot.contacts),
      results: keep(snapshot.results),
      networkResults: keep(snapshot.networkResults),
      selectedRecipients: keepOthers(snapshot.selectedRecipients),
      rankingSignals: Map.unmodifiable({
        for (final entry in snapshot.rankingSignals.entries)
          if (eligible(entry.key)) entry.key: entry.value,
      }),
    );
  }

  final ProfileRepository? _profileRepository;
  final FollowRepository _followRepository;
  final UserRankingSignalsLoader _rankingSignalsLoader;
  final String _currentUserPubkey;

  /// How each result's key is presented, so ranking and search match the
  /// name the row renders, including a withdrawn key's neutral label (#9963).
  final ModerationPresentationResolver _moderationPresentation;

  /// Whether a pubkey is a retired moderation account. Nothing reads one, so
  /// every send to it is refused, and the picker never offers it (#9711).
  final bool Function(String pubkey) _isRetiredRecipient;

  /// Live mirror of the durable `vanished_profiles` table.
  StreamSubscription<Set<String>>? _vanishedSubscription;

  Future<void> _onStarted(
    NewMessageSearchStarted event,
    Emitter<NewMessageSearchState> emit,
  ) async {
    final repository = _profileRepository;
    if (repository == null) return;
    // The viewer is found through search, not listed as a contact: a contact
    // list written by another Nostr client can self-follow.
    final pubkeys = _followRepository.followingPubkeys
        .where((pubkey) => _isCandidate(pubkey) && !_isSelf(pubkey))
        .toSet();
    Map<String, UserRankingSignals>? signals;
    try {
      signals = await _rankingSignalsLoader.load(pubkeys);
    } catch (error, stackTrace) {
      // An unavailable snapshot keeps the local picker usable. A successful
      // snapshot, even an empty one, is authoritative for eligibility.
      addError(
        asReportableError(error, context: '_onStarted') ?? error,
        stackTrace,
      );
    }
    if (isClosed || emit.isDone) return;
    final eligiblePubkeys = signals == null
        ? pubkeys.where(_rankingSignalsLoader.isEligible)
        : pubkeys.where(signals.containsKey);
    final List<UserProfile?> results;
    try {
      results = await Future.wait(
        eligiblePubkeys.map(
          (pubkey) => repository.getCachedProfile(pubkey: pubkey),
        ),
      );
    } catch (error, stackTrace) {
      addError(
        asReportableError(error, context: '_onStarted') ?? error,
        stackTrace,
      );
      // Nothing more is coming, so no later clear may wait on these contacts.
      if (!emit.isDone) {
        emitIfOpen(
          state.copyWith(
            status: state.status == NewMessageSearchStatus.loadingContacts
                ? NewMessageSearchStatus.idle
                : state.status,
            isLoadingContacts: false,
          ),
        );
      }
      return;
    }
    if (isClosed || emit.isDone) return;
    final profiles = {
      for (final profile in results.whereType<UserProfile>())
        if (signals != null || _rankingSignalsLoader.isEligible(profile.pubkey))
          profile.pubkey: profile,
    };
    final rankedPubkeys = rankUsers(
      [
        for (final pubkey in profiles.keys)
          signals?[pubkey] ?? UserRankingSignals(pubkey: pubkey),
      ],
      now: DateTime.now(),
      nameOf: (pubkey) => _peerNameFor(
        profiles[pubkey]!,
        vanishedPubkeys: state.vanishedPubkeys,
        labels: state.peerLabels,
      ),
      interactionTierFirst: true,
    );
    final previous = state.contacts.map((p) => p.pubkey).toSet();
    final ordered = [
      for (final profile in state.contacts)
        if (profiles.containsKey(profile.pubkey)) profile.pubkey,
      ...rankedPubkeys.where((key) => !previous.contains(key)),
    ];
    if (emit.isDone ||
        !emitIfOpen(
          _withRecomputedSearch(
            state.copyWith(
              status: state.status == NewMessageSearchStatus.loadingContacts
                  ? NewMessageSearchStatus.idle
                  : state.status,
              contacts: [for (final pubkey in ordered) profiles[pubkey]!],
              rankingSignals: Map.unmodifiable(signals ?? const {}),
              isLoadingContacts: false,
            ),
          ),
        )) {
      return;
    }
    _rankingSignalsLoader.refreshInBackground(ordered);
  }

  Future<void> _onQueryChanged(
    NewMessageSearchQueryChanged event,
    Emitter<NewMessageSearchState> emit,
  ) async {
    final repository = _profileRepository;
    final query = event.query.trim();
    final belowThreshold = query.length < minSearchQueryLength;

    // Below the search threshold only the whole note-to-self label is
    // matched: in Korean and Chinese it is one character.
    if (query.isEmpty ||
        NostrKeyUtils.containsPrivateKey(query) ||
        (belowThreshold && !_spellsNoteToSelf(query, state.peerLabels))) {
      emit(_withoutSearch());
      return;
    }

    // Filter contacts locally for immediate display
    emit(
      _withRecomputedSearch(
        state.copyWith(
          status: NewMessageSearchStatus.searching,
          query: query,
          networkResults: state.query == query
              ? state.networkResults
              : const [],
        ),
      ),
    );

    if (state.viewerProfile == null &&
        _matchesNoteToSelf(query, state.peerLabels)) {
      final viewerProfile = await _viewerProfile(repository);
      if (emit.isDone || state.query != query) return;
      emit(_withRecomputedSearch(state.copyWith(viewerProfile: viewerProfile)));
    }
    if (belowThreshold) {
      emit(state.copyWith(status: NewMessageSearchStatus.searchSuccess));
      return;
    }
    if (repository == null) return;
    try {
      final networkResults = (await repository.searchUsers(
        query: query,
        limit: 50,
        sortBy: profileSearchSortFollowers,
      )).where((profile) => _isCandidate(profile.pubkey)).toList();

      // Also dropped when the field was cleared while this was running.
      if (emit.isDone || state.query != query) return;
      Log.debug(
        'Query "$query": ${networkResults.length} network results',
        name: 'NewMessageSearchBloc',
        category: LogCategory.api,
      );

      emitIfOpen(
        _withRecomputedSearch(
          state.copyWith(
            status: NewMessageSearchStatus.searchSuccess,
            networkResults: networkResults,
          ),
        ),
      );
    } on Exception {
      if (emit.isDone || state.query != query) return;
      // On failure, keep the filtered local contacts visible
      emitIfOpen(state.copyWith(status: NewMessageSearchStatus.searchFailure));
    }
  }

  void _onCleared(
    NewMessageSearchCleared event,
    Emitter<NewMessageSearchState> emit,
  ) {
    emit(_withoutSearch());
    // This event is outside the query's debounce, so it cancels nothing there.
    // An empty query replaces one still waiting and ends the running search.
    addIfOpen(const NewMessageSearchQueryChanged(''));
  }

  /// [state] with no search in it, back on the spinner while contacts load.
  NewMessageSearchState _withoutSearch() => state.copyWith(
    status: state.isLoadingContacts
        ? NewMessageSearchStatus.loadingContacts
        : NewMessageSearchStatus.idle,
    query: '',
    results: const [],
    networkResults: const [],
  );

  void _onGroupModeChanged(
    NewMessageSearchGroupModeChanged event,
    Emitter<NewMessageSearchState> emit,
  ) {
    if (event.enabled == state.isGroupMode) return;
    // Cleared in both directions: a selection only means something inside
    // the mode, so none may be carried into it or out of it.
    emit(
      state.copyWith(
        isGroupMode: event.enabled,
        selectedRecipients: const [],
      ),
    );
  }

  void _onRecipientToggled(
    NewMessageSearchRecipientToggled event,
    Emitter<NewMessageSearchState> emit,
  ) {
    if (!state.isGroupMode) return;

    final pubkey = event.profile.pubkey;
    // The lists this bloc builds already leave out a retired recipient
    // (#9711). Refused here as well, so the selection cannot hold one whoever
    // dispatches this. The viewer is refused too: a group always includes its
    // sender, and whether one may name them again is still open (#8359).
    if (!_isCandidate(pubkey) || _isSelf(pubkey)) return;

    if (state.isSelected(pubkey)) {
      emit(
        state.copyWith(
          selectedRecipients: [
            for (final recipient in state.selectedRecipients)
              if (!pubkeysEqual(recipient.pubkey, pubkey)) recipient,
          ],
        ),
      );
      return;
    }

    if (state.isGroupFull) return;
    emit(
      state.copyWith(
        selectedRecipients: [...state.selectedRecipients, event.profile],
      ),
    );
  }

  /// Whether [pubkey] addresses the viewer.
  ///
  /// Case-insensitive, because a pubkey that reaches Divine from another
  /// client may be upper-case hex.
  bool _isSelf(String pubkey) => pubkeysEqual(pubkey, _currentUserPubkey);

  /// Whether [pubkey] is the viewer, who can be picked for a note to self but
  /// not added to a group.
  bool isViewer(String pubkey) => _isSelf(pubkey);

  /// Whether [pubkey] may be offered as a recipient: anyone but a retired
  /// moderation account. The viewer is offered too, for a note to self.
  bool _isCandidate(String pubkey) => !_isRetiredRecipient(pubkey);

  /// Whether [query] is part of "Me", the name the viewer's own row renders.
  ///
  /// The backend matches the viewer by their own name only, so without this
  /// a note to self could not be found by the name it is shown under.
  static bool _matchesNoteToSelf(String query, DmPeerLabels? labels) =>
      labels != null &&
      labels.noteToSelf.toLowerCase().contains(query.toLowerCase());

  /// Whether [query] is the whole of "Me", the name the viewer's row renders.
  static bool _spellsNoteToSelf(String query, DmPeerLabels? labels) =>
      labels != null && labels.noteToSelf.toLowerCase() == query.toLowerCase();

  /// The viewer's own profile from the local cache, or one carrying only the
  /// signed-in key when the cache has none. The row is named "Me" either way.
  Future<UserProfile> _viewerProfile(ProfileRepository? repository) async {
    UserProfile? cached;
    try {
      cached = await repository?.getCachedProfile(pubkey: _currentUserPubkey);
    } on Exception catch (error, stackTrace) {
      // Not Reportable: a cache read can fail, and the signed-in key is
      // enough to open the note to self.
      addError(error, stackTrace);
    }
    return cached ??
        UserProfile(
          pubkey: _currentUserPubkey,
          rawData: const {},
          createdAt: DateTime.fromMillisecondsSinceEpoch(0),
          eventId: '',
          hasAuthoritativeTimestamp: false,
        );
  }

  /// Filters contacts by the name the row renders, or by NIP-05.
  ///
  /// Matching the raw `bestDisplayName` is the defect #8204 fixed in
  /// `ConversationListBloc`: it lets a row be found by a string it does not
  /// show — a vanished peer surfacing under a generated "Adjective Animal N"
  /// the viewer has never seen — and hides it from the name it does show.
  List<UserProfile> _filterContacts(
    List<UserProfile> contacts,
    String query, {
    required Set<String> vanishedPubkeys,
    required DmPeerLabels? labels,
  }) => contacts
      .where(
        (profile) => _matchesRenderedName(
          profile,
          query,
          vanishedPubkeys: vanishedPubkeys,
          labels: labels,
        ),
      )
      .toList();

  /// Whether [query] matches the name [profile]'s row renders, or its NIP-05.
  bool _matchesRenderedName(
    UserProfile profile,
    String query, {
    required Set<String> vanishedPubkeys,
    required DmPeerLabels? labels,
  }) {
    final lower = query.toLowerCase();
    final name = _peerNameFor(
      profile,
      vanishedPubkeys: vanishedPubkeys,
      labels: labels,
    ).toLowerCase();
    final nip05 = (profile.nip05 ?? '').toLowerCase();
    return name.contains(lower) || nip05.contains(lower);
  }

  /// [networkResults] minus the peers the viewer would only meet under a
  /// substitute name.
  ///
  /// These candidates arrive already matched, by a search this filter cannot
  /// reproduce: `searchUsers` merges Funnelcake REST with NIP-50 relay search,
  /// and the house matcher scores bio, an `npub` prefix and fuzzy tokens, none
  /// of which the local substring pass can see. Re-running that pass over
  /// every candidate drops each result the query did not literally spell —
  /// including the npub paste `NewMessageSheet` documents as a supported
  /// query. So only a peer Divine renames is re-checked, which is where the
  /// backend really did match a name the row will never show (#8421).
  List<UserProfile> _visibleNetworkResults(
    List<UserProfile> networkResults,
    String query, {
    required Set<String> vanishedPubkeys,
    required DmPeerLabels? labels,
  }) {
    if (labels == null) return networkResults;
    return networkResults.where((profile) {
      final substitute = dmPeerSubstituteName(
        isVanished: vanishedPubkeys.contains(profile.pubkey),
        moderation: _moderationPresentation(profile.pubkey),
        labels: labels,
      );
      if (substitute == null) return true;
      return _matchesRenderedName(
        profile,
        query,
        vanishedPubkeys: vanishedPubkeys,
        labels: labels,
      );
    }).toList();
  }

  /// The name `_UserTile` renders for [profile], resolved the same way.
  ///
  /// Takes its inputs rather than reading `state`, so ranking and filtering
  /// resolve against the same naming snapshot.
  ///
  /// Falls back to the profile-or-generated value while [labels] is null,
  /// which is the pre-delivery window only.
  String _peerNameFor(
    UserProfile profile, {
    required Set<String> vanishedPubkeys,
    required DmPeerLabels? labels,
  }) {
    if (labels == null) return profile.bestDisplayName;
    return dmPeerName(
      pubkeyHex: profile.pubkey,
      isVanished: vanishedPubkeys.contains(profile.pubkey),
      moderation: _moderationPresentation(profile.pubkey),
      labels: labels,
      profileName: profile.bestDisplayName,
      displayNameOverride: _isSelf(profile.pubkey) ? labels.noteToSelf : null,
    );
  }

  /// Re-runs the active rendered-name match while preserving the initial
  /// ranking. Labels and vanish state can update rows, never their order.
  NewMessageSearchState _withRecomputedSearch(NewMessageSearchState next) {
    if (!next.isSearchActive) return next;

    // Below the search threshold only the note-to-self label is matched.
    final merged = next.query.length < minSearchQueryLength
        ? const <UserProfile>[]
        : _mergeWithLocal(
            _visibleNetworkResults(
              next.networkResults,
              next.query,
              vanishedPubkeys: next.vanishedPubkeys,
              labels: next.peerLabels,
            ),
            _filterContacts(
              next.contacts,
              next.query,
              vanishedPubkeys: next.vanishedPubkeys,
              labels: next.peerLabels,
            ),
          );
    // A query for "Me" puts the viewer's note to self first.
    final viewer = next.viewerProfile;
    if (viewer == null || !_matchesNoteToSelf(next.query, next.peerLabels)) {
      return next.copyWith(results: merged);
    }
    return next.copyWith(
      results: [
        viewer,
        ...merged.where((profile) => !_isSelf(profile.pubkey)),
      ],
    );
  }

  /// (Re)points the vanished-set subscription at the profile repository.
  void _subscribeToVanishedPubkeys() {
    _vanishedSubscription = _profileRepository?.watchVanishedPubkeys().listen(
      // A stream callback resumes outside the handler that started it, so the
      // add has to be guarded — `close()` does not cancel it.
      (pubkeys) => addIfOpen(_NewMessageSearchVanishedPubkeysChanged(pubkeys)),
      onError: (Object error, StackTrace stackTrace) {
        // Drift / IO failures are expected here and are not Reportable.
        addError(error, stackTrace);
      },
    );
  }

  void _onVanishedPubkeysChanged(
    _NewMessageSearchVanishedPubkeysChanged event,
    Emitter<NewMessageSearchState> emit,
  ) {
    if (event.pubkeys.length == state.vanishedPubkeys.length &&
        event.pubkeys.containsAll(state.vanishedPubkeys)) {
      return;
    }
    emit(
      _withRecomputedSearch(
        // Both naming inputs land asynchronously — the tombstone stream on its
        // first Drift emission, the labels on the first didChangeDependencies
        // — so either can arrive after the list is ranked and matched.
        state.copyWith(vanishedPubkeys: event.pubkeys),
      ),
    );
  }

  void _onPeerLabelsChanged(
    NewMessageSearchPeerLabelsChanged event,
    Emitter<NewMessageSearchState> emit,
  ) {
    if (event.labels == state.peerLabels) return;
    emit(
      _withRecomputedSearch(state.copyWith(peerLabels: event.labels)),
    );
  }

  @override
  Future<void> close() {
    unawaited(_vanishedSubscription?.cancel());
    return super.close();
  }

  /// Merges network results with local contacts, deduplicating by pubkey.
  /// Network results take precedence; local contacts fill gaps.
  static List<UserProfile> _mergeWithLocal(
    List<UserProfile> networkResults,
    List<UserProfile> localContacts,
  ) {
    if (localContacts.isEmpty) return networkResults;
    if (networkResults.isEmpty) return localContacts;

    final merged = <String, UserProfile>{};
    for (final profile in networkResults) {
      merged[profile.pubkey] = profile;
    }
    for (final profile in localContacts) {
      merged.putIfAbsent(profile.pubkey, () => profile);
    }
    return merged.values.toList();
  }
}
