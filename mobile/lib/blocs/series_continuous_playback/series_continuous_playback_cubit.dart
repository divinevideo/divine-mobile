// ABOUTME: Plays a series as one video: every episode a clip of one player,
// ABOUTME: which episode shows, and when to play them one at a time instead.

import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:unified_logger/unified_logger.dart';

part 'series_continuous_playback_state.dart';

/// The clip an episode plays as, or null when it cannot play as one.
typedef SeriesEpisodeClip = VideoClip? Function(VideoEvent episode);

/// Plays a series' episodes as the clips of one looping [player].
///
/// Each clip ends where both its picture and its sound do, so an episode runs
/// into the next without a gap in the sound. The episode playing follows the
/// player, and stays the same one when the list of episodes changes.
///
/// The state turns [SeriesContinuousPlaybackStatus.failed] when the episodes
/// cannot play this way: an episode has no clip, the player fails, holds
/// fewer clips than there are episodes, or loading takes longer than
/// [loadTimeout]. A failure that is not the player's is a bug, and is
/// reported.
class SeriesContinuousPlaybackCubit extends Cubit<SeriesContinuousPlaybackState>
    with CloseGuardedEmit<SeriesContinuousPlaybackState> {
  /// Creates a [SeriesContinuousPlaybackCubit] for [episodes], opening at
  /// [startIndex]. It owns [player] and disposes it when it closes.
  SeriesContinuousPlaybackCubit({
    required this.player,
    required SeriesEpisodeClip clipFor,
    required List<VideoEvent> episodes,
    required int startIndex,
    double volume = 1,
    bool isHostForeground = true,
  }) : _clipFor = clipFor,
       _hostForeground = isHostForeground,
       super(
         SeriesContinuousPlaybackState.initial(
           episodes: episodes,
           startIndex: startIndex,
           volume: volume,
         ),
       );

  /// How long the episodes may take to load before they play one at a time.
  ///
  /// Android gives up on a load after as long, but iOS waits for the network
  /// to fail, which on a stalled connection takes much longer.
  static const loadTimeout = Duration(seconds: 10);

  /// The player the episodes play in.
  final DivineVideoPlayerController player;

  final SeriesEpisodeClip _clipFor;
  bool _hostForeground;
  Future<void>? _initializing;
  StreamSubscription<DivineVideoPlayerState>? _playerStates;
  StreamSubscription<bool>? _hostForegroundSubscription;

  /// Creates the player and loads the episodes into it.
  Future<void> start() async {
    final startEpoch = DivineVideoPlayerController.hostPlaybackEpoch;
    try {
      _initializing = player.initialize();
      await _initializing;
      if (isClosed) return;
      if (player.requiresExplicitPlayback) {
        if (!_hostForeground ||
            DivineVideoPlayerController.hostPlaybackEpoch != startEpoch) {
          emitIfOpen(state.copyWith(pausedByViewer: true));
        }
        // Sleep can leave the view exposed. Revoke Play synchronously so an
        // episode refresh cannot restart playback before the next frame.
        _hostForegroundSubscription = DivineVideoPlayerController
            .hostForegroundChanges
            .listen((foreground) {
              _hostForeground = foreground;
              if (foreground || isClosed || state.pausedByViewer) return;
              emitIfOpen(state.copyWith(pausedByViewer: true));
              _syncPlayback();
            });
      }
      _playerStates = player.stateStream.listen(_onPlayerState);
      await player.setVolume(state.volume);
      if (isClosed) return;
      await player.setLooping(looping: true);
    } on Object catch (error, stackTrace) {
      _fail(error, stackTrace);
      return;
    }
    await _loadClips();
  }

  /// Takes [episodes] as the series' episodes.
  ///
  /// Episodes resolve late, the creator adds or removes some, and the
  /// blocklist filters them: the episode playing stays the one shown, and one
  /// that left gives way to its neighbour. A load under way picks the new list
  /// up when it ends. The same episodes again change nothing.
  void episodesChanged(List<VideoEvent> episodes) {
    if (episodes.isEmpty || _sameEpisodes(state.episodes, episodes)) return;
    final playing = state.currentEpisode.id;
    final index = episodes.indexWhere((episode) => episode.id == playing);
    final shown = index >= 0
        ? index
        : state.episodeIndex.clamp(0, episodes.length - 1);
    emitIfOpen(
      state.copyWith(
        episodes: episodes,
        episodeIndex: shown,
        shownIds: _withShown(episodes[shown].id),
      ),
    );
    if (state.isReady) unawaited(_loadClips());
  }

  /// Plays while [exposed] and the viewer has not paused it.
  ///
  /// When [hostForeground] becomes `false` on a Mac host (window unfocused,
  /// hidden, or sleeping), playback pauses and stays paused on return until
  /// the viewer toggles Play or jumps to an episode. In-app occlusion while
  /// [hostForeground] remains `true` (e.g. a menu or sheet) resumes when
  /// [exposed] returns.
  void exposureChanged({required bool exposed, bool? hostForeground}) {
    final lostHostForeground = hostForeground == false;
    if (hostForeground != null) _hostForeground = hostForeground;
    final requireExplicitResume =
        player.requiresExplicitPlayback &&
        (lostHostForeground || (!_hostForeground && !exposed));
    if (exposed == state.exposed &&
        (!requireExplicitResume || state.pausedByViewer)) {
      return;
    }
    emitIfOpen(
      state.copyWith(
        exposed: exposed,
        pausedByViewer: requireExplicitResume ? true : null,
      ),
    );
    _syncPlayback();
  }

  /// Pauses or resumes, as the viewer asked.
  ///
  /// The player decides which: one that is not running resumes, also when
  /// something other than the viewer paused it. Ignored while the player is
  /// off screen.
  void togglePlayback() {
    if (!state.isReady || !state.exposed) return;
    final running = player.state.isPlaying || player.state.isBuffering;
    emitIfOpen(
      state.copyWith(
        pausedByViewer: running,
        // Asked again: the player may have stopped without being asked to.
        playing: () => null,
      ),
    );
    _syncPlayback();
  }

  /// Plays the episode at [index] from its start, as the viewer asked.
  void jumpTo(int index) {
    if (!state.isReady || index < 0 || index >= state.episodes.length) return;
    emitIfOpen(
      state.copyWith(
        pausedByViewer:
            !state.exposed &&
            (player.requiresExplicitPlayback || state.pausedByViewer),
        episodeIndex: index,
        shownIds: _withShown(state.episodes[index].id),
        jumpTarget: () => index,
      ),
    );
    // The player can still report the episode it left after the jump
    // returns: at the boundary iOS reports the end of the one before.
    unawaited(
      player.jumpToClip(index).catchError((Object error) {
        Log.warning(
          'Series jump to episode $index failed: $error',
          name: _logName,
          category: LogCategory.video,
        );
        if (state.jumpTarget == index) {
          emitIfOpen(state.copyWith(jumpTarget: () => null));
        }
      }),
    );
    _syncPlayback();
  }

  /// Plays at [volume].
  void setVolume(double volume) {
    emitIfOpen(state.copyWith(volume: volume));
    if (player.isInitialized) unawaited(player.setVolume(volume));
  }

  /// Loads every episode as a clip of the player and stands it at the start
  /// of the episode playing, again until the list stops changing under it.
  Future<void> _loadClips() async {
    try {
      while (!isClosed && !state.isFailed) {
        final episodes = state.episodes;
        final clips = [for (final episode in episodes) _clipFor(episode)];
        if (clips.contains(null)) {
          emitIfOpen(
            state.copyWith(status: SeriesContinuousPlaybackStatus.failed),
          );
          return;
        }
        final startIndex = state.episodeIndex;
        emitIfOpen(
          state.copyWith(
            status: SeriesContinuousPlaybackStatus.loading,
            playing: () => null,
            jumpTarget: () => startIndex > 0 ? startIndex : null,
          ),
        );
        await _load(clips.cast<VideoClip>(), startIndex).timeout(loadTimeout);
        // The player can fail while it loads: the host plays them one at a
        // time from then on.
        if (isClosed || state.isFailed) return;
        if (!_sameEpisodes(episodes, state.episodes)) continue;
        emitIfOpen(
          state.copyWith(
            status: SeriesContinuousPlaybackStatus.ready,
            loadedIds: [for (final episode in episodes) episode.id],
          ),
        );
        _syncPlayback();
        return;
      }
    } on Object catch (error, stackTrace) {
      _fail(error, stackTrace);
    }
  }

  /// Hands [clips] to the player and stands it at the clip [startIndex].
  Future<void> _load(List<VideoClip> clips, int startIndex) async {
    await player.setClips(clips);
    if (isClosed || state.isFailed || startIndex == 0) return;
    await player.jumpToClip(startIndex);
  }

  /// Plays the episodes one at a time after [error]: expected when the player
  /// fails or the load times out, and otherwise a bug, which is reported.
  void _fail(Object error, StackTrace stackTrace) {
    // Closed during the load: nothing is left to fall back from, and the
    // disposed player's errors are not bugs. Failed already: the load that
    // still ends has nothing more to say.
    if (isClosed || state.isFailed) return;
    final expected = error is PlatformException || error is TimeoutException;
    addError(
      expected
          ? error
          : Reportable(error, context: 'SeriesContinuousPlaybackCubit.load'),
      stackTrace,
    );
    emitIfOpen(state.copyWith(status: SeriesContinuousPlaybackStatus.failed));
  }

  void _onPlayerState(DivineVideoPlayerState playerState) {
    if (isClosed || state.isFailed) return;
    if (playerState.hasError) {
      Log.warning(
        'Series stopped playing as one video: ${playerState.errorMessage}',
        name: _logName,
        category: LogCategory.video,
      );
      emitIfOpen(state.copyWith(status: SeriesContinuousPlaybackStatus.failed));
      return;
    }
    if (!state.isReady) return;
    // A player that holds fewer clips than there are episodes left some out:
    // the web player plays only the first, and iOS skips a clip it cannot
    // use, which would put every later episode's overlay on the wrong one.
    final clipCount = playerState.clipCount;
    if (clipCount > 0 && clipCount < state.loadedIds.length) {
      Log.warning(
        'Series stopped playing as one video: the player holds $clipCount '
        'of ${state.loadedIds.length} episodes',
        name: _logName,
        category: LogCategory.video,
      );
      emitIfOpen(state.copyWith(status: SeriesContinuousPlaybackStatus.failed));
      return;
    }
    final clip = playerState.currentClipIndex;
    if (clip < 0 || clip >= state.loadedIds.length) return;
    final jumpTarget = state.jumpTarget;
    if (jumpTarget != null && clip != jumpTarget) return;
    final id = state.loadedIds[clip];
    final index = state.episodes.indexWhere((episode) => episode.id == id);
    emitIfOpen(
      state.copyWith(
        jumpTarget: () => null,
        progress: _progressOf(id, playerState),
        episodeIndex: index >= 0 ? index : null,
        shownIds: index >= 0 ? _withShown(id) : null,
        pictureShown: index >= 0
            ? state.pictureShown ||
                  (playerState.isPictureAdvancing &&
                      playerState.isFirstFrameRendered)
            : null,
      ),
    );
  }

  /// How far into episode [videoId] [playerState] is, or null when the
  /// player does not say.
  static ({String videoId, double fraction})? _progressOf(
    String videoId,
    DivineVideoPlayerState playerState,
  ) {
    final position = playerState.clipPosition;
    final duration = playerState.clipDuration;
    if (position == null || duration == null) return null;
    if (duration <= Duration.zero) return null;
    return (
      videoId: videoId,
      fraction: (position.inMicroseconds / duration.inMicroseconds).clamp(
        0.0,
        1.0,
      ),
    );
  }

  /// Plays while the player is on screen and the viewer has not paused it.
  void _syncPlayback() {
    if (!state.isReady || !player.isInitialized) return;
    final shouldPlay = state.shouldPlay;
    if (shouldPlay == state.playing) return;
    emitIfOpen(state.copyWith(playing: () => shouldPlay));
    unawaited(shouldPlay ? player.play() : player.pause());
  }

  /// The shown ids with [id], the same set when it was shown already.
  Set<String> _withShown(String id) =>
      state.shownIds.contains(id) ? state.shownIds : {...state.shownIds, id};

  static bool _sameEpisodes(List<VideoEvent> a, List<VideoEvent> b) =>
      identical(a, b) ||
      (a.length == b.length &&
          [for (var i = 0; i < a.length; i++) a[i].id == b[i].id].every(
            (same) => same,
          ));

  static const _logName = 'SeriesContinuousPlaybackCubit';

  @override
  Future<void> close() async {
    // Closed first, so a load the disposal breaks is not taken for a bug.
    final closing = super.close();
    await _hostForegroundSubscription?.cancel();
    await _playerStates?.cancel();
    try {
      await _initializing;
    } on Object {
      // A failed creation still needs the player's own cleanup.
    }
    await player.dispose();
    await closing;
  }
}
