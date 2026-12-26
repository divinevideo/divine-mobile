// ABOUTME: BLoC for the conversation list (Messages tab).
// ABOUTME: Manages loading conversations with pagination, handling real-time
// ABOUTME: updates, marking conversations as read, and splitting conversations
// ABOUTME: into normal inbox vs message requests based on follow state.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/dm/conversation_list/protected_minor_inbox_gate.dart';
import 'package:openvine/blocs/dm/dm_dismissal.dart';
import 'package:openvine/blocs/dm/dm_hidden_members.dart';
import 'package:openvine/blocs/dm/dm_peer_account_predicate.dart';
import 'package:openvine/blocs/dm/dm_peer_name.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/models/moderation_presentation.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

part 'conversation_list_event.dart';
part 'conversation_list_state.dart';

/// What the inbox is composed from on each recompute.
typedef _ConversationListInputs = ({
  List<DmConversation> accepted,
  List<DmConversation> potentialRequests,
  bool isRestoring,
  String userPubkey,
  Set<String> dismissedIds,
});

/// The permissive default: no peer is a moderation key, so a caller with no
/// policy to inject (notably a test fixture) names every peer as before.
ModerationPresentation _ordinaryModerationPresentation(String _) =>
    ModerationPresentation.ordinary;

class ConversationListBloc
    extends Bloc<ConversationListEvent, ConversationListState> {
  ConversationListBloc({
    required DmRepository dmRepository,
    required FollowRepository followRepository,
    ContentBlocklistRepository? contentBlocklistRepository,
    ProfileRepository? profileRepository,
    ProtectedMinorInboxGate? protectedMinorInboxGate,
    Duration recomputeDebounce = _defaultRecomputeDebounce,
    String? supportRowPubkey,
    ModerationPresentationResolver moderationPresentation =
        _ordinaryModerationPresentation,
    DmPeerAccountPredicate retiredModerationAccount = neverDmPeerAccount,
    ScreenLoadTelemetry? loadTelemetry,
  }) : _dmRepository = dmRepository,
       _followRepository = followRepository,
       _blocklistRepository = contentBlocklistRepository,
       _profileRepository = profileRepository,
       _protectedMinorInboxGate = protectedMinorInboxGate,
       _recomputeDebounce = recomputeDebounce,
       _supportRowPubkey = supportRowPubkey,
       _moderationPresentation = moderationPresentation,
       _retiredModerationAccount = retiredModerationAccount,
       _loadTelemetry = loadTelemetry,
       super(const ConversationListState()) {
    on<ConversationListStarted>(_onStarted, transformer: restartable());
    on<ConversationListLoadMore>(_onLoadMore, transformer: droppable());
    on<ConversationListMarkRead>(_onMarkRead, transformer: droppable());
    on<ConversationListFilterChanged>(_onFilterChanged);
    on<ConversationListSearchQueryChanged>(
      _onSearchQueryChanged,
      transformer: debounceRestartable(),
    );
    on<_ConversationListProfileResolutionRequested>(
      _onProfileResolutionRequested,
      transformer: restartable(),
    );
    on<ConversationListNavigateToUser>(
      _onNavigateToUser,
      transformer: droppable(),
    );
    on<ConversationListNavigationConsumed>(_onNavigationConsumed);
    on<ConversationListBlocklistChanged>(_onBlocklistChanged);
    on<ConversationListRestoreRetryRequested>(
      _onRestoreRetryRequested,
      transformer: droppable(),
    );
    on<ConversationListProfileRepositoryChanged>(_onProfileRepositoryChanged);
    on<ConversationListPeerLabelsChanged>(_onPeerLabelsChanged);
    on<_ConversationListVanishedPubkeysChanged>(_onVanishedPubkeysChanged);
    _subscribeToVanishedPubkeys();
  }

  final DmRepository _dmRepository;
  final FollowRepository _followRepository;
  final ContentBlocklistRepository? _blocklistRepository;

  /// Swappable: `profileRepositoryProvider` is nullable-gated on Nostr
  /// readiness and hands over the real instance after cold start. Re-pointed
  /// by [ConversationListProfileRepositoryChanged] rather than by recreating
  /// the bloc.
  ///
  /// Exception to state_management.md ("No Mutable Instance Variables in BLoC"):
  /// recreating the bloc on repository swap would reset visible conversations,
  /// search query, and scroll position. This mirrors `NotificationBadgeCubit.
  /// setRepository` precedent. The field is only modified via
  /// [ConversationListProfileRepositoryChanged] event handlers.
  ProfileRepository? _profileRepository;

  /// Live vanished-set subscription, re-pointed whenever
  /// [_profileRepository] is. Same exception as the field above.
  StreamSubscription<Set<String>>? _vanishedSubscription;

  final ProtectedMinorInboxGate? _protectedMinorInboxGate;

  /// Moderation pubkey the pinned support row targets, injected rather than
  /// imported so this bloc stays free of app-layer config (#6283).
  final String? _supportRowPubkey;

  /// App-configured identity policy, injected so this bloc does not import
  /// release-pinned account configuration directly (#6283).
  ///
  /// [_moderationPresentation] only chooses the NAME the search index matches
  /// on, so it follows custody (#9963); [_retiredModerationAccount] is a safety
  /// predicate (the closed preview line) and does not.
  final ModerationPresentationResolver _moderationPresentation;
  final DmPeerAccountPredicate _retiredModerationAccount;

  /// Window over which bursty conversation writes are coalesced before the
  /// list is re-composed. The combined stream re-runs `classifyPotentialRequests`
  /// + `mergeAndSort` + an inbox and a request blocklist pass in `onData` on
  /// every conversations-table write; relay deliveries, the mark-read fan-out,
  /// and the post-reinstall drain fire those in bursts. Debouncing collapses a
  /// burst into a single recompute. The list is not latency-critical, so the
  /// small delay is invisible and the settled result is identical. Overridable
  /// in tests.
  static const _defaultRecomputeDebounce = Duration(milliseconds: 200);

  final Duration _recomputeDebounce;

  /// Times the first open until the list shows; null where unmeasured.
  final ScreenLoadTelemetry? _loadTelemetry;

  Future<void> _onStarted(
    ConversationListStarted event,
    Emitter<ConversationListState> emit,
  ) async {
    // The gift-wrap subscription is started by `dmRepositoryProvider` for
    // the whole authenticated session — this BLoC just consumes the
    // already-running stream via the DAO. See #2931.

    // Recover the full DM history once per install. After a reinstall the
    // live subscription's first-open window (limit:50) only persists the
    // most-recent conversations; this idempotent, one-time, background
    // drain backfills the rest so the list is complete. Triggered here, when
    // the inbox's Messages tab first opens (InboxPage provides this bloc
    // lazily, #11020) or the message requests page opens, because relay
    // discovery has reliably finished by then — fetching against the full
    // relay pool, not the divine-only pool present at cold start. See #4953.
    unawaited(_dmRepository.backfillHistoryIfNeeded());

    // Replay any gift wraps that failed decryption on a previous pass (e.g.
    // a transient Keycast RPC failure during the drain burst) so a flaky
    // remote signer never permanently loses a conversation. See #5202.
    unawaited(_dmRepository.retryPendingDecryptions());

    switch (state.status) {
      case ConversationListStatus.initial:
        _loadTelemetry?.start();
        emit(
          state.copyWith(
            status: ConversationListStatus.loading,
            currentLimit: ConversationListState.pageSize,
          ),
        );
      case ConversationListStatus.error:
        // Retry from InboxErrorState. Without this transition the tap produced
        // no state change at all: a repeat failure re-emits an Equatable-equal
        // error state, which `emit` suppresses, so the screen looked identical
        // before and after — and a slow-but-successful retry left the error
        // screen up for the whole in-flight window. `currentLimit` is kept: it
        // is a render window, so resetting it would discard the position the
        // user had already scrolled to.
        emit(state.copyWith(status: ConversationListStatus.loading));
      case ConversationListStatus.loading:
      case ConversationListStatus.loaded:
        // Re-entry from _onBlocklistChanged must not flash a spinner over an
        // already-loaded list or reset the window.
        break;
    }

    // Stream 1: accepted conversations (complete set, user has sent).
    // Stream 2: potential requests (unpaginated, user has NOT sent).
    // Stream 3: following list changes (triggers re-classification).
    // Stream 4: history-recovery progress (drives the restore indicator).
    // Combining ensures requests are never truncated by pagination
    // and follow-list changes are handled automatically.
    //
    // Stream 1 is deliberately UNPAGINATED. The unread chip and the search box
    // filter client-side, so a limited window would make them answer about the
    // loaded page rather than the inbox: with an unread chat ranked below the
    // window the list said "You're all caught up" while the Messages badge —
    // which counts unread across the whole inbox — showed unread, and search
    // reported "No matches" for conversations the user could not scroll to.
    // Pagination is now a render window applied in [_computeVisible], not a
    // fetch bound. `DmUnreadCountCubit` watches only the unread rows (#7923),
    // so these queries are the list's own.
    await emit.forEach(
      Rx.combineLatest7(
        _dmRepository.watchAcceptedConversations(),
        _dmRepository.watchPotentialRequests(),
        _followRepository.followingStream.startWith(const []),
        _dmRepository.historyRecoveryStream.startWith(
          _dmRepository.isRecoveringHistory,
        ),
        // Stream 5: the user's pubkey. The DAO streams emit cached rows before
        // `setCredentials` populates it at cold start, so classifying with the
        // empty pre-auth pubkey would misroute every 1:1. This re-fires the
        // handler once the real identity arrives. See #5374.
        _dmRepository.userPubkeyStream.startWith(_dmRepository.userPubkey),
        // Stream 6: protected-minor verdict changes (#176). A receive-time
        // revalidation that flips a counterparty's approval fires here so the
        // list re-filters and a just-revoked official drops, even though no
        // conversation row changed. Pass-through (never emits) when unrestricted.
        (_protectedMinorInboxGate?.changes ?? const Stream<void>.empty())
            .startWith(null),
        // Stream 7: dismissed ids, the only record of a dismissed support row
        // nobody has written in, which has no conversation row (#12038).
        _supportRowPubkey == null
            ? Stream.value(const <String>{})
            : _dmRepository.watchDismissedConversationIds(),
        (
          accepted,
          potentialRequests,
          _,
          isRestoring,
          userPubkey,
          _,
          dismissedIds,
        ) => (
          accepted: accepted,
          potentialRequests: potentialRequests,
          isRestoring: isRestoring,
          userPubkey: userPubkey,
          dismissedIds: dismissedIds,
        ),
      ).debounceTime(_recomputeDebounce).asyncMap(_asSeenByViewer),
      onData: (data) {
        // Without an authenticated identity, the pubkey is empty and self cannot be
        // filtered out of a conversation's participants — classifying now would
        // make every 1:1 look like a group and land in Message requests. Hold
        // the current (loading) state; stream 5 re-fires this once the real
        // identity is available. See #5374.
        final userPubkey = data.userPubkey;
        if (userPubkey.isEmpty) return state;

        final split = DmRepository.classifyPotentialRequests(
          data.potentialRequests,
          userPubkey: userPubkey,
          isFollowing: _followRepository.isFollowing,
        );

        final inboxConversations = DmRepository.mergeAndSort(
          data.accepted,
          split.followed,
        );

        final blocklistedInbox =
            _blocklistRepository?.filterBlockedConversations(
              inboxConversations,
              userPubkey: userPubkey,
            ) ??
            inboxConversations;
        // Filters the FULL request set, not the recovery-held-back one, so the
        // pin below is extracted from — and inherits the filters of — every
        // request regardless of the drain. The hold-back is applied after.
        // Stricter than the inbox pass: a request is hidden when ANY member is,
        // because the viewer has not joined it yet.
        final blocklistedRequests =
            _blocklistRepository?.filterBlockedRequests(
              split.requests,
              userPubkey: userPubkey,
            ) ??
            split.requests;

        // Blocking removes a thread from the inbox but must not remove the
        // viewer's own copy of it (#7025) — that turned a block into evidence
        // destruction, so retrieving a screenshot meant unblocking and
        // re-exposing yourself.
        //
        // This recovers the viewer's OWN blocks only, not everything the
        // filter above removed: `shouldFilterFromDms` unions three buckets,
        // and the other two (`_mutedPubkeys`, `_internalBlocklist`) stay
        // hidden. A thread hidden because the counterparty blocked or muted
        // *us* no longer reaches this filter at all — that union is feeds-only
        // now, see #7345.
        final blockedConversations = _computeBlockedConversations(
          userPubkey: userPubkey,
          inboxCandidates: inboxConversations,
          requestCandidates: split.requests,
        );

        // Protected-minor inbound filter (#176): hide conversations whose
        // counterparty (all non-self participants) is not an approved official
        // recipient. Pass-through for a non-restricted user. Applied after the
        // blocklist filter so both hidden sets compose.
        final visibleInbox =
            _protectedMinorInboxGate?.filter(
              blocklistedInbox,
              userPubkey: userPubkey,
            ) ??
            blocklistedInbox;
        final visibleRequests =
            _protectedMinorInboxGate?.filter(
              blocklistedRequests,
              userPubkey: userPubkey,
            ) ??
            blocklistedRequests;
        // The #176 gate applies to the blocked slice too. Skipping it would
        // make the Blocked chip the one surface where a restricted minor can
        // read a thread with a non-approved counterparty — threads the gate
        // hides from them everywhere else, blocked or not.
        final visibleBlocked =
            _protectedMinorInboxGate?.filter(
              blockedConversations,
              userPubkey: userPubkey,
            ) ??
            blockedConversations;

        // Lift the moderation thread out of the list into the pinned row, so
        // the inbox never renders it twice (#6283). Runs after both filters so
        // an adopted pin still inherits them; the synthetic fallback in
        // `_extractPinnedSupport` deliberately bypasses the blocklist (#7850).
        final pin = _extractPinnedSupport(
          userPubkey: userPubkey,
          inbox: visibleInbox,
          requests: visibleRequests,
          stored: [...inboxConversations, ...split.requests],
          dismissedIds: data.dismissedIds,
        );

        // While the one-time history-recovery drain is still running
        // (post-reinstall window), HOLD BACK the conversations that would
        // classify as requests. Until the drain re-ingests the user's own
        // message for a chat, a previously-accepted conversation is
        // indistinguishable from a genuine request — both have
        // currentUserHasSent=false and an unfollowed peer. Showing them as
        // requests is the original #5304 bug; showing them in the inbox makes
        // real requests flash there and then jump to the Requests tab once
        // recovery completes. So during recovery we surface only the
        // unambiguous chats (accepted + followed), backed by the restore
        // indicator, and let the ambiguous ones settle into their correct
        // bucket as soon as recovery completes. See #5304.
        //
        // The pin is deliberately extracted ABOVE this line. It is a fixed
        // identity in a fixed position, not something the user has to triage
        // into a bucket, so it cannot produce the flash the hold-back exists
        // to prevent — withholding it would only blank its unread dot for the
        // duration of the drain, and the badge counts it either way (#4976).
        // Unblocking the last account takes the Blocked chip away with it, so
        // a filter still pointing there would strand the list on an empty
        // slice with no chip left to leave it by. Restoring the support row of
        // an otherwise empty inbox takes every chip away the same way.
        final filter = switch (state.filter) {
          InboxFilter.blocked when visibleBlocked.isEmpty => InboxFilter.all,
          InboxFilter.dismissed
              when pin.inbox.isEmpty && visibleBlocked.isEmpty =>
            InboxFilter.all,
          final current => current,
        };

        final recoveryComplete =
            _dmRepository.hasCompletedHistoryRecoveryBefore;
        final requestConversations = recoveryComplete
            ? pin.requests.where((c) => !c.isDismissed).toList()
            : const <DmConversation>[];

        // A conversation can stream in while a name search is active whose
        // counterparty was not resolved when the search fired; it would fall
        // back to the generated name and drop out of the results until the
        // next keystroke. Re-run resolution so a just-arrived match surfaces on
        // its own. Scoped to genuinely NEW rows: the full set legitimately
        // carries counterparties the chunked resolver has not reached yet, and
        // re-firing for those would loop on every recompute.
        if (state.searchQuery.length >= minSearchQueryLength) {
          final known = [
            ...state.conversations,
            ...state.blockedConversations,
          ].map((c) => c.id).toSet();
          final hasNewUnresolved = [...pin.inbox, ...visibleBlocked].any(
            (c) =>
                !known.contains(c.id) &&
                (!state.profileNames.containsKey(
                      _namedParticipant(c, userPubkey),
                    ) ||
                    c.isGroup &&
                        dmConversationPeerPubkeys(
                          participantPubkeys: c.participantPubkeys,
                          currentUserPubkey: userPubkey,
                        ).any(
                          (pubkey) => !state.profileNames.containsKey(pubkey),
                        )),
          );
          if (hasNewUnresolved) {
            addIfOpen(const _ConversationListProfileResolutionRequested());
          }
        }

        return state.copyWith(
          status: ConversationListStatus.loaded,
          conversations: pin.inbox,
          // Only true when the gate is actually costing the user something —
          // a closed gate with nothing to hold back needs no banner. Reads the
          // post-filter, post-pin set rather than the raw `split.requests`
          // #6431 emitted: that reflected main's ordering, where the hold-back
          // ran before both filters, so a filtered list simply did not exist
          // while the gate was shut. Here it does, and a request the blocklist,
          // the #176 gate, or the pin itself already removed is not something
          // the gate is costing the user — least of all the moderation thread,
          // which is on screen as the pin the whole time.
          requestsWithheld: !recoveryComplete && pin.requests.isNotEmpty,
          blockedConversations: visibleBlocked,
          filter: filter,
          visibleConversations: _computeVisible(
            pin.inbox,
            blockedConversations: visibleBlocked,
            filter: filter,
            query: state.searchQuery,
            profileNames: state.profileNames,
            vanishedPubkeys: state.vanishedPubkeys,
            peerLabels: state.peerLabels,
            userPubkey: userPubkey,
            limit: state.currentLimit,
          ),
          requestConversations: requestConversations,
          dismissedRequestConversations: recoveryComplete
              ? pin.requests.where((c) => c.isDismissed).toList()
              : const [],
          potentialRequests: data.potentialRequests,
          hasMore:
              pin.inbox.where((c) => !c.isDismissed).length >
              state.currentLimit,
          isRestoringHistory: data.isRestoring,
          pinnedSupport: pin.pinned,
          clearPinnedSupport: pin.pinned == null,
        );
      },
      onError: (error, stackTrace) {
        // Drift / follow-stream IO failures are expected. Per
        // .claude/rules/error_handling.md they are NOT Reportable.
        addError(error, stackTrace);
        return state.copyWith(status: ConversationListStatus.error);
      },
    );
  }

  void _onLoadMore(
    ConversationListLoadMore event,
    Emitter<ConversationListState> emit,
  ) {
    if (!state.hasMore || state.status != ConversationListStatus.loaded) return;

    // The complete set is already loaded, so a page is a render window and this
    // is a pure re-slice — no stream restart, and therefore no spinner and no
    // repeat of the backfill/decrypt-replay side effects `_onStarted` triggers.
    final limit = state.currentLimit + ConversationListState.pageSize;
    emit(
      state.copyWith(
        currentLimit: limit,
        visibleConversations: _computeVisible(
          state.conversations,
          blockedConversations: state.blockedConversations,
          filter: state.filter,
          query: state.searchQuery,
          profileNames: state.profileNames,
          vanishedPubkeys: state.vanishedPubkeys,
          peerLabels: state.peerLabels,
          userPubkey: _dmRepository.userPubkey,
          limit: limit,
        ),
        hasMore:
            state.conversations.where((c) => !c.isDismissed).length > limit,
      ),
    );
  }

  void _onFilterChanged(
    ConversationListFilterChanged event,
    Emitter<ConversationListState> emit,
  ) {
    if (event.filter == state.filter) return;
    emit(
      state.copyWith(
        filter: event.filter,
        visibleConversations: _computeVisible(
          state.conversations,
          blockedConversations: state.blockedConversations,
          filter: event.filter,
          query: state.searchQuery,
          profileNames: state.profileNames,
          vanishedPubkeys: state.vanishedPubkeys,
          peerLabels: state.peerLabels,
          userPubkey: _dmRepository.userPubkey,
          limit: state.currentLimit,
        ),
      ),
    );
  }

  Future<void> _onSearchQueryChanged(
    ConversationListSearchQueryChanged event,
    Emitter<ConversationListState> emit,
  ) async {
    final rawQuery = event.query.trim();
    final query = rawQuery.length < minSearchQueryLength ? '' : rawQuery;
    final userPubkey = _dmRepository.userPubkey;

    // Emit first on what needs no lookup — message previews, names already
    // cached, and the deterministic fallback name — so the query lands
    // immediately even though the source is now the complete conversation set.
    emit(
      state.copyWith(
        searchQuery: query,
        visibleConversations: _computeVisible(
          state.conversations,
          blockedConversations: state.blockedConversations,
          filter: state.filter,
          query: query,
          profileNames: state.profileNames,
          vanishedPubkeys: state.vanishedPubkeys,
          peerLabels: state.peerLabels,
          userPubkey: userPubkey,
          limit: state.currentLimit,
        ),
      ),
    );

    // Capture the repository once: a mid-loop swap from
    // ConversationListProfileRepositoryChanged must not tear the sequence.
    await _resolveMissingProfileNames(
      emit,
      query: query,
      userPubkey: userPubkey,
    );
  }

  Future<void> _onProfileResolutionRequested(
    _ConversationListProfileResolutionRequested event,
    Emitter<ConversationListState> emit,
  ) async {
    final query = state.searchQuery;
    if (query.length < minSearchQueryLength) return;
    await _resolveMissingProfileNames(
      emit,
      query: query,
      userPubkey: _dmRepository.userPubkey,
    );
  }

  Future<void> _resolveMissingProfileNames(
    Emitter<ConversationListState> emit, {
    required String query,
    required String userPubkey,
  }) async {
    final profileRepository = _profileRepository;
    if (query.isEmpty || profileRepository == null) return;

    var profileNames = state.profileNames;
    // Blocked threads are absent from `conversations` — the inbox filter
    // dropped them — so resolving only that list left the Blocked slice
    // searchable by the generated "Adjective Animal N" fallback while the row
    // rendered the real kind-0 name. Searching for the name on screen found
    // nothing.
    //
    // A group's row lists every member, so search resolves them all, after
    // each row's named member: those are what a row leads with.
    final searched = [...state.conversations, ...state.blockedConversations];
    final unresolved = [
      ...searched.map((c) => _namedParticipant(c, userPubkey)),
      for (final c in searched)
        if (c.isGroup)
          ...dmConversationPeerPubkeys(
            participantPubkeys: c.participantPubkeys,
            currentUserPubkey: userPubkey,
          ),
    ].where((pk) => !profileNames.containsKey(pk)).toSet().toList();

    // Resolve in bounded chunks, most-recent first (state.conversations is
    // recency-sorted), re-emitting after each so results refine progressively.
    for (var i = 0; i < unresolved.length; i += searchProfileResolveChunkSize) {
      if (emit.isDone) return;
      final chunk = unresolved
          .skip(i)
          .take(searchProfileResolveChunkSize)
          .toList();
      var fetched = const <String, UserProfile>{};
      try {
        fetched = await profileRepository.fetchBatchProfiles(pubkeys: chunk);
      } catch (error, stackTrace) {
        // Network/cache failure is expected offline — match on the
        // generated fallback names instead. Not Reportable.
        addError(error, stackTrace);
      }
      // An arriving-row lookup can outlive its query or repository, so reject
      // responses that no longer belong to the active search.
      if (emit.isDone ||
          state.searchQuery != query ||
          !identical(profileRepository, _profileRepository)) {
        return;
      }
      // Another handler may have resolved names while this batch was pending.
      profileNames = {
        ...state.profileNames,
        for (final pubkey in chunk)
          if (!state.profileNames.containsKey(pubkey))
            pubkey:
                fetched[pubkey]?.bestDisplayName ??
                UserProfile.defaultDisplayNameFor(pubkey),
      };
      emit(
        state.copyWith(
          profileNames: profileNames,
          visibleConversations: _computeVisible(
            state.conversations,
            blockedConversations: state.blockedConversations,
            filter: state.filter,
            query: query,
            profileNames: profileNames,
            vanishedPubkeys: state.vanishedPubkeys,
            peerLabels: state.peerLabels,
            userPubkey: userPubkey,
            limit: state.currentLimit,
          ),
        ),
      );
    }
  }

  /// A placeholder row carries no timestamp, so it needs a `createdAt` stable
  /// across recomputes — a clock read would make every debounce tick produce an
  /// unequal state and re-emit forever. Same reasoning as
  /// [_pinnedSupportEpoch]; sorts these rows last, which is where an account
  /// you never messaged belongs.
  static const _blockedPlaceholderEpoch = 0;

  /// Every blocked account, each carrying its conversation when one exists.
  ///
  /// Seeded from the blocklist rather than from the candidates so an account
  /// the viewer blocked but never messaged still appears — the list answers
  /// "who have I blocked", and the thread is what you can read once you tap in.
  /// Rows without history carry no `lastMessage*` and are rendered
  /// non-tappable by the inbox.
  ///
  /// Lists the threads the blocks hide, under the same two rules as the lists
  /// themselves (#10150): an [inboxCandidates] thread, which the viewer has
  /// joined, is listed once **every** other member is blocked; a
  /// [requestCandidates] thread, which they have not, once **any** is. Only
  /// blocks count, so a group whose other members are partly blocked and
  /// partly muted is hidden but not listed, like a muted one-to-one.
  List<DmConversation> _computeBlockedConversations({
    required String userPubkey,
    required List<DmConversation> inboxCandidates,
    required List<DmConversation> requestCandidates,
  }) {
    // `runtimeBlockedUsers` rather than `blockedPubkeys` so this matches the
    // Content & Safety list exactly: both are the viewer's own runtime blocks,
    // and the hardcoded internal blocklist is intentionally empty.
    final blocked = _blocklistRepository?.runtimeBlockedUsers;
    if (blocked == null || blocked.isEmpty) return const [];

    // Every hidden thread gets its own row, not one row per blocked account.
    // A request group with a blocked member leaves Message requests, so
    // collapsing to one row per pubkey let it displace the 1:1 with that same
    // account — and the displaced 1:1 then appeared in no list at all, which is
    // the evidence loss this whole feature exists to prevent.
    final rows = <DmConversation>[];
    final pubkeysWithThread = <String>{};
    List<String> peersOf(DmConversation conversation) =>
        dmConversationPeerPubkeys(
          participantPubkeys: conversation.participantPubkeys,
          currentUserPubkey: userPubkey,
        );
    void collectHidden(
      List<DmConversation> candidates,
      bool Function(DmConversation conversation) isHidden,
    ) {
      for (final conversation in candidates) {
        if (!isHidden(conversation)) continue;
        rows.add(conversation);
        // Neither rule holds for a row with no peer, so a hidden one has one.
        if (!conversation.isGroup) {
          pubkeysWithThread.add(peersOf(conversation).first);
        }
      }
    }

    collectHidden(
      inboxCandidates,
      (conversation) => dmEveryPeerBlocked(
        participantPubkeys: conversation.participantPubkeys,
        currentUserPubkey: userPubkey,
        isBlockedByUs: blocked.contains,
      ),
    );
    collectHidden(
      requestCandidates,
      (conversation) => peersOf(conversation).any(blocked.contains),
    );

    // A blocked account the viewer never messaged 1:1 still gets a row, so the
    // list answers "who have I blocked" as well as "what did they send me".
    for (final pubkey in blocked) {
      if (pubkeysWithThread.contains(pubkey)) continue;
      rows.add(
        DmConversation(
          id: DmRepository.computeConversationId([userPubkey, pubkey]),
          participantPubkeys: [userPubkey, pubkey],
          isGroup: false,
          createdAt: _blockedPlaceholderEpoch,
        ),
      );
    }

    return rows
      ..sort((a, b) => b.effectiveTimestamp.compareTo(a.effectiveTimestamp));
  }

  /// The viewer's own block and mute lists, the one predicate every row and
  /// the search index hide a member by (#10150).
  bool Function(String pubkey) get _isHiddenFromDms =>
      _blocklistRepository?.shouldFilterFromDms ?? (_) => false;

  /// The viewer's own block list, which alone decides that every member of a
  /// group is blocked (#7345).
  bool Function(String pubkey) get _isBlockedByUs =>
      _blocklistRepository?.isBlocked ?? (_) => false;

  /// [data] with every row read as the viewer sees it, so a hidden member's
  /// messages neither mark a group unread nor move it up (#10150).
  ///
  /// The same pass [DmUnreadCountCubit] runs over its unread-only watches of
  /// the same two lists, so the badge counts exactly the unread rows the list
  /// renders. A list whose read fails stays as stored, as it does in the
  /// badge, rather than failing the whole inbox while the badge keeps
  /// counting.
  Future<_ConversationListInputs> _asSeenByViewer(
    _ConversationListInputs data,
  ) async {
    final userPubkey = data.userPubkey;
    if (userPubkey.isEmpty) return data;
    Future<List<DmConversation>> asSeen(
      List<DmConversation> conversations,
    ) async {
      try {
        return await dmConversationsAsSeen(
          conversations: conversations,
          currentUserPubkey: userPubkey,
          isHidden: _isHiddenFromDms,
          isBlockedByUs: _isBlockedByUs,
          dmRepository: _dmRepository,
        );
      } on Object catch (error, stackTrace) {
        // A Drift read failing, or the database closing during an account
        // switch: expected, so not Reportable (error_handling.md).
        Log.warning(
          'Could not read what hidden group members leave visible, so the '
          'inbox shows the stored rows: $error',
          name: 'ConversationListBloc',
          category: LogCategory.storage,
        );
        addError(error, stackTrace);
        return conversations;
      }
    }

    return (
      accepted: await asSeen(data.accepted),
      potentialRequests: await asSeen(data.potentialRequests),
      isRestoring: data.isRestoring,
      userPubkey: userPubkey,
      dismissedIds: data.dismissedIds,
    );
  }

  /// The member a row is named for, whose name search has to resolve to
  /// match what the row renders (#10151).
  String _namedParticipant(DmConversation conversation, String self) =>
      dmConversationNamedPeer(
        participantPubkeys: conversation.participantPubkeys,
        currentUserPubkey: self,
        moderationPresentation: _moderationPresentation,
        isHidden: _isHiddenFromDms,
      ).pubkey;

  /// A synthetic pin carries no timestamp, so it needs a `createdAt` that is
  /// stable across recomputes — a clock read would make every debounce tick
  /// produce an unequal state and re-emit forever. The value is never shown,
  /// as the row renders no timestamp; it only sorts a dismissed row last.
  static const _pinnedSupportEpoch = 0;

  /// Extract the pinned Divine Moderation row, lifting the thread it adopts out
  /// of the list it would otherwise render in (#6283).
  ///
  /// Only the thread on the CURRENT moderation key is lifted. A thread on a
  /// key the account has rotated away from stays put and renders as an ordinary
  /// row, so its enforcement history keeps an in-app entry point until #6416
  /// gives it an archived read-only presentation.
  ///
  /// Called with lists that have ALREADY passed the blocklist filter and the
  /// protected-minor gate, so an existing moderation thread those filters
  /// removed is not adopted here. The synthetic fallback is pushed through the
  /// **minor gate only**. Blocking the moderation account used to suppress that
  /// fallback too, on the grounds that `ConversationPage` would bounce — but
  /// that guard never consults the blocklist, so the pin staying reachable is
  /// the point of #7850. The minor gate still applies: that is a safety rule,
  /// not a user preference, and it is the one filter the pin has never been
  /// allowed to bypass (#176).
  ///
  /// A row the viewer dismissed, stored or synthetic, joins [inbox] instead, so
  /// the Dismissed filter lists it like any other chat. A restricted minor
  /// keeps it pinned (#12038).
  ///
  /// [stored] holds every thread before the blocklist filter, because an unread
  /// notice has to be read first even while its sender is blocked.
  ({
    PinnedSupport? pinned,
    List<DmConversation> inbox,
    List<DmConversation> requests,
  })
  _extractPinnedSupport({
    required String userPubkey,
    required List<DmConversation> inbox,
    required List<DmConversation> requests,
    required List<DmConversation> stored,
    required Set<String> dismissedIds,
  }) {
    final supportPubkey = _supportRowPubkey;
    final split = DmRepository.extractPinnedSupport(
      userPubkey: userPubkey,
      supportPubkey: supportPubkey,
      inbox: inbox,
      requests: requests,
    );

    // Null means no pin is possible at all — no identity to key on, or the
    // signed-in user IS the moderation account. Nothing to synthesize against.
    final supportConversationId = split.supportConversationId;
    if (supportConversationId == null || supportPubkey == null) {
      return (pinned: null, inbox: split.inbox, requests: split.requests);
    }

    final synthetic = DmConversation(
      id: supportConversationId,
      participantPubkeys: [userPubkey, supportPubkey],
      isGroup: false,
      createdAt: _pinnedSupportEpoch,
      isDismissed: dismissedIds.contains(supportConversationId),
    );

    // Deliberately NOT blocklist-filtered, unlike every other row.
    //
    // The pinned row is Divine's support channel, not a peer thread. Blocking
    // the moderation account used to remove it outright — the adopted pin
    // never survives the list filter, and this synthetic fallback was filtered
    // too — leaving the enforcement notice reachable only through a Blocked
    // chip that itself renders conditionally. One tap on Block silently took
    // away the route to the only document saying why the account was actioned
    // (#7850). Blocking a peer means "stop delivering me their messages"; it
    // must not mean "you can never reach support again".
    //
    // The minor gate below still applies: that is a safety rule, not a user
    // preference, and it is the one filter the pin has never been allowed to
    // bypass (#176).
    final gate = _protectedMinorInboxGate;
    final row =
        split.pinned ??
        (gate?.filter([synthetic], userPubkey: userPubkey) ?? [synthetic])
            .firstOrNull;
    if (row == null) {
      return (pinned: null, inbox: split.inbox, requests: split.requests);
    }

    final isRestricted = gate?.isRestricted ?? false;
    if (row.isDismissed && !isRestricted) {
      return (
        pinned: null,
        inbox: DmRepository.mergeAndSort(split.inbox, [row]),
        requests: split.requests,
      );
    }
    return (
      pinned: PinnedSupport(
        conversation: row,
        isPersisted: split.pinned != null,
        canDismiss: canDismissDm(
          isModerationChat: true,
          isRead: !stored.any(
            (c) => c.id == supportConversationId && !c.isRead,
          ),
          isDmRestricted: () => isRestricted,
        ),
      ),
      inbox: split.inbox,
      requests: split.requests,
    );
  }

  /// Filtered view of [conversations], windowed to [limit] only when no filter
  /// is active.
  ///
  /// [conversations] is the COMPLETE accepted-union-followed set, so a filter
  /// result is always complete — "You're all caught up" and "No matches" can no
  /// longer be statements about just the loaded page.
  List<DmConversation> _computeVisible(
    List<DmConversation> conversations, {
    required List<DmConversation> blockedConversations,
    required InboxFilter filter,
    required String query,
    required Map<String, String> profileNames,
    required Set<String> vanishedPubkeys,
    required DmPeerLabels? peerLabels,
    required String userPubkey,
    required int limit,
  }) {
    // The blocked slice is a separate, already-complete list seeded from the
    // blocklist rather than paged out of [conversations], so it is never
    // windowed. Unread is meaningless here: a blocked thread stops being
    // surfaced for triage, and the badge deliberately excludes it.
    if (filter == InboxFilter.blocked) {
      return _applyFilters(
        blockedConversations,
        unreadOnly: false,
        query: query,
        profileNames: profileNames,
        vanishedPubkeys: vanishedPubkeys,
        peerLabels: peerLabels,
        userPubkey: userPubkey,
      );
    }
    final dismissedOnly = filter == InboxFilter.dismissed;
    final selectedConversations = conversations
        .where(
          (conversation) => conversation.isDismissed == dismissedOnly,
        )
        .toList();
    final unreadOnly = filter == InboxFilter.unread;
    if (!unreadOnly && !dismissedOnly && query.isEmpty) {
      return selectedConversations.length > limit
          ? selectedConversations.sublist(0, limit)
          : selectedConversations;
    }
    return _applyFilters(
      selectedConversations,
      unreadOnly: unreadOnly,
      query: query,
      profileNames: profileNames,
      vanishedPubkeys: vanishedPubkeys,
      peerLabels: peerLabels,
      userPubkey: userPubkey,
    );
  }

  List<DmConversation> _applyFilters(
    List<DmConversation> conversations, {
    required bool unreadOnly,
    required String query,
    required Map<String, String> profileNames,
    required Set<String> vanishedPubkeys,
    required DmPeerLabels? peerLabels,
    required String userPubkey,
  }) {
    var result = conversations;
    if (unreadOnly) result = result.where((c) => !c.isRead).toList();
    if (query.isEmpty) return result;
    final normalized = query.toLowerCase();
    final isHidden = _isHiddenFromDms;
    final isBlockedByUs = _isBlockedByUs;
    return result.where((c) {
      // Named as the row names it, so a room is never matched by the name of
      // the moderation account or a hidden member in it (#10151, #10150).
      final named = dmConversationNamedPeer(
        participantPubkeys: c.participantPubkeys,
        currentUserPubkey: userPubkey,
        moderationPresentation: _moderationPresentation,
        isHidden: isHidden,
      );
      final peerName = _peerName(
        named.pubkey,
        moderation: named.moderation,
        profileNames: profileNames,
        vanishedPubkeys: vanishedPubkeys,
        peerLabels: peerLabels,
        isNoteToSelf:
            !c.isGroup &&
            isDmNoteToSelf(
              peerPubkeys: [named.pubkey],
              currentUserPubkey: userPubkey,
            ),
      );
      // Match what the row RENDERS, which for a titled group is its NIP-17
      // subject and not any participant's name (#8204's rule, one layer out).
      // `groupFallbackName` is the peer name on purpose: an untitled group
      // renders its members' names in a list, and each name is matched on its
      // own below — the separator is not a search term.
      final name = dmConversationTitle(
        isGroup: c.isGroup,
        subject: c.subject,
        peerName: peerName,
        groupFallbackName: peerName,
      ).toLowerCase();
      final peers = dmConversationPeerPubkeys(
        participantPubkeys: c.participantPubkeys,
        currentUserPubkey: userPubkey,
      );
      // Reuse displayed identities for member-name matches, waiting for
      // lookup settlement before indexing generated names.
      final knownMemberNames = c.isGroup
          ? peers
                .where(
                  (pubkey) =>
                      !isHidden(pubkey) &&
                      _moderationPresentation(pubkey) !=
                          ModerationPresentation.official &&
                      (profileNames.containsKey(pubkey) ||
                          vanishedPubkeys.contains(pubkey) ||
                          _moderationPresentation(pubkey) ==
                              ModerationPresentation.former),
                )
                .map(
                  (pubkey) => _peerName(
                    pubkey,
                    moderation: _moderationPresentation(pubkey),
                    profileNames: profileNames,
                    vanishedPubkeys: vanishedPubkeys,
                    peerLabels: peerLabels,
                    isNoteToSelf: false,
                  ).toLowerCase(),
                )
          : [peerName.toLowerCase()];
      // Any member, as the row decides it: a room that includes a retired key
      // is closed wherever that member sorts (#10151).
      final isClosed = peers.any(_retiredModerationAccount);
      // A preview the row hides is not searchable either, or the search would
      // surface a hidden member's words (#10150).
      final previewHidden = dmPreviewHidden(
        conversation: c,
        currentUserPubkey: userPubkey,
        isHidden: isHidden,
        isBlockedByUs: isBlockedByUs,
      );
      final preview = peerLabels != null && isClosed
          ? peerLabels.retiredConversationClosed.toLowerCase()
          : previewHidden
          ? ''
          : _searchablePreview(c.lastMessageContent, peerLabels);
      return name.contains(normalized) ||
          knownMemberNames.any(
            (memberName) => memberName.contains(normalized),
          ) ||
          preview.contains(normalized);
    }).toList();
  }

  /// What search matches of a stored preview: a text message's own words, or
  /// a file message's words in the app language, once [peerLabels] has them.
  /// The token a file message's preview is stored as is never matched.
  static String _searchablePreview(String? stored, DmPeerLabels? peerLabels) {
    if (stored == null) return '';
    final file = DmFilePreview.fromStoredPreview(stored);
    if (file == null) return stored.toLowerCase();
    return peerLabels?.filePreviews[file]?.toLowerCase() ?? '';
  }

  /// The name the row for [pubkey] renders, presented as [moderation], resolved
  /// the same way `ConversationTile` resolves it: "Me" for a note to self.
  ///
  /// Falls back to the profile-or-generated value while [peerLabels] is null,
  /// which is the pre-delivery window only — matching the substitutes needs the
  /// strings, and there is nothing better to match on until they arrive.
  String _peerName(
    String pubkey, {
    required ModerationPresentation moderation,
    required Map<String, String> profileNames,
    required Set<String> vanishedPubkeys,
    required DmPeerLabels? peerLabels,
    required bool isNoteToSelf,
  }) {
    final profileName = profileNames[pubkey];
    if (peerLabels == null) {
      return profileName ?? UserProfile.defaultDisplayNameFor(pubkey);
    }
    return dmPeerName(
      pubkeyHex: pubkey,
      isVanished: vanishedPubkeys.contains(pubkey),
      moderation: moderation,
      labels: peerLabels,
      profileName: profileName,
      displayNameOverride: isNoteToSelf ? peerLabels.noteToSelf : null,
    );
  }

  Future<void> _onMarkRead(
    ConversationListMarkRead event,
    Emitter<ConversationListState> emit,
  ) async {
    await _dmRepository.markConversationAsRead(event.conversationId);
  }

  void _onNavigateToUser(
    ConversationListNavigateToUser event,
    Emitter<ConversationListState> emit,
  ) {
    final currentPubkey = _dmRepository.userPubkey;
    if (currentPubkey.isEmpty) return;

    final conversationId = DmRepository.computeConversationId([
      currentPubkey,
      event.participantPubkey,
    ]);
    emit(
      state.copyWith(
        navigationTarget: ConversationNavigationTarget(
          conversationId: conversationId,
          participantPubkeys: [event.participantPubkey],
        ),
      ),
    );
  }

  void _onNavigationConsumed(
    ConversationListNavigationConsumed event,
    Emitter<ConversationListState> emit,
  ) {
    emit(state.copyWith(clearNavigationTarget: true));
  }

  /// Swap in a freshly built [ProfileRepository] without recreating the bloc.
  ///
  /// A `ValueKey` on the owning `BlocProvider` would re-inflate every provider
  /// below it *and* the whole `InboxView` subtree — a `nested` key replaces the
  /// entire downstream chain, not just its own provider — losing the tab
  /// selection, scroll offset and search text. Swapping the dependency in place
  /// refreshes only what actually changed.
  void _onProfileRepositoryChanged(
    ConversationListProfileRepositoryChanged event,
    Emitter<ConversationListState> emit,
  ) {
    // The inbox can forward a repository in the frame its re-key closes this
    // bloc, so the event may run after close(): subscribing then would leak,
    // and the add() below would throw.
    if (isClosed) return;
    if (identical(_profileRepository, event.profileRepository)) return;
    _profileRepository = event.profileRepository;
    _subscribeToVanishedPubkeys();
    if (state.searchQuery.isEmpty) return;
    // Any names cached while no repository was available are deterministic
    // fallbacks, not real profiles. Drop them so the active query re-resolves.
    //
    // Re-resolve through the private event, never by re-adding
    // `ConversationListSearchQueryChanged`: that is the user-input stream, and
    // its `debounceRestartable` keeps only the newest event in a series. A
    // keystroke still inside the 300ms debounce would be superseded by this
    // handler's older `state.searchQuery`, snapping the results back to the
    // previous query while the text field still shows what the user typed.
    // Same reasoning as the data-path re-resolution in `_onStarted`.
    emit(state.copyWith(profileNames: const {}));
    add(const _ConversationListProfileResolutionRequested());
  }

  /// Re-trigger the watched streams so blocked users are filtered out.
  void _onBlocklistChanged(
    ConversationListBlocklistChanged event,
    Emitter<ConversationListState> emit,
  ) {
    add(const ConversationListStarted());
  }

  void _onRestoreRetryRequested(
    ConversationListRestoreRetryRequested event,
    Emitter<ConversationListState> emit,
  ) {
    // Same idiom as _onBlocklistChanged: re-entering _onStarted re-fires both
    // recovery passes (idempotent, shared in-flight) and restarts the stream,
    // so the gate is re-read and `requestsWithheld` recomputed. Going through
    // the stream rather than awaiting the drain matters — the drain returns
    // early without ever touching the recovery stream when it is uninitialized
    // or already complete, so a listener-only retry could leave the banner up
    // with nothing to clear it. The status switch in _onStarted keeps a loaded
    // list from flashing a spinner.
    add(const ConversationListStarted());
  }

  /// (Re)points the vanished-set subscription at [_profileRepository].
  ///
  /// Called at construction and again on every repository swap: the stream
  /// belongs to the instance, so keeping the old subscription would leave the
  /// index reading a repository nothing else is using any more.
  void _subscribeToVanishedPubkeys() {
    unawaited(_vanishedSubscription?.cancel());
    _vanishedSubscription = _profileRepository?.watchVanishedPubkeys().listen(
      // A stream callback resumes outside the handler that started it, so the
      // add has to be guarded — `close()` does not cancel it.
      (pubkeys) => addIfOpen(_ConversationListVanishedPubkeysChanged(pubkeys)),
      onError: (Object error, StackTrace stackTrace) {
        // Drift / IO failures are expected and are not Reportable.
        addError(error, stackTrace);
      },
    );
  }

  void _onVanishedPubkeysChanged(
    _ConversationListVanishedPubkeysChanged event,
    Emitter<ConversationListState> emit,
  ) {
    // Exact set equality without adding another dependency to this BLoC.
    if (event.pubkeys.length == state.vanishedPubkeys.length &&
        event.pubkeys.containsAll(state.vanishedPubkeys)) {
      return;
    }
    _emitWithVisible(emit, state.copyWith(vanishedPubkeys: event.pubkeys));
  }

  void _onPeerLabelsChanged(
    ConversationListPeerLabelsChanged event,
    Emitter<ConversationListState> emit,
  ) {
    if (event.labels == state.peerLabels) return;
    _emitWithVisible(emit, state.copyWith(peerLabels: event.labels));
  }

  /// Emits [next] with `visibleConversations` recomputed against it.
  ///
  /// Both naming inputs feed the search match, so changing either has to
  /// re-filter — otherwise a vanish discovered after the query was typed, or a
  /// language change, leaves the results reflecting the previous naming.
  void _emitWithVisible(
    Emitter<ConversationListState> emit,
    ConversationListState next,
  ) {
    emit(
      next.copyWith(
        visibleConversations: _computeVisible(
          next.conversations,
          blockedConversations: next.blockedConversations,
          filter: next.filter,
          query: next.searchQuery,
          profileNames: next.profileNames,
          vanishedPubkeys: next.vanishedPubkeys,
          peerLabels: next.peerLabels,
          userPubkey: _dmRepository.userPubkey,
          limit: next.currentLimit,
        ),
      ),
    );
  }

  /// Completes the first load once the list or its error state shows.
  @override
  void onChange(Change<ConversationListState> change) {
    super.onChange(change);
    final telemetry = _loadTelemetry;
    if (telemetry == null || !telemetry.isTiming) return;
    final next = change.nextState;
    switch (next.status) {
      case ConversationListStatus.loaded:
        telemetry.completeLoaded(
          itemCount:
              next.visibleConversations.length +
              (next.pinnedSupport == null ? 0 : 1),
          hasMore: next.hasMore,
        );
      case ConversationListStatus.error:
        telemetry.completeFailure();
      case ConversationListStatus.initial:
      case ConversationListStatus.loading:
        break;
    }
  }

  @override
  Future<void> close() {
    _loadTelemetry?.dismiss();
    unawaited(_vanishedSubscription?.cancel());
    // The gift-wrap subscription is owned by `dmRepositoryProvider` for the
    // whole authenticated session — do NOT stop it here. See #2931.
    return super.close();
  }
}
