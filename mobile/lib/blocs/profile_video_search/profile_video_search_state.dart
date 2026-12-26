// ABOUTME: State for the ProfileVideoSearchBloc
// ABOUTME: The profile's videos, how far they have loaded, and what matches

part of 'profile_video_search_bloc.dart';

/// How far the profile's videos have loaded.
enum ProfileVideoSearchStatus {
  /// More videos can still arrive, and matches with them.
  loading,

  /// Every video of the profile is searched.
  success,

  /// Loading stopped early; the videos read until then are searched.
  failure,
}

/// State class for the ProfileVideoSearchBloc.
final class ProfileVideoSearchState extends Equatable {
  const ProfileVideoSearchState({
    this.status = ProfileVideoSearchStatus.loading,
    this.query = '',
    this.results = const [],
    this.entries = const [],
  });

  /// How far the profile's videos have loaded.
  final ProfileVideoSearchStatus status;

  /// The query [results] answer, or empty while nothing is searched for.
  final String query;

  /// The videos [query] finds among [entries], best match first.
  final List<VideoEvent> results;

  /// The profile's videos loaded so far, newest first, as they are searched.
  final List<LocalSearchEntry<VideoEvent>> entries;

  /// Whether a query is being searched for.
  bool get isActive => query.isNotEmpty;

  /// Whether every video was searched and none matches [query].
  bool get hasNoMatches =>
      isActive && status == ProfileVideoSearchStatus.success && results.isEmpty;

  /// Creates a copy with updated values.
  ProfileVideoSearchState copyWith({
    ProfileVideoSearchStatus? status,
    String? query,
    List<VideoEvent>? results,
    List<LocalSearchEntry<VideoEvent>>? entries,
  }) => ProfileVideoSearchState(
    status: status ?? this.status,
    query: query ?? this.query,
    results: results ?? this.results,
    entries: entries ?? this.entries,
  );

  @override
  List<Object> get props => [
    status,
    query,
    results,
    entries,
    // VideoEvent == compares event ids only. Progressive API pages can
    // hydrate archive and proof verdicts for IDs already emitted from local
    // storage, including before a query is typed.
    [
      for (final entry in entries)
        (
          verified: entry.item.isVerifiedArchive,
          verificationUnknown: entry.item.isArchiveVerificationUnknown,
          audioReuse: entry.item.archiveAudioReuseEnabled,
          proof: entry.item.proofSummary,
        ),
    ],
  ];
}
