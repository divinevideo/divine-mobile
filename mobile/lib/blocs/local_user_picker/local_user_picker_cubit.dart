// ABOUTME: Owns local mutual-picker loading, ranking, and retained snapshots.
// ABOUTME: Keeps first-visible positions stable across progressive sources and refreshes.

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/follow_list_ranking.dart';
import 'package:openvine/blocs/local_user_picker/local_user_picker_state.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/services/user_ranking/user_ranking_signals_loader.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:user_ranking/user_ranking.dart';

export 'local_user_picker_state.dart';

/// Local data for one owner/follow-source picker flow.
///
/// A replacement may inherit a snapshot only within that same flow. All data
/// dependencies are freshly injected; only the subscription handle is mutable.
class LocalUserPickerCubit extends Cubit<LocalUserPickerState>
    with CloseGuardedEmit<LocalUserPickerState> {
  LocalUserPickerCubit({
    required FollowRepository followRepository,
    required ProfileRepository? profileRepository,
    required UserRankingSignalsLoader? rankingSignalsLoader,
    required bool Function(String) isBlocked,
    String? excludedPubkey,
    LocalUserPickerState? initialState,
  }) : _followRepository = followRepository,
       _profileRepository = profileRepository,
       _rankingSignalsLoader = rankingSignalsLoader,
       _isBlocked = isBlocked,
       _excludedPubkey = excludedPubkey,
       super(
         _eligibleSnapshot(
           initialState ?? LocalUserPickerState(),
           followRepository,
           rankingSignalsLoader,
           isBlocked,
           excludedPubkey,
         ),
       );

  final FollowRepository _followRepository;
  final ProfileRepository? _profileRepository;
  final UserRankingSignalsLoader? _rankingSignalsLoader;
  final bool Function(String) _isBlocked;
  final String? _excludedPubkey;
  StreamSubscription<List<String>>? _followersSubscription;

  static LocalUserPickerState _eligibleSnapshot(
    LocalUserPickerState snapshot,
    FollowRepository followRepository,
    UserRankingSignalsLoader? loader,
    bool Function(String) isBlocked,
    String? excludedPubkey,
  ) {
    final following = followRepository.followingPubkeys.toSet();
    final retained = snapshot.profiles
        .where(
          (profile) =>
              (!followRepository.isInitialized ||
                  following.contains(profile.pubkey)) &&
              (loader?.isEligible(profile.pubkey) ?? true) &&
              !isBlocked(profile.pubkey) &&
              (excludedPubkey == null ||
                  !pubkeysEqual(profile.pubkey, excludedPubkey)),
        )
        .toList();
    final keys = retained.map((p) => p.pubkey).toSet();
    return snapshot.copyWith(
      profiles: retained,
      rankingSignals: {
        for (final entry in snapshot.rankingSignals.entries)
          if (keys.contains(entry.key)) entry.key: entry.value,
      },
    );
  }

  bool _isEligible(String pubkey) =>
      (_rankingSignalsLoader?.isEligible(pubkey) ?? true) &&
      !_isBlocked(pubkey) &&
      (_excludedPubkey == null || !pubkeysEqual(pubkey, _excludedPubkey));

  void queryChanged(String query) {
    emit(state.copyWith(query: query));
    // The failure message asks the viewer to try again.
    if (state.status == LocalUserPickerStatus.failure &&
        state.profiles.isEmpty) {
      runDetached(
        started(),
        'load the user picker again',
        logName: 'UserPickerSheet',
        category: LogCategory.ui,
      );
    }
  }

  /// The UI supplies localized text, never a captured BuildContext callback.
  void identityChanged({
    required Set<String> vanishedPubkeys,
    required String deletedAccountLabel,
  }) => emit(
    state.copyWith(
      vanishedPubkeys: vanishedPubkeys,
      deletedAccountLabel: deletedAccountLabel,
    ),
  );

  void _reportError(Object error, StackTrace stackTrace) => runDetached(
    Future<void>.error(error, stackTrace),
    'load the user picker',
    logName: 'UserPickerSheet',
    category: LogCategory.ui,
  );

  /// Lists saved mutuals as each follower source confirms them, then adds the
  /// others as their profiles arrive.
  ///
  /// The repository owns its source strategy, including all-source failure.
  Future<void> started() async {
    final profileRepository = _profileRepository;
    final loader = _rankingSignalsLoader;
    if (isClosed || profileRepository == null || loader == null) return;
    final revision = state.loadRevision + 1;
    emit(
      state.copyWith(
        loadRevision: revision,
        status: LocalUserPickerStatus.loading,
      ),
    );
    bool isCurrent() => !isClosed && state.loadRevision == revision;
    await _followersSubscription?.cancel();
    if (!isCurrent()) return;
    // A same-owner repository replacement has no following snapshot yet.
    // Preserve inherited mutuals until initialization can confirm membership.
    if (!_followRepository.isInitialized) {
      await _followRepository.initialized;
      if (!isCurrent()) return;
    }
    final followingPubkeys = List<String>.of(
      _followRepository.followingPubkeys,
    );
    final signals = await loadFollowListRankingSignals(
      pubkeys: followingPubkeys,
      loader: loader,
      logName: 'UserPickerSheet',
      onError: (error, stackTrace) {
        if (isCurrent()) _reportError(error, stackTrace);
      },
    );
    if (!isCurrent()) return;
    var cached = const <UserProfile>[];
    try {
      cached = await profileRepository.getCachedProfiles(
        pubkeys: followingPubkeys,
      );
    } catch (error, stackTrace) {
      // Confirmed mutuals can still be fetched.
      if (isCurrent()) _reportError(error, stackTrace);
    }
    if (!isCurrent()) return;

    // Read at every step: the viewer can unfollow or block someone meanwhile.
    Set<String> eligibleFollows() => {
      for (final pubkey in _followRepository.followingPubkeys)
        if (signals.containsKey(pubkey) && _isEligible(pubkey)) pubkey,
    };

    void finish(LocalUserPickerStatus status) {
      if (!isCurrent() || state.status != LocalUserPickerStatus.loading) return;
      emitIfOpen(state.copyWith(status: status));
      if (state.profiles.isEmpty) loader.refreshInBackground(const []);
    }

    final eligible = eligibleFollows();
    final inherited = state.profiles
        .where((profile) => eligible.contains(profile.pubkey))
        .toList();
    emitIfOpen(state.copyWith(rankingSignals: signals, profiles: inherited));
    if (eligible.isEmpty) {
      finish(LocalUserPickerStatus.ready);
      return;
    }

    final profilesByKey = {
      for (final profile in inherited) profile.pubkey: profile,
      for (final profile in cached) profile.pubkey: profile,
    };
    // An inherited row may only have a generated name: ask for it again.
    final savedOrRequested = {
      for (final profile in profilesByKey.values)
        if (profile.eventId.isNotEmpty) profile.pubkey,
    };
    var mutuals = const <String>[];
    var fetching = Future<void>.value();

    void showProfiles(Iterable<String> pubkeys) {
      if (!isCurrent()) return;
      final byKey = {
        for (final pubkey in pubkeys) pubkey: ?profilesByKey[pubkey],
      };
      final ranked = rankFollowListSnapshot(
        pubkeys: byKey.keys.toList(),
        signals: state.rankingSignals,
        names: {
          for (final profile in byKey.values)
            profile.pubkey: state.renderedName(profile),
        },
        isEligible: eligibleFollows().contains,
        isSmartOrderReady: state.orderReady,
        previousSmartOrder: state.order,
        now: DateTime.now(),
      );
      final first = state.profiles.isEmpty;
      // An empty first list would fix the order before anyone is ranked.
      if (first && ranked.smartOrder.isEmpty) return;
      final ordered = state.order.toSet();
      emitIfOpen(
        state.copyWith(
          order: [
            ...state.order,
            ...ranked.smartOrder.where((key) => !ordered.contains(key)),
          ],
          orderReady: true,
          profiles: [for (final key in ranked.smartOrder) byKey[key]!],
        ),
      );
      if (first) loader.refreshInBackground(ranked.smartOrder);
    }

    Future<void> addMissing(List<String> pubkeys) async {
      for (final slice in pubkeys.slices(searchProfileResolveChunkSize)) {
        if (!isCurrent()) return;
        final batch = slice.where(eligibleFollows().contains).toList();
        var fetched = const <String, UserProfile>{};
        try {
          fetched = await profileRepository.fetchBatchProfiles(pubkeys: batch);
        } catch (error, stackTrace) {
          // Still mutuals: listed below without their profile.
          if (isCurrent()) _reportError(error, stackTrace);
        }
        for (final pubkey in batch) {
          if (state.vanishedPubkeys.contains(pubkey) ||
              profileRepository.isVanished(pubkey)) {
            // A deleted account must not come back, even from an old copy.
            profilesByKey.remove(pubkey);
          } else {
            profilesByKey[pubkey] =
                fetched[pubkey] ?? UserProfile.withoutMetadata(pubkey);
          }
        }
        showProfiles(mutuals);
      }
    }

    _followersSubscription = _followRepository.streamMyFollowers().listen(
      (followers) {
        if (!isCurrent()) return;
        final followerSet = followers.toSet();
        final followingSet = _followRepository.followingPubkeys.toSet();
        // Confirmation is newer than the cached signal snapshot. Preserve its
        // activity evidence while updating both relationship directions.
        emitIfOpen(
          state.copyWith(
            rankingSignals: {
              for (final entry in signals.entries)
                entry.key: UserRankingSignals(
                  pubkey: entry.key,
                  youFollow: followingSet.contains(entry.key),
                  followsYou: followerSet.contains(entry.key),
                  lastInteractionAt: entry.value.lastInteractionAt,
                  hasVerifiedNip05: entry.value.hasVerifiedNip05,
                  videoCount: entry.value.videoCount,
                  lastPostedAt: entry.value.lastPostedAt,
                ),
            },
          ),
        );
        // In follow order, which is public: requesting profiles in ranked
        // order would show the server who is closest to the viewer.
        mutuals = followingSet.where(followerSet.contains).toList();
        showProfiles(mutuals);
        final missing = mutuals.where(savedOrRequested.add).toList();
        if (missing.isNotEmpty) {
          fetching = fetching.then((_) => addMissing(missing));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!isCurrent()) return;
        _reportError(error, stackTrace);
        // Nothing after the picker checks that a pick follows back, so list
        // unconfirmed follows only when no source answered at all.
        showProfiles(
          error is IncompleteFollowerLookupException
              ? mutuals
              : profilesByKey.keys,
        );
        finish(LocalUserPickerStatus.failure);
      },
      onDone: () => runDetached(
        fetching.then((_) {
          if (!isCurrent() || state.status != LocalUserPickerStatus.loading) {
            return;
          }
          // A successful empty union can complete without emitting. Drop
          // inherited rows that were never confirmed by this lookup.
          if (mutuals.isEmpty) showProfiles(mutuals);
          finish(LocalUserPickerStatus.ready);
        }),
        'finish loading the user picker',
        logName: 'UserPickerSheet',
        category: LogCategory.ui,
      ),
    );
  }

  @override
  Future<void> close() {
    unawaited(_followersSubscription?.cancel());
    return super.close();
  }
}
