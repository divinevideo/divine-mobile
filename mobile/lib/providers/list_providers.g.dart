// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'list_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provider for videos in a specific curated list

@ProviderFor(curatedListVideos)
final curatedListVideosProvider = CuratedListVideosFamily._();

/// Provider for videos in a specific curated list

final class CuratedListVideosProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  /// Provider for videos in a specific curated list
  CuratedListVideosProvider._({
    required CuratedListVideosFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'curatedListVideosProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$curatedListVideosHash();

  @override
  String toString() {
    return r'curatedListVideosProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<String>> create(Ref ref) {
    final argument = this.argument as String;
    return curatedListVideos(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CuratedListVideosProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$curatedListVideosHash() => r'ce7db4b5ea59279d88325cdc9e928dc5a89a92b0';

/// Provider for videos in a specific curated list

final class CuratedListVideosFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<String>>, String> {
  CuratedListVideosFamily._()
    : super(
        retry: null,
        name: r'curatedListVideosProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Provider for videos in a specific curated list

  CuratedListVideosProvider call(String listId) =>
      CuratedListVideosProvider._(argument: listId, from: this);

  @override
  String toString() => r'curatedListVideosProvider';
}

/// Reads dependencies synchronously during build before the stream starts.

@ProviderFor(userListMemberVideosByRoster)
final userListMemberVideosByRosterProvider =
    UserListMemberVideosByRosterFamily._();

/// Reads dependencies synchronously during build before the stream starts.

final class UserListMemberVideosByRosterProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VideoEvent>>,
          List<VideoEvent>,
          Stream<List<VideoEvent>>
        >
    with $FutureModifier<List<VideoEvent>>, $StreamProvider<List<VideoEvent>> {
  /// Reads dependencies synchronously during build before the stream starts.
  UserListMemberVideosByRosterProvider._({
    required UserListMemberVideosByRosterFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutomaticRetry,
         name: r'userListMemberVideosByRosterProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$userListMemberVideosByRosterHash();

  @override
  String toString() {
    return r'userListMemberVideosByRosterProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<VideoEvent>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<VideoEvent>> create(Ref ref) {
    final argument = this.argument as String;
    return userListMemberVideosByRoster(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is UserListMemberVideosByRosterProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$userListMemberVideosByRosterHash() =>
    r'5e1e2ee8822c156866389999109f837165f253b5';

/// Reads dependencies synchronously during build before the stream starts.

final class UserListMemberVideosByRosterFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<VideoEvent>>, String> {
  UserListMemberVideosByRosterFamily._()
    : super(
        retry: _noAutomaticRetry,
        name: r'userListMemberVideosByRosterProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Reads dependencies synchronously during build before the stream starts.

  UserListMemberVideosByRosterProvider call(String rosterKey) =>
      UserListMemberVideosByRosterProvider._(argument: rosterKey, from: this);

  @override
  String toString() => r'userListMemberVideosByRosterProvider';
}

/// Provider that fetches a public curated list (kind 30005) by author +
/// d-tag for the `/list/:pubkey/:listId` universal-link route.
///
/// Unlike [curatedListVideos], this does not require the list to be in
/// local storage — it resolves from cache + relays, so deep links to lists
/// the user has never seen still work. Returns `null` when no matching
/// list event exists.

@ProviderFor(publicCuratedList)
final publicCuratedListProvider = PublicCuratedListFamily._();

/// Provider that fetches a public curated list (kind 30005) by author +
/// d-tag for the `/list/:pubkey/:listId` universal-link route.
///
/// Unlike [curatedListVideos], this does not require the list to be in
/// local storage — it resolves from cache + relays, so deep links to lists
/// the user has never seen still work. Returns `null` when no matching
/// list event exists.

final class PublicCuratedListProvider
    extends
        $FunctionalProvider<
          AsyncValue<CuratedList?>,
          CuratedList?,
          FutureOr<CuratedList?>
        >
    with $FutureModifier<CuratedList?>, $FutureProvider<CuratedList?> {
  /// Provider that fetches a public curated list (kind 30005) by author +
  /// d-tag for the `/list/:pubkey/:listId` universal-link route.
  ///
  /// Unlike [curatedListVideos], this does not require the list to be in
  /// local storage — it resolves from cache + relays, so deep links to lists
  /// the user has never seen still work. Returns `null` when no matching
  /// list event exists.
  PublicCuratedListProvider._({
    required PublicCuratedListFamily super.from,
    required ({String authorPubkey, String listId}) super.argument,
  }) : super(
         retry: null,
         name: r'publicCuratedListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicCuratedListHash();

  @override
  String toString() {
    return r'publicCuratedListProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<CuratedList?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CuratedList?> create(Ref ref) {
    final argument = this.argument as ({String authorPubkey, String listId});
    return publicCuratedList(
      ref,
      authorPubkey: argument.authorPubkey,
      listId: argument.listId,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PublicCuratedListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicCuratedListHash() => r'2b8f4915387aa7b0954908543571a9c780921860';

/// Provider that fetches a public curated list (kind 30005) by author +
/// d-tag for the `/list/:pubkey/:listId` universal-link route.
///
/// Unlike [curatedListVideos], this does not require the list to be in
/// local storage — it resolves from cache + relays, so deep links to lists
/// the user has never seen still work. Returns `null` when no matching
/// list event exists.

final class PublicCuratedListFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<CuratedList?>,
          ({String authorPubkey, String listId})
        > {
  PublicCuratedListFamily._()
    : super(
        retry: null,
        name: r'publicCuratedListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Provider that fetches a public curated list (kind 30005) by author +
  /// d-tag for the `/list/:pubkey/:listId` universal-link route.
  ///
  /// Unlike [curatedListVideos], this does not require the list to be in
  /// local storage — it resolves from cache + relays, so deep links to lists
  /// the user has never seen still work. Returns `null` when no matching
  /// list event exists.

  PublicCuratedListProvider call({
    required String authorPubkey,
    required String listId,
  }) => PublicCuratedListProvider._(
    argument: (authorPubkey: authorPubkey, listId: listId),
    from: this,
  );

  @override
  String toString() => r'publicCuratedListProvider';
}

/// The viewer's own video lists with card-fan thumbnails resolved.
///
/// The profile's My Lists gallery renders instantly from the service's
/// lists (placeholder fans) and swaps to these enriched copies when the
/// resolver returns.

@ProviderFor(myListsWithThumbnails)
final myListsWithThumbnailsProvider = MyListsWithThumbnailsProvider._();

/// The viewer's own video lists with card-fan thumbnails resolved.
///
/// The profile's My Lists gallery renders instantly from the service's
/// lists (placeholder fans) and swaps to these enriched copies when the
/// resolver returns.

final class MyListsWithThumbnailsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CuratedList>>,
          List<CuratedList>,
          FutureOr<List<CuratedList>>
        >
    with
        $FutureModifier<List<CuratedList>>,
        $FutureProvider<List<CuratedList>> {
  /// The viewer's own video lists with card-fan thumbnails resolved.
  ///
  /// The profile's My Lists gallery renders instantly from the service's
  /// lists (placeholder fans) and swaps to these enriched copies when the
  /// resolver returns.
  MyListsWithThumbnailsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myListsWithThumbnailsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myListsWithThumbnailsHash();

  @$internal
  @override
  $FutureProviderElement<List<CuratedList>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<CuratedList>> create(Ref ref) {
    return myListsWithThumbnails(ref);
  }
}

String _$myListsWithThumbnailsHash() =>
    r'6e5be792fb9f7125ca0d9c7c70496a8116307ccf';

/// Resolves a discovered public people list by author + d-tag from relays.
///
/// The owner-scoped [PeopleListsBloc] only holds the viewer's own lists, so
/// discovery cards and deep links to someone else's list resolve through
/// this instead.

@ProviderFor(publicPeopleList)
final publicPeopleListProvider = PublicPeopleListFamily._();

/// Resolves a discovered public people list by author + d-tag from relays.
///
/// The owner-scoped [PeopleListsBloc] only holds the viewer's own lists, so
/// discovery cards and deep links to someone else's list resolve through
/// this instead.

final class PublicPeopleListProvider
    extends
        $FunctionalProvider<
          AsyncValue<UserList?>,
          UserList?,
          FutureOr<UserList?>
        >
    with $FutureModifier<UserList?>, $FutureProvider<UserList?> {
  /// Resolves a discovered public people list by author + d-tag from relays.
  ///
  /// The owner-scoped [PeopleListsBloc] only holds the viewer's own lists, so
  /// discovery cards and deep links to someone else's list resolve through
  /// this instead.
  PublicPeopleListProvider._({
    required PublicPeopleListFamily super.from,
    required ({String ownerPubkey, String listId}) super.argument,
  }) : super(
         retry: _noAutomaticRetry,
         name: r'publicPeopleListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$publicPeopleListHash();

  @override
  String toString() {
    return r'publicPeopleListProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<UserList?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<UserList?> create(Ref ref) {
    final argument = this.argument as ({String ownerPubkey, String listId});
    return publicPeopleList(
      ref,
      ownerPubkey: argument.ownerPubkey,
      listId: argument.listId,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PublicPeopleListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$publicPeopleListHash() => r'8c898936da06f932f82aa6714f85bd93b8ecc72c';

/// Resolves a discovered public people list by author + d-tag from relays.
///
/// The owner-scoped [PeopleListsBloc] only holds the viewer's own lists, so
/// discovery cards and deep links to someone else's list resolve through
/// this instead.

final class PublicPeopleListFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<UserList?>,
          ({String ownerPubkey, String listId})
        > {
  PublicPeopleListFamily._()
    : super(
        retry: _noAutomaticRetry,
        name: r'publicPeopleListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Resolves a discovered public people list by author + d-tag from relays.
  ///
  /// The owner-scoped [PeopleListsBloc] only holds the viewer's own lists, so
  /// discovery cards and deep links to someone else's list resolve through
  /// this instead.

  PublicPeopleListProvider call({
    required String ownerPubkey,
    required String listId,
  }) => PublicPeopleListProvider._(
    argument: (ownerPubkey: ownerPubkey, listId: listId),
    from: this,
  );

  @override
  String toString() => r'publicPeopleListProvider';
}

/// The videos of a curated list held in local storage (the viewer's own lists
/// and the ones they follow), as [_listVideos] reads them, from the relays
/// alone: a private list's decrypted contents must not reach Funnelcake as
/// one request.
///
/// For a series it reads only the episodes
/// ([CuratedList.seriesEpisodes]), so another entry on it never
/// shows, not even while it resolves before any episode.
///
/// `Ref` is either read synchronously in `build` or guarded by [_LiveDeps] —
/// this provider is the one that matters most, because
/// `curated_list_feed_screen` calls
/// `ref.invalidate(curatedListVideoEventsProvider(listId))` on pull-to-refresh,
/// which disposes the previous build while it is still awaiting its reads.

@ProviderFor(curatedListVideoEvents)
final curatedListVideoEventsProvider = CuratedListVideoEventsFamily._();

/// The videos of a curated list held in local storage (the viewer's own lists
/// and the ones they follow), as [_listVideos] reads them, from the relays
/// alone: a private list's decrypted contents must not reach Funnelcake as
/// one request.
///
/// For a series it reads only the episodes
/// ([CuratedList.seriesEpisodes]), so another entry on it never
/// shows, not even while it resolves before any episode.
///
/// `Ref` is either read synchronously in `build` or guarded by [_LiveDeps] —
/// this provider is the one that matters most, because
/// `curated_list_feed_screen` calls
/// `ref.invalidate(curatedListVideoEventsProvider(listId))` on pull-to-refresh,
/// which disposes the previous build while it is still awaiting its reads.

final class CuratedListVideoEventsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VideoEvent>>,
          List<VideoEvent>,
          Stream<List<VideoEvent>>
        >
    with $FutureModifier<List<VideoEvent>>, $StreamProvider<List<VideoEvent>> {
  /// The videos of a curated list held in local storage (the viewer's own lists
  /// and the ones they follow), as [_listVideos] reads them, from the relays
  /// alone: a private list's decrypted contents must not reach Funnelcake as
  /// one request.
  ///
  /// For a series it reads only the episodes
  /// ([CuratedList.seriesEpisodes]), so another entry on it never
  /// shows, not even while it resolves before any episode.
  ///
  /// `Ref` is either read synchronously in `build` or guarded by [_LiveDeps] —
  /// this provider is the one that matters most, because
  /// `curated_list_feed_screen` calls
  /// `ref.invalidate(curatedListVideoEventsProvider(listId))` on pull-to-refresh,
  /// which disposes the previous build while it is still awaiting its reads.
  CuratedListVideoEventsProvider._({
    required CuratedListVideoEventsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'curatedListVideoEventsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$curatedListVideoEventsHash();

  @override
  String toString() {
    return r'curatedListVideoEventsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<VideoEvent>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<VideoEvent>> create(Ref ref) {
    final argument = this.argument as String;
    return curatedListVideoEvents(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CuratedListVideoEventsProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$curatedListVideoEventsHash() =>
    r'7ac32ba0446b0410ea7e61de61c1885b27b7753f';

/// The videos of a curated list held in local storage (the viewer's own lists
/// and the ones they follow), as [_listVideos] reads them, from the relays
/// alone: a private list's decrypted contents must not reach Funnelcake as
/// one request.
///
/// For a series it reads only the episodes
/// ([CuratedList.seriesEpisodes]), so another entry on it never
/// shows, not even while it resolves before any episode.
///
/// `Ref` is either read synchronously in `build` or guarded by [_LiveDeps] —
/// this provider is the one that matters most, because
/// `curated_list_feed_screen` calls
/// `ref.invalidate(curatedListVideoEventsProvider(listId))` on pull-to-refresh,
/// which disposes the previous build while it is still awaiting its reads.

final class CuratedListVideoEventsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<VideoEvent>>, String> {
  CuratedListVideoEventsFamily._()
    : super(
        retry: null,
        name: r'curatedListVideoEventsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The videos of a curated list held in local storage (the viewer's own lists
  /// and the ones they follow), as [_listVideos] reads them, from the relays
  /// alone: a private list's decrypted contents must not reach Funnelcake as
  /// one request.
  ///
  /// For a series it reads only the episodes
  /// ([CuratedList.seriesEpisodes]), so another entry on it never
  /// shows, not even while it resolves before any episode.
  ///
  /// `Ref` is either read synchronously in `build` or guarded by [_LiveDeps] —
  /// this provider is the one that matters most, because
  /// `curated_list_feed_screen` calls
  /// `ref.invalidate(curatedListVideoEventsProvider(listId))` on pull-to-refresh,
  /// which disposes the previous build while it is still awaiting its reads.

  CuratedListVideoEventsProvider call(String listId) =>
      CuratedListVideoEventsProvider._(argument: listId, from: this);

  @override
  String toString() => r'curatedListVideoEventsProvider';
}

/// The videos a list names, for a discovered list that is not in local
/// storage, as [_listVideos] reads them.
///
/// The body is a plain function, and the reads it needs after an `await` go
/// through [_LiveDeps] — see there for why an `async*` body cannot touch `Ref`.

@ProviderFor(videoEventsByIds)
final videoEventsByIdsProvider = VideoEventsByIdsFamily._();

/// The videos a list names, for a discovered list that is not in local
/// storage, as [_listVideos] reads them.
///
/// The body is a plain function, and the reads it needs after an `await` go
/// through [_LiveDeps] — see there for why an `async*` body cannot touch `Ref`.

final class VideoEventsByIdsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VideoEvent>>,
          List<VideoEvent>,
          Stream<List<VideoEvent>>
        >
    with $FutureModifier<List<VideoEvent>>, $StreamProvider<List<VideoEvent>> {
  /// The videos a list names, for a discovered list that is not in local
  /// storage, as [_listVideos] reads them.
  ///
  /// The body is a plain function, and the reads it needs after an `await` go
  /// through [_LiveDeps] — see there for why an `async*` body cannot touch `Ref`.
  VideoEventsByIdsProvider._({
    required VideoEventsByIdsFamily super.from,
    required List<String> super.argument,
  }) : super(
         retry: null,
         name: r'videoEventsByIdsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$videoEventsByIdsHash();

  @override
  String toString() {
    return r'videoEventsByIdsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<VideoEvent>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<VideoEvent>> create(Ref ref) {
    final argument = this.argument as List<String>;
    return videoEventsByIds(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VideoEventsByIdsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$videoEventsByIdsHash() => r'7db4f698a5a5d636b09a24b371919e3a87302e1b';

/// The videos a list names, for a discovered list that is not in local
/// storage, as [_listVideos] reads them.
///
/// The body is a plain function, and the reads it needs after an `await` go
/// through [_LiveDeps] — see there for why an `async*` body cannot touch `Ref`.

final class VideoEventsByIdsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<VideoEvent>>, List<String>> {
  VideoEventsByIdsFamily._()
    : super(
        retry: null,
        name: r'videoEventsByIdsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The videos a list names, for a discovered list that is not in local
  /// storage, as [_listVideos] reads them.
  ///
  /// The body is a plain function, and the reads it needs after an `await` go
  /// through [_LiveDeps] — see there for why an `async*` body cannot touch `Ref`.

  VideoEventsByIdsProvider call(List<String> videoIds) =>
      VideoEventsByIdsProvider._(argument: videoIds, from: this);

  @override
  String toString() => r'videoEventsByIdsProvider';
}

/// The videos of some of the items of a stored list, read from the relays
/// alone as [curatedListVideoEvents] reads a whole one: a private list's
/// decrypted contents must not reach Funnelcake as one request.
///
/// [videoEventsByIdsSettledProvider] tells when the read has finished, as it
/// does for [videoEventsByIds].

@ProviderFor(storedListVideoEventsByIds)
final storedListVideoEventsByIdsProvider = StoredListVideoEventsByIdsFamily._();

/// The videos of some of the items of a stored list, read from the relays
/// alone as [curatedListVideoEvents] reads a whole one: a private list's
/// decrypted contents must not reach Funnelcake as one request.
///
/// [videoEventsByIdsSettledProvider] tells when the read has finished, as it
/// does for [videoEventsByIds].

final class StoredListVideoEventsByIdsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VideoEvent>>,
          List<VideoEvent>,
          Stream<List<VideoEvent>>
        >
    with $FutureModifier<List<VideoEvent>>, $StreamProvider<List<VideoEvent>> {
  /// The videos of some of the items of a stored list, read from the relays
  /// alone as [curatedListVideoEvents] reads a whole one: a private list's
  /// decrypted contents must not reach Funnelcake as one request.
  ///
  /// [videoEventsByIdsSettledProvider] tells when the read has finished, as it
  /// does for [videoEventsByIds].
  StoredListVideoEventsByIdsProvider._({
    required StoredListVideoEventsByIdsFamily super.from,
    required List<String> super.argument,
  }) : super(
         retry: null,
         name: r'storedListVideoEventsByIdsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$storedListVideoEventsByIdsHash();

  @override
  String toString() {
    return r'storedListVideoEventsByIdsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<VideoEvent>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<VideoEvent>> create(Ref ref) {
    final argument = this.argument as List<String>;
    return storedListVideoEventsByIds(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is StoredListVideoEventsByIdsProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$storedListVideoEventsByIdsHash() =>
    r'fb3464e9d5f4ad00bac0024db35af1ba6dca1a14';

/// The videos of some of the items of a stored list, read from the relays
/// alone as [curatedListVideoEvents] reads a whole one: a private list's
/// decrypted contents must not reach Funnelcake as one request.
///
/// [videoEventsByIdsSettledProvider] tells when the read has finished, as it
/// does for [videoEventsByIds].

final class StoredListVideoEventsByIdsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<VideoEvent>>, List<String>> {
  StoredListVideoEventsByIdsFamily._()
    : super(
        retry: null,
        name: r'storedListVideoEventsByIdsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The videos of some of the items of a stored list, read from the relays
  /// alone as [curatedListVideoEvents] reads a whole one: a private list's
  /// decrypted contents must not reach Funnelcake as one request.
  ///
  /// [videoEventsByIdsSettledProvider] tells when the read has finished, as it
  /// does for [videoEventsByIds].

  StoredListVideoEventsByIdsProvider call(List<String> videoIds) =>
      StoredListVideoEventsByIdsProvider._(argument: videoIds, from: this);

  @override
  String toString() => r'storedListVideoEventsByIdsProvider';
}

/// Whether [videoEventsByIds] has finished reading these ids, so a video it
/// has not shown is not coming. The stream itself cannot tell: a read that
/// fails after a first paint keeps what is shown and surfaces no error.

@ProviderFor(VideoEventsByIdsSettled)
final videoEventsByIdsSettledProvider = VideoEventsByIdsSettledFamily._();

/// Whether [videoEventsByIds] has finished reading these ids, so a video it
/// has not shown is not coming. The stream itself cannot tell: a read that
/// fails after a first paint keeps what is shown and surfaces no error.
final class VideoEventsByIdsSettledProvider
    extends $NotifierProvider<VideoEventsByIdsSettled, bool> {
  /// Whether [videoEventsByIds] has finished reading these ids, so a video it
  /// has not shown is not coming. The stream itself cannot tell: a read that
  /// fails after a first paint keeps what is shown and surfaces no error.
  VideoEventsByIdsSettledProvider._({
    required VideoEventsByIdsSettledFamily super.from,
    required List<String> super.argument,
  }) : super(
         retry: null,
         name: r'videoEventsByIdsSettledProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$videoEventsByIdsSettledHash();

  @override
  String toString() {
    return r'videoEventsByIdsSettledProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  VideoEventsByIdsSettled create() => VideoEventsByIdsSettled();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is VideoEventsByIdsSettledProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$videoEventsByIdsSettledHash() =>
    r'd85f739747af45387ab484792f17df6c15ecc9e2';

/// Whether [videoEventsByIds] has finished reading these ids, so a video it
/// has not shown is not coming. The stream itself cannot tell: a read that
/// fails after a first paint keeps what is shown and surfaces no error.

final class VideoEventsByIdsSettledFamily extends $Family
    with
        $ClassFamilyOverride<
          VideoEventsByIdsSettled,
          bool,
          bool,
          bool,
          List<String>
        > {
  VideoEventsByIdsSettledFamily._()
    : super(
        retry: null,
        name: r'videoEventsByIdsSettledProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether [videoEventsByIds] has finished reading these ids, so a video it
  /// has not shown is not coming. The stream itself cannot tell: a read that
  /// fails after a first paint keeps what is shown and surfaces no error.

  VideoEventsByIdsSettledProvider call(List<String> videoIds) =>
      VideoEventsByIdsSettledProvider._(argument: videoIds, from: this);

  @override
  String toString() => r'videoEventsByIdsSettledProvider';
}

/// Whether [videoEventsByIds] has finished reading these ids, so a video it
/// has not shown is not coming. The stream itself cannot tell: a read that
/// fails after a first paint keeps what is shown and surfaces no error.

abstract class _$VideoEventsByIdsSettled extends $Notifier<bool> {
  late final _$args = ref.$arg as List<String>;
  List<String> get videoIds => _$args;

  bool build(List<String> videoIds);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
