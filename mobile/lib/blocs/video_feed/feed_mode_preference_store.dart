// ABOUTME: Reads/writes the persisted home-feed source (a FeedMode or curated
// ABOUTME: list selection), account-scoped, with conservative migration off the
// ABOUTME: legacy global key. Extracted from VideoFeedBloc (epic #4339).

part of 'video_feed_bloc.dart';

/// Legacy SharedPreferences key for persisting the selected feed mode.
///
/// New authenticated sessions use a pubkey-scoped key so switching accounts
/// cannot carry a previous account's Following/list selection into a newly
/// imported key with a different social graph.
const String _legacyFeedModeKey = legacyHomeFeedModeKey;

/// Persists and restores the selected [VideoFeedSource] for [VideoFeedBloc].
class FeedModePreferenceStore {
  FeedModePreferenceStore({
    required SharedPreferences? sharedPreferences,
    required String? userPubkey,
    required FollowRepository followRepository,
    required CuratedListRepository curatedListRepository,
    HashtagSubscriptionRepository? hashtagSubscriptionRepository,
    FeedModePersistenceCoordinator? persistenceCoordinator,
  }) : _sharedPreferences = sharedPreferences,
       _userPubkey = userPubkey,
       _followRepository = followRepository,
       _curatedListRepository = curatedListRepository,
       _hashtagSubscriptionRepository = hashtagSubscriptionRepository,
       _coordinator =
           persistenceCoordinator ??
           FeedModePersistenceCoordinator(
             sharedPreferences: sharedPreferences,
             userPubkey: userPubkey,
           ) {
    if (!_coordinator.matches(
      sharedPreferences: sharedPreferences,
      userPubkey: userPubkey,
    )) {
      throw ArgumentError(
        'The persistence coordinator must match the account and preferences.',
      );
    }
    _lease = _coordinator.claim();
  }

  final SharedPreferences? _sharedPreferences;
  final String? _userPubkey;
  final FollowRepository _followRepository;
  final CuratedListRepository _curatedListRepository;
  final HashtagSubscriptionRepository? _hashtagSubscriptionRepository;
  final FeedModePersistenceCoordinator _coordinator;
  late final FeedModePersistenceLease _lease;

  /// Account-scoped key the selected source is stored under.
  String get key => _coordinator.key;

  String? get _savedScopedValue => _lease.savedValue;

  bool _usesAutomaticDefault(FeedMode mode) =>
      mode == FeedMode.forYou &&
      ClassicsWarmup.isEnrolled(_sharedPreferences, _userPubkey);

  /// Restores the saved source. For an enrolled account without a saved
  /// choice, the For You default starts in Classics until warmup completes.
  /// Other starts use [fallbackMode] when nothing is stored.
  ///
  /// A stored people list is restored only while it is still among
  /// [followedPeopleLists]; otherwise the feed falls back to For You, as it
  /// does for a curated list that is no longer subscribed.
  VideoFeedSource restoreSource(
    FeedMode fallbackMode, {
    List<PeopleListSearchResult> followedPeopleLists = const [],
  }) {
    // A legacy global value predates this account on the device, so it cannot
    // be the account's own choice; read only the scoped value.
    final automatic = _usesAutomaticDefault(fallbackMode);
    final saved = automatic ? _savedScopedValue : savedValue();
    if (saved == null) {
      return VideoFeedSource.fromMode(
        automatic &&
                ClassicsWarmup.startsInClassics(_sharedPreferences, _userPubkey)
            ? FeedMode.classic
            : fallbackMode,
      );
    }
    return sourceFromValue(saved, followedPeopleLists: followedPeopleLists) ??
        const VideoFeedSource.forYou();
  }

  /// The stored persistence value for the active account, migrating a legacy
  /// global value conservatively when safe.
  String? savedValue() {
    final prefs = _sharedPreferences;
    if (prefs == null) return null;

    final scoped = _savedScopedValue;
    if (scoped != null) return scoped;

    // Only unauthenticated/test callers should keep reading the legacy global
    // key directly. Authenticated sessions migrate it conservatively below.
    if (_userPubkey == null) {
      return prefs.getString(_legacyFeedModeKey);
    }

    final legacy = prefs.getString(_legacyFeedModeKey);
    if (legacy == null) return null;

    final migratedSource = sourceFromValue(legacy);
    if (migratedSource == null) return null;

    // The bug fixed here: a newly imported key could inherit another account's
    // Following mode and land on an empty feed. Only migrate Following when
    // the current account already has a non-empty following list.
    if (migratedSource.type == VideoFeedSourceType.following &&
        _followRepository.followingPubkeys.isEmpty) {
      return null;
    }

    // A legacy list preference cannot be proven to belong to the authenticated
    // account because the curated-list bridge can briefly hold stale data
    // across account switches. Only restore list selections from scoped keys.
    // A people list never resolves here: the legacy key predates them and
    // [sourceFromValue] is given no followed lists to match against.
    if (migratedSource.type == VideoFeedSourceType.subscribedList ||
        migratedSource.type == VideoFeedSourceType.subscribedHashtag) {
      return null;
    }

    unawaited(persist(migratedSource));
    return migratedSource.persistenceValue;
  }

