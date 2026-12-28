part of 'series_episode_strip_cubit.dart';

/// Where the viewer is with one episode in the strip.
enum SeriesEpisodeProgress {
  /// Watched before.
  watched,

  /// Playing now.
  playing,

  /// Not watched yet.
  unwatched,
}

/// One episode's place in a series' episode strip.
class SeriesEpisodeSlot extends Equatable {
  /// Creates a [SeriesEpisodeSlot].
  const SeriesEpisodeSlot({
    required this.number,
    required this.progress,
    this.video,
    this.playerIndex,
    this.isNew = false,
  });

  /// The episode's number in the series, counting from 1.
  final int number;

  /// The episode, or null while it has not loaded or cannot play.
  final VideoEvent? video;

  /// The episode's page in the player, or null when the player does not
  /// have it.
  final int? playerIndex;

  /// Whether the episode is watched, playing or not watched yet.
  final SeriesEpisodeProgress progress;

  /// Whether the episode came out after the viewer's last visit to the
  /// series.
  final bool isNew;

  @override
  List<Object?> get props => [number, video, playerIndex, progress, isNew];
}

/// The episodes of a series as its strip shows them.
class SeriesEpisodeStripState extends Equatable {
  /// Creates a [SeriesEpisodeStripState].
  const SeriesEpisodeStripState({
    this.slots = const [],
    this.seenWhenOpened = const {},
    this.watchedInSession = const {},
    this.startNudgeEpisode,
    this.startNudgeDecided = false,
    this.landingEpisode,
  });

  /// One slot per episode, in the series' order.
  final List<SeriesEpisodeSlot> slots;

  /// When each episode loaded so far had last been watched, as it stood when
  /// it first reached the strip: null for one never watched. Fixed per
  /// episode, so watching one now does not change what counts as new.
  final Map<String, DateTime?> seenWhenOpened;

  /// Video ids of episodes that have played during this viewing of the strip.
  ///
  /// The strip updates when the player advances, before the outgoing episode's
  /// metrics tracker flushes to watch history; keeping them here marks the
  /// previous episode watched immediately instead of one advance later.
  final Set<String> watchedInSession;

  /// The episode the viewer landed on, while the strip offers to start the
  /// series from the first one instead; null when it does not.
  final int? startNudgeEpisode;

  /// Whether the offer to start from the first episode was decided, so it
  /// comes at most once per opening.
  final bool startNudgeDecided;

  /// The number of the episode the series opened on, once one played; the
  /// offer to start from the first episode is only made there.
  final int? landingEpisode;

  /// The index in [slots] of the episode playing, or null when none is.
  int? get currentSlotIndex {
    final index = slots.indexWhere(
      (slot) => slot.progress == SeriesEpisodeProgress.playing,
    );
    return index < 0 ? null : index;
  }

  @override
  List<Object?> get props => [
    slots,
    seenWhenOpened,
    watchedInSession,
    startNudgeEpisode,
    startNudgeDecided,
    landingEpisode,
  ];
}
