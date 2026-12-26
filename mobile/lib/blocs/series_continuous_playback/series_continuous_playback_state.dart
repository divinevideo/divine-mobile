part of 'series_continuous_playback_cubit.dart';

/// How far a series is from playing as one video.
enum SeriesContinuousPlaybackStatus {
  /// The player does not hold the current episodes yet.
  loading,

  /// The player holds the episodes and stands at the one playing.
  ready,

  /// The episodes cannot play as one video, and play one at a time instead.
  failed,
}

/// A series playing as one video: which episode plays, what the player
/// holds, and whether it plays.
class SeriesContinuousPlaybackState extends Equatable {
  /// Creates a [SeriesContinuousPlaybackState].
  const SeriesContinuousPlaybackState({
    required this.episodes,
    required this.episodeIndex,
    required this.startingEpisode,
    required this.shownIds,
    this.status = SeriesContinuousPlaybackStatus.loading,
    this.loadedIds = const [],
    this.jumpTarget,
    this.pictureShown = false,
    this.exposed = false,
    this.pausedByViewer = false,
    this.playing,
    this.volume = 1,
    this.progress,
  });

  /// The state of a series opening at [startIndex] of [episodes].
  factory SeriesContinuousPlaybackState.initial({
    required List<VideoEvent> episodes,
    required int startIndex,
    double volume = 1,
  }) {
    final index = startIndex.clamp(0, episodes.length - 1);
    final episode = episodes[index];
    return SeriesContinuousPlaybackState(
      episodes: episodes,
      episodeIndex: index,
      startingEpisode: episode,
      shownIds: {episode.id},
      volume: volume,
    );
  }

  /// The series' episodes in its order.
  final List<VideoEvent> episodes;

  /// The episode playing, an index into [episodes].
  ///
  /// Follows its episode when the list changes, so it always names an episode
  /// of the current list, also while the player loads it.
  final int episodeIndex;

  /// The episode shown until the picture moves.
  final VideoEvent startingEpisode;

  /// The ids of the episodes shown since the player opened.
  ///
  /// Each keeps its viewing session while the series plays on and comes back
  /// to it, as one video left looping keeps its own: starting over is a loop
  /// of every episode, not a new view of it.
  final Set<String> shownIds;

  /// How far the series is from playing as one video.
  final SeriesContinuousPlaybackStatus status;

  /// The episode ids the player's clips hold, in their order.
  final List<String> loadedIds;

  /// The clip a jump goes to, until the player reports it: what the player
  /// reported before the jump must not move the episode playing back.
  final int? jumpTarget;

  /// Whether the picture of [startingEpisode] moves, so its thumbnail can
  /// make way for it.
  final bool pictureShown;

  /// Whether the player is on screen and uncovered.
  final bool exposed;

  /// Whether playback waits for the viewer: they paused it, or an
  /// explicit-Play host has had no Play since it loaded or was covered.
  final bool pausedByViewer;

  /// Whether the player was last told to play, or null when it was not told
  /// since it loaded the episodes.
  final bool? playing;

  /// The volume the player plays at.
  final double volume;

  /// How far into the episode playing playback is.
  final ({String videoId, double fraction})? progress;

  /// The episode playing.
  VideoEvent get currentEpisode => episodes[episodeIndex];

  /// Whether the player holds the episodes and stands at the one playing.
  bool get isReady => status == SeriesContinuousPlaybackStatus.ready;

  /// Whether the episodes play one at a time instead.
  bool get isFailed => status == SeriesContinuousPlaybackStatus.failed;

  /// Whether the player should play now.
  bool get shouldPlay => exposed && !pausedByViewer;

  /// Returns a copy with the given fields replaced.
  SeriesContinuousPlaybackState copyWith({
    List<VideoEvent>? episodes,
    int? episodeIndex,
    Set<String>? shownIds,
    SeriesContinuousPlaybackStatus? status,
    List<String>? loadedIds,
    int? Function()? jumpTarget,
    bool? pictureShown,
    bool? exposed,
    bool? pausedByViewer,
    bool? Function()? playing,
    double? volume,
    ({String videoId, double fraction})? progress,
  }) => SeriesContinuousPlaybackState(
    episodes: episodes ?? this.episodes,
    episodeIndex: episodeIndex ?? this.episodeIndex,
    startingEpisode: startingEpisode,
    shownIds: shownIds ?? this.shownIds,
    status: status ?? this.status,
    loadedIds: loadedIds ?? this.loadedIds,
    jumpTarget: jumpTarget != null ? jumpTarget() : this.jumpTarget,
    pictureShown: pictureShown ?? this.pictureShown,
    exposed: exposed ?? this.exposed,
    pausedByViewer: pausedByViewer ?? this.pausedByViewer,
    playing: playing != null ? playing() : this.playing,
    volume: volume ?? this.volume,
    progress: progress ?? this.progress,
  );

  @override
  List<Object?> get props => [
    episodes,
    episodeIndex,
    startingEpisode,
    shownIds,
    status,
    loadedIds,
    jumpTarget,
    pictureShown,
    exposed,
    pausedByViewer,
    playing,
    volume,
    progress,
  ];
}