  /// Resolves a persisted value to a [VideoFeedSource], or `null` when unknown.
  /// A legacy raw curated d-tag upgrades only from a complete snapshot. A partial
  /// copy set cannot prove that another author does not share that d-tag.
  VideoFeedSource? sourceFromValue(
    String saved, {
    List<PeopleListSearchResult> followedPeopleLists = const [],
  }) {
    if (saved.startsWith('hashtag:')) {
      final canonical = saved.substring('hashtag:'.length);
      for (final tag
          in _hashtagSubscriptionRepository?.subscriptions ??
              <HashtagSubscription>[]) {
        if (tag.canonicalTag == canonical) {
          return VideoFeedSource.subscribedHashtag(
            hashtag: canonical,
            displayTag: tag.displayTag,
          );
        }
      }
      return null;
    }
    if (saved.startsWith(VideoFeedSource.peopleListPersistencePrefix)) {
      for (final followed in followedPeopleLists) {
        final source = VideoFeedSource.peopleList(
          listId: followed.list.id,
          listName: followed.list.name,
          listOwnerPubkey: followed.ownerPubkey,
        );
        if (source.persistenceValue == saved) return source;
      }
      return null;
    }
    if (VideoFeedSource.isCuratedListPreference(saved)) {
      CuratedList? list;
      if (saved.startsWith(VideoFeedSource.curatedListPersistencePrefix)) {
        final canonical = saved.substring(
          VideoFeedSource.curatedListPersistencePrefix.length,
        );
        final exact = _curatedListRepository.getListById(canonical);
        if (exact?.authorScopedId == canonical) list = exact;
      } else {
        // Published list: records contain complete raw d-tags. A d-tag can
        // itself look like another author's coordinate; never reinterpret it
        // as that coordinate when its original author is unavailable.
        if (!_curatedListRepository.hasCompleteSubscriptionSnapshot) {
          return null;
        }
        final legacy = saved.substring('list:'.length);
        final candidates = {
          for (final candidate in _curatedListRepository.getSubscribedLists())
            if (candidate.id == legacy) candidate.authorScopedId: candidate,
        };
        if (candidates.length == 1) list = candidates.values.single;
      }
      if (list != null) {
        return VideoFeedSource.subscribedList(
          listId: list.authorScopedId,
          listName: list.name,
        );
      }
      return null;
    }
    if (saved == FeedMode.following.name) {
      return const VideoFeedSource.following();
    }
    if (saved == FeedMode.latest.name) {
      return const VideoFeedSource.newVideos();
    }
    if (saved == FeedMode.forYou.name) {
      return const VideoFeedSource.forYou();
    }
    if (saved == FeedMode.classic.name) {
      return const VideoFeedSource.classic();
    }
    return null;
  }

  /// Preference-only canonical namespace; source/menu/protocol IDs stay stable.
  static String storageValueFor(VideoFeedSource source) =>
      source.type == VideoFeedSourceType.subscribedList
      ? '${VideoFeedSource.curatedListPersistencePrefix}${source.listId}'
      : source.persistenceValue;

  /// Writes [source] to the scoped key and clears the legacy global key for
  /// authenticated sessions.
  ///
  /// A refused native write is logged and dropped: the choice still applies for
  /// this session, and failing to remember it must not stop the feed loading.
  Future<void> persist(VideoFeedSource source) async {
    try {
      await _lease.persist(storageValueFor(source));
    } on FeedModePersistenceException catch (error, stackTrace) {
      Log.warning(
        'Home could not save the selected feed source',
        name: 'FeedModePreferenceStore',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<ProvisionalFeedModeWrite> _prepare(VideoFeedSource source) =>
      _lease.prepare(storageValueFor(source));

  void _release() => _lease.release();
}
