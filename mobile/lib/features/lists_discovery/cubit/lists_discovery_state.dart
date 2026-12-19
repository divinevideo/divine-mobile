// ABOUTME: State for the Explore Lists discovery gallery: two independent
// ABOUTME: sources (video lists and people lists), each paged on its own.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

/// Load status of one discovery source's first page.
enum ListsDiscoveryColumnStatus { initial, loading, success, failure }

/// Status of loading the next page of a discovery source.
enum ListsDiscoveryMoreStatus {
  /// No next page is being loaded.
  idle,

  /// The next page is being requested.
  loading,

  /// Several pages added no cards. Paging waits for an explicit continuation.
  paused,

  /// The last request for the next page failed. Paging waits for a retry.
  failure,
}

/// State of the discovery gallery.
///
/// The sources are independent by design: video lists arrive as a stream
/// that fills in step by step while people lists come from a one-shot query,
/// and either can fail or stay empty without affecting the other. Each pages
/// on with the cursor its last page returned.
class ListsDiscoveryState extends Equatable {
  const ListsDiscoveryState({
    this.videoStatus = ListsDiscoveryColumnStatus.initial,
    this.peopleStatus = ListsDiscoveryColumnStatus.initial,
    this.videoLists = const [],
    this.peopleLists = const [],
    this.videoListsAwaitingThumbnails = const {},
    this.videoNextCursor,
    this.peopleNextCursor,
    this.videoMoreStatus = ListsDiscoveryMoreStatus.idle,
    this.peopleMoreStatus = ListsDiscoveryMoreStatus.idle,
    this.videoLoadGeneration = 0,
    this.peopleLoadGeneration = 0,
    this.videoInitializationFailed = false,
  });

  final ListsDiscoveryColumnStatus videoStatus;
  final ListsDiscoveryColumnStatus peopleStatus;

  /// Discovered kind-30005 video lists, page after page in the order the
  /// source returns them. A list from FunnelCake's index starts as a summary
  /// without its videos (see [CuratedListSearchResult.isComplete]).
  final List<CuratedListSearchResult> videoLists;

  /// Discovered kind-30000 people lists, page after page in the order the
  /// source returns them.
  final List<PeopleListSearchResult> peopleLists;

  /// The `authorScopedId`s of the [videoLists] still waiting on their
  /// thumbnails: their page's discovery stream has not ended, so their cards
  /// can shimmer their empty fan slots.
  final Set<String> videoListsAwaitingThumbnails;

  /// The cursor of the next page of video lists, or null when there is none.
  final String? videoNextCursor;

  /// The cursor of the next page of people lists, or null when there is none.
  final String? peopleNextCursor;

  /// Loading of the next page of video lists.
  final ListsDiscoveryMoreStatus videoMoreStatus;

  /// Loading of the next page of people lists.
  final ListsDiscoveryMoreStatus peopleMoreStatus;

  /// Identifies the video-list load whose pages may update this state.
  final int videoLoadGeneration;

  /// Identifies the people-list load whose pages may update this state.
  final int peopleLoadGeneration;

  /// Saved video-list recovery must succeed before video discovery can run.
  final bool videoInitializationFailed;

  /// Whether another page of video lists can be loaded.
  bool get hasMoreVideoLists => videoNextCursor != null;

  /// Whether another page of people lists can be loaded.
  bool get hasMorePeopleLists => peopleNextCursor != null;

  ListsDiscoveryState copyWith({
    ListsDiscoveryColumnStatus? videoStatus,
    ListsDiscoveryColumnStatus? peopleStatus,
    List<CuratedListSearchResult>? videoLists,
    List<PeopleListSearchResult>? peopleLists,
    Set<String>? videoListsAwaitingThumbnails,
    String? Function()? videoNextCursor,
    String? Function()? peopleNextCursor,
    ListsDiscoveryMoreStatus? videoMoreStatus,
    ListsDiscoveryMoreStatus? peopleMoreStatus,
    int? videoLoadGeneration,
    int? peopleLoadGeneration,
    bool? videoInitializationFailed,
  }) {
    return ListsDiscoveryState(
      videoStatus: videoStatus ?? this.videoStatus,
      peopleStatus: peopleStatus ?? this.peopleStatus,
      videoLists: videoLists ?? this.videoLists,
      peopleLists: peopleLists ?? this.peopleLists,
      videoListsAwaitingThumbnails:
          videoListsAwaitingThumbnails ?? this.videoListsAwaitingThumbnails,
      videoNextCursor: videoNextCursor != null
          ? videoNextCursor()
          : this.videoNextCursor,
      peopleNextCursor: peopleNextCursor != null
          ? peopleNextCursor()
          : this.peopleNextCursor,
      videoMoreStatus: videoMoreStatus ?? this.videoMoreStatus,
      peopleMoreStatus: peopleMoreStatus ?? this.peopleMoreStatus,
      videoLoadGeneration: videoLoadGeneration ?? this.videoLoadGeneration,
      peopleLoadGeneration: peopleLoadGeneration ?? this.peopleLoadGeneration,
      videoInitializationFailed:
          videoInitializationFailed ?? this.videoInitializationFailed,
    );
  }

  @override
  List<Object?> get props => [
    videoStatus,
    peopleStatus,
    videoLists,
    peopleLists,
    videoListsAwaitingThumbnails,
    videoNextCursor,
    peopleNextCursor,
    videoMoreStatus,
    peopleMoreStatus,
    videoLoadGeneration,
    peopleLoadGeneration,
    videoInitializationFailed,
  ];
}
