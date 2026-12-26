// ABOUTME: BLoC for displaying another user's followers list
// ABOUTME: Fetches Kind 3 events that mention target user in 'p' tags

import 'dart:math';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/blocs/followers/follower_visibility.dart';
import 'package:unified_logger/unified_logger.dart';

part 'others_followers_event.dart';
part 'others_followers_state.dart';

/// BLoC for displaying another user's followers list.
///
/// Fetches Kind 3 (contact list) events that mention the target user
/// in their 'p' tags - these are users who follow the target.
///
/// Filters out blocked users before emitting state.
/// Uses [FollowRepository.watchOthersFollowersCached] for
/// stale-while-revalidate: cached pubkeys are served immediately while fresh
/// data loads from relays.
class OthersFollowersBloc
    extends Bloc<OthersFollowersEvent, OthersFollowersState> {
  OthersFollowersBloc({
    required FollowRepository followRepository,
    required ContentBlocklistRepository contentBlocklistRepository,
    required String? currentUserPubkey,
  }) : _followRepository = followRepository,
       _blocklistRepository = contentBlocklistRepository,
       _currentUserPubkey = currentUserPubkey,
       super(const OthersFollowersState()) {
    on<OthersFollowersListLoadRequested>(
      _onLoadRequested,
      transformer: restartable(),
    );
    on<OthersFollowersIncrementRequested>(_onIncrementRequested);
    on<OthersFollowersDecrementRequested>(_onDecrementRequested);
    on<OthersFollowersBlocklistChanged>(_onBlocklistChanged);
  }

  final FollowRepository _followRepository;
  final ContentBlocklistRepository _blocklistRepository;

  /// The signed-in account, or `null` when nobody is signed in.
  final String? _currentUserPubkey;

  /// Whether the current read's count included the viewer before their
  /// first local edit. The early and merged lists share one count request.
  bool? _viewerCountedBeforeEdit;

  /// Whether we follow [targetPubkey], as the follow graph presents it.
  ///
  /// Blocking leaves the local follow in place and drops it only from the
  /// kind 3 we publish (#6903), so the raw read still reports true for a
  /// blocked account. Answering true here would keep listing us among that
  /// account's followers, contradicting what we publish. `OthersFollowingBloc`
  /// already applies the same blocked rule to the mirror screen.
  bool _isFollowingTarget(String targetPubkey) =>
      !_blocklistRepository.isBlocked(targetPubkey) &&
      _followRepository.isFollowing(targetPubkey);

  /// Handle request to load another user's followers list.
  ///
  /// Delegates to [FollowRepository.watchOthersFollowersCached] for
  /// stale-while-revalidate: cached pubkeys are served immediately
  /// ([isRefreshing] = true) while the live fetch runs. A cache entry still
  /// within its TTL ends the stream without a fetch, so [isRefreshing] is
  /// cleared once the stream is done. Pull to refresh keeps the visible list
  /// and shows progress until the merged result arrives.
  Future<void> _onLoadRequested(
    OthersFollowersListLoadRequested event,
    Emitter<OthersFollowersState> emit,
  ) async {
    _viewerCountedBeforeEdit = null;
    if (state.status != .success || state.targetPubkey != event.targetPubkey) {
      final isSameTarget = state.targetPubkey == event.targetPubkey;
      emit(
        state.copyWith(
          status: .loading,
          targetPubkey: event.targetPubkey,
          isFollowingTarget: isSameTarget && state.isFollowingTarget,
          followersPubkeys: isSameTarget ? state.followersPubkeys : const [],
          // Must clear alongside followersPubkeys: the visible count derives
          // from the gap between the raw and filtered lists, so carrying the
          // previous target's raw pubkeys over would skew it.
          rawFollowersPubkeys: isSameTarget
              ? state.rawFollowersPubkeys
              : const [],
          authoritativeFollowerCount: isSameTarget
              ? state.authoritativeFollowerCount
              : 0,
        ),
      );
    } else if (event.forceRefresh) {
      emit(state.copyWith(isRefreshing: true));
    }

    try {
      await emit.forEach<CacheResult<FollowersSnapshot>>(
        _followRepository.watchOthersFollowersCached(
          event.targetPubkey,
          forceRefresh: event.forceRefresh,
        ),
        onData: (result) {
          var raw = result.data.pubkeys;
          var count = result.data.count;
          final viewer = _currentUserPubkey;
          final counted = _viewerCountedBeforeEdit;
          final isFollowingTarget = counted == null
              ? _isFollowingTarget(event.targetPubkey)
              : state.isFollowingTarget && _viewerShowsAsFollower;
          if (viewer != null && counted != null) {
            // The merge can name the viewer even though its count predates
            // the edit, or omit them from a partial list. Apply the net
            // change to that count and reconcile the row independently.
            if (counted != isFollowingTarget) {
              count = max(0, count + (isFollowingTarget ? 1 : -1));
            }
            if (!isFollowingTarget) {
              raw = raw.where((key) => key != viewer).toList();
            } else if (!raw.contains(viewer)) {
              raw = [...raw, viewer];
            }
          }
          final visiblePubkeys = filterOtherFollowerPubkeys(
            pubkeys: raw,
            blocklistRepository: _blocklistRepository,
            isFollowingTarget: isFollowingTarget,
            currentUserPubkey: _currentUserPubkey,
          );
          return state.copyWith(
            status: .success,
            targetPubkey: event.targetPubkey,
            rawFollowersPubkeys: raw,
            followersPubkeys: visiblePubkeys,
            authoritativeFollowerCount: count,
            isRefreshing: result.isStale,
            isFollowingTarget: isFollowingTarget,
          );
        },
        onError: (error, stackTrace) {
          Log.error(
            'Failed to load followers list for ${pubkeyForLogs(event.targetPubkey)}: $error',
            name: 'OthersFollowersBloc',
            category: LogCategory.system,
          );
          addError(error, stackTrace);
          if (state.status == OthersFollowersStatus.success) {
            return state.copyWith(isRefreshing: false);
          }
          return state.copyWith(status: .failure, isRefreshing: false);
        },
      );
      if (!emit.isDone && state.isRefreshing) {
        emit(state.copyWith(isRefreshing: false));
      }
    } catch (e, stackTrace) {
      Log.error(
        'Unexpected error loading followers list for ${pubkeyForLogs(event.targetPubkey)}: $e',
        name: 'OthersFollowersBloc',
        category: LogCategory.system,
      );
      addError(e, stackTrace);
      if (state.status == OthersFollowersStatus.success) {
        emit(state.copyWith(isRefreshing: false));
        return;
      }
      emit(state.copyWith(status: .failure, isRefreshing: false));
    }
  }

  /// Whether the viewer shows among the target's followers once they follow
  /// them: not while the target is blocked (see [_isFollowingTarget]).
  bool get _viewerShowsAsFollower {
    final target = state.targetPubkey;
    return target == null || !_blocklistRepository.isBlocked(target);
  }

  /// Optimistically add a follower to the list.
  ///
  /// For the viewer this is their own follow: they stop being hidden from
  /// the list, so the count shown rises by one whether or not the fetched
  /// list already named them. Nothing happens when the bloc already has
  /// them following.
  void _onIncrementRequested(
    OthersFollowersIncrementRequested event,
    Emitter<OthersFollowersState> emit,
  ) {
    final rawPubkeys = state.rawFollowersPubkeys;
    final isViewer = event.followerPubkey == _currentUserPubkey;
    final isListed = rawPubkeys.contains(event.followerPubkey);
    if (isViewer ? state.isFollowingTarget : isListed) return;

    final isFollowingTarget = isViewer
        ? _viewerShowsAsFollower
        : state.isFollowingTarget;
    if (isViewer && isFollowingTarget) _viewerCountedBeforeEdit ??= isListed;
    final newRaw = isListed
        ? rawPubkeys
        : [...rawPubkeys, event.followerPubkey];
    final visiblePubkeys = filterOtherFollowerPubkeys(
      pubkeys: newRaw,
      blocklistRepository: _blocklistRepository,
      isFollowingTarget: isFollowingTarget,
      currentUserPubkey: _currentUserPubkey,
    );
    emit(
      state.copyWith(
        rawFollowersPubkeys: newRaw,
        followersPubkeys: visiblePubkeys,
        authoritativeFollowerCount:
            state.authoritativeFollowerCount + (isListed ? 0 : 1),
        isFollowingTarget: isFollowingTarget,
      ),
    );
    Log.debug(
      'Optimistically added follower: ${pubkeyForLogs(event.followerPubkey)}',
      name: 'OthersFollowersBloc',
      category: LogCategory.system,
    );
  }

  /// Optimistically remove a follower from the list.
  ///
  /// For the viewer this is their own unfollow, or the undoing of a follow
  /// that failed: the count shown falls by one, also when the fetched list
  /// did not name them, since the count they are leaving included them.
  void _onDecrementRequested(
    OthersFollowersDecrementRequested event,
    Emitter<OthersFollowersState> emit,
  ) {
    final rawPubkeys = state.rawFollowersPubkeys;
    final isViewer = event.followerPubkey == _currentUserPubkey;
    final isListed = rawPubkeys.contains(event.followerPubkey);
    // The follow button can be used before the first snapshot. An unfollow
    // tells us that the pending count included the viewer even when we have
    // no rows to remove yet. A rollback then restores the original count.
    if (isViewer && state.status == OthersFollowersStatus.loading) {
      _viewerCountedBeforeEdit ??= true;
    }
    if (!isListed && !(isViewer && state.isFollowingTarget)) return;

    if (isViewer) _viewerCountedBeforeEdit ??= true;
    final isFollowingTarget = !isViewer && state.isFollowingTarget;
    final newRaw = isListed
        ? rawPubkeys.where((pubkey) => pubkey != event.followerPubkey).toList()
        : rawPubkeys;
    final visiblePubkeys = filterOtherFollowerPubkeys(
      pubkeys: newRaw,
      blocklistRepository: _blocklistRepository,
      isFollowingTarget: isFollowingTarget,
      currentUserPubkey: _currentUserPubkey,
    );
    emit(
      state.copyWith(
        rawFollowersPubkeys: newRaw,
        followersPubkeys: visiblePubkeys,
        authoritativeFollowerCount: max(
          0,
          state.authoritativeFollowerCount - 1,
        ),
        isFollowingTarget: isFollowingTarget,
      ),
    );
    Log.debug(
      'Optimistically removed follower: ${pubkeyForLogs(event.followerPubkey)}',
      name: 'OthersFollowersBloc',
      category: LogCategory.system,
    );
  }

  /// Re-filter followers when blocklist changes.
  void _onBlocklistChanged(
    OthersFollowersBlocklistChanged event,
    Emitter<OthersFollowersState> emit,
  ) {
    if (state.status != OthersFollowersStatus.success) return;
    final visiblePubkeys = filterOtherFollowerPubkeys(
      pubkeys: state.rawFollowersPubkeys,
      blocklistRepository: _blocklistRepository,
      isFollowingTarget: state.isFollowingTarget,
      currentUserPubkey: _currentUserPubkey,
    );
    // followerCount derives from the unchanged authoritative count, so
    // re-filtering alone updates it.
    emit(state.copyWith(followersPubkeys: visiblePubkeys));
  }
}
