// ABOUTME: Cubit that plays the voice messages of one conversation, one at a
// ABOUTME: time, from the decrypted file the account's store keeps.

import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_store.dart';
import 'package:sound_service/sound_service.dart';

/// How far a voice message is on its way to being heard.
enum DmVoicePlaybackStatus {
  /// Nothing was asked of the message: nothing was downloaded or decoded.
  idle,

  /// Getting its kept audio, downloading and decrypting it the first time.
  loading,

  /// Its audio plays.
  playing,

  /// Its audio is loaded and does not play.
  paused,

  /// Its audio could not be fetched or stored this time; another try may
  /// work. The cause is reported through `addError`.
  failed,

  /// It was retracted, or removed with its conversation.
  gone,

  /// Its audio was refused before any decoder saw it, or this device cannot
  /// play it. Another try would end the same way. The cause is reported
  /// through `addError`.
  unplayable,
}

/// [DmVoicePlaybackCubit] state: the one voice message it loads or plays,
/// and the ones it found will never play.
class DmVoicePlaybackState extends Equatable {
  /// Creates a [DmVoicePlaybackState].
  const DmVoicePlaybackState({
    this.messageId,
    this.status = DmVoicePlaybackStatus.idle,
    this.position = Duration.zero,
    this.duration,
    this.refused = const {},
  });

  /// Id of the message this state is about, or `null` when none was played.
  final String? messageId;

  /// How far that message is on its way to being heard.
  final DmVoicePlaybackStatus status;

  /// Where in its audio playback is.
  final Duration position;

  /// How long its audio is, or `null` while that is unknown.
  final Duration? duration;

  /// The messages found [DmVoicePlaybackStatus.gone] or
  /// [DmVoicePlaybackStatus.unplayable], by id. Trying one again would end
  /// the same way, so it stays as it was found while others are played.
  final Map<String, DmVoicePlaybackStatus> refused;

  /// Whether the audio is in the player, playing or paused.
  bool get isLoaded =>
      status == DmVoicePlaybackStatus.playing ||
      status == DmVoicePlaybackStatus.paused;

  /// How far through the audio playback is, from 0 to 1, and 0 while its
  /// length is unknown.
  double get progress {
    final length = duration;
    if (length == null || length <= Duration.zero) return 0;
    return (position.inMicroseconds / length.inMicroseconds).clamp(0, 1);
  }

  /// What the bubble of the message [id] names shows: this state when it is
  /// about that message, how the message was refused when it was, and an
  /// idle state for any other.
  DmVoicePlaybackState forMessage(String id) {
    if (id == messageId) return this;
    final refusedAs = refused[id];
    return refusedAs == null
        ? const DmVoicePlaybackState()
        : DmVoicePlaybackState(messageId: id, status: refusedAs);
  }

  /// This state with the given fields replaced.
  DmVoicePlaybackState copyWith({
    DmVoicePlaybackStatus? status,
    Duration? position,
    Duration? duration,
  }) => DmVoicePlaybackState(
    messageId: messageId,
    status: status ?? this.status,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    refused: refused,
  );

  @override
  List<Object?> get props => [messageId, status, position, duration, refused];
}

/// Plays the voice messages of one conversation, one at a time.
///
/// Nothing is downloaded or decoded until [toggle] is called for a message.
/// Its audio then comes from the account's [DmVideoStore], which downloads,
/// verifies and decrypts it the first time and keeps it after that, and is
/// played from that file. The cubit holds the file while it is loaded and
/// lets go once another message is played or it closes, so the store can
/// then delete it for its age.
class DmVoicePlaybackCubit extends Cubit<DmVoicePlaybackState>
    with CloseGuardedEmit<DmVoicePlaybackState> {
  /// Creates a [DmVoicePlaybackCubit].
  ///
  /// [resolveStore] is asked when a message is played, so playback uses the
  /// store of the account signed in then; it answers null when no account
  /// is, and on the web. [createPlayer] is called for the first message
  /// played: a conversation without voice messages creates no player.
  DmVoicePlaybackCubit({
    required DmVideoStoreResolver resolveStore,
    required LocalAudioPlayer Function() createPlayer,
  }) : _resolveStore = resolveStore,
       _createPlayer = createPlayer,
       super(const DmVoicePlaybackState());

  final DmVideoStoreResolver _resolveStore;
  final LocalAudioPlayer Function() _createPlayer;

  /// The platform player and what listens to it: resources, not UI state.
  LocalAudioPlayer? _player;
  final List<StreamSubscription<void>> _subscriptions = [];

  /// The kept audio in the player: a store hold to let go of, not UI state.
  ({DmVideoStore store, File audio})? _held;

  /// Counts the times a message was started. What a download or a load
  /// brings back is used only while its own start is still the latest: the
  /// same message can be started twice, so its id cannot tell them apart.
  int _attempt = 0;

  // A seek made while completion is pausing the player takes precedence
  // over rewinding to the start of the same message.
  int _seekRevision = 0;

  /// Set as closing begins, which is before `isClosed` turns true: closing
  /// waits for the player, and nothing may start meanwhile.
  bool _closing = false;

  /// Plays [message]'s audio, or pauses or resumes it when it is the one
  /// loaded. Whatever else played is stopped first.
  ///
  /// A message still loading is left to load, and one found gone or
  /// unplayable is left as it is; one that failed is tried again.
  Future<void> toggle(DmMessage message) async {
    if (_closing || state.refused.containsKey(message.id)) return;
    if (state.messageId == message.id) {
      switch (state.status) {
        case DmVoicePlaybackStatus.loading:
        case DmVoicePlaybackStatus.gone:
        case DmVoicePlaybackStatus.unplayable:
          return;
        case DmVoicePlaybackStatus.playing:
          return _guarded(() async => _player?.pause());
        case DmVoicePlaybackStatus.paused:
          unawaited(_play(_attempt));
          return;
        case DmVoicePlaybackStatus.idle:
        case DmVoicePlaybackStatus.failed:
          break;
      }
    }
    await _start(message);
  }

  /// Moves playback of the message [messageId] names to [position], kept
  /// within its audio. Ignored unless that message is the one loaded.
  Future<void> seek(String messageId, Duration position) async {
    if (state.messageId != messageId || !state.isLoaded) return;
    _seekRevision++;
    final end = state.duration;
    final target = position < Duration.zero
        ? Duration.zero
        : end != null && position > end
        ? end
        : position;
    emitIfOpen(state.copyWith(position: target));
    await _guarded(() async => _player?.seek(target));
  }

  Future<void> _start(DmMessage message) async {
    final attempt = ++_attempt;
    final id = message.id;
    // Asked before anything is awaited: what answers is the screen's, and
    // the screen can be gone by the time the player has stopped.
    final store = _resolveStore();
    emitIfOpen(
      DmVoicePlaybackState(
        messageId: id,
        status: DmVoicePlaybackStatus.loading,
        refused: state.refused,
      ),
    );
    try {
      await _stopAndLetGo();
      if (!_isLatest(attempt)) return;
      if (store == null) {
        throw const DmVideoUnavailableException(
          'no account is signed in, or this is the web',
        );
      }
      final audio = await store.audioFor(message);
      // Another start replaced this one, or the conversation is closing.
      if (!_isLatest(attempt)) {
        store.releaseAudio(audio);
        return;
      }
      _held = (store: store, audio: audio);
      final duration = await _playerOrNew().load(audio.path);
      // Whatever replaced it let go of the file when it stopped the player.
      if (!_isLatest(attempt)) return;
      emitIfOpen(
        state.copyWith(
          status: DmVoicePlaybackStatus.paused,
          duration: duration,
        ),
      );
      unawaited(_play(attempt));
    } on DmVideoGoneException catch (error, stackTrace) {
      _refuse(attempt, id, DmVoicePlaybackStatus.gone, error, stackTrace);
    } on DmVideoUnavailableException catch (error, stackTrace) {
      _refuse(
        attempt,
        id,
        error.mayPass
            ? DmVoicePlaybackStatus.failed
            : DmVoicePlaybackStatus.unplayable,
        error,
        stackTrace,
      );
    } on LocalAudioUnplayableException catch (error, stackTrace) {
      _refuse(
        attempt,
        id,
        error.mayPass
            ? DmVoicePlaybackStatus.failed
            : DmVoicePlaybackStatus.unplayable,
        error,
        stackTrace,
      );
    } catch (error, stackTrace) {
      _refuse(attempt, id, DmVoicePlaybackStatus.failed, error, stackTrace);
    }
  }

  bool _isLatest(int attempt) => !_closing && !isClosed && attempt == _attempt;

  /// Starts or resumes the loaded audio. Completes once playback stops, so
  /// nothing waits for it.
  ///
  /// A player that will not start is shown as failed, not as unplayable: the
  /// system can refuse it for now, as during a phone call.
  Future<void> _play(int attempt) async {
    try {
      await _player?.play();
    } catch (error, stackTrace) {
      final id = state.messageId;
      if (id == null) return;
      _refuse(attempt, id, DmVoicePlaybackStatus.failed, error, stackTrace);
    }
  }

  /// Reports [error] and, while [attempt] is still the latest, shows the
  /// message [id] names as [status] and lets go of its audio. What an older
  /// attempt brings back is reported and changes nothing on screen.
  void _refuse(
    int attempt,
    String id,
    DmVoicePlaybackStatus status,
    Object error,
    StackTrace stackTrace,
  ) {
    addError(error, stackTrace);
    if (!_isLatest(attempt)) return;
    final isForGood =
        status == DmVoicePlaybackStatus.gone ||
        status == DmVoicePlaybackStatus.unplayable;
    emitIfOpen(
      DmVoicePlaybackState(
        messageId: id,
        status: status,
        refused: isForGood ? {...state.refused, id: status} : state.refused,
      ),
    );
    unawaited(_guarded(_stopAndLetGo));
  }

  LocalAudioPlayer _playerOrNew() {
    final existing = _player;
    if (existing != null) return existing;
    final player = _player = _createPlayer();
    _subscriptions
      ..add(player.playingStream.listen(_onPlaying))
      ..add(player.positionStream.listen(_onPosition))
      ..add(player.completionStream.listen((_) => unawaited(_rewind())))
      ..add(player.failureStream.listen(_onPlaybackFailed));
    return player;
  }

  void _onPlaying(bool playing) {
    final status = state.status;
    if (playing && status == DmVoicePlaybackStatus.paused) {
      emitIfOpen(state.copyWith(status: DmVoicePlaybackStatus.playing));
    } else if (!playing && status == DmVoicePlaybackStatus.playing) {
      emitIfOpen(state.copyWith(status: DmVoicePlaybackStatus.paused));
    }
  }

  void _onPosition(Duration position) {
    if (state.isLoaded) emitIfOpen(state.copyWith(position: position));
  }

  /// Leaves audio that reached its end paused at its start, to play again.
  Future<void> _rewind() async {
    final attempt = _attempt;
    if (!state.isLoaded) return;
    final seekRevision = _seekRevision;
    bool isCurrent() =>
        _isLatest(attempt) && _seekRevision == seekRevision && state.isLoaded;
    await _guarded(() async {
      await _player?.pause();
      if (!isCurrent()) return;
      await _player?.seek(Duration.zero);
    });
    if (isCurrent()) {
      emitIfOpen(state.copyWith(position: Duration.zero));
    }
  }

  /// Shows a failure the platform reports while the audio plays as failed,
  /// not as unplayable for good: it can pass, as when the system's audio
  /// services restart, and trying again plays the kept file without a
  /// download.
  void _onPlaybackFailed(int code) {
    final id = state.messageId;
    if (id == null || !state.isLoaded) return;
    _refuse(
      _attempt,
      id,
      DmVoicePlaybackStatus.failed,
      LocalAudioUnplayableException(code),
      StackTrace.current,
    );
  }

  /// Stops the player and lets go of the file it played.
  Future<void> _stopAndLetGo() async {
    final held = _held;
    _held = null;
    try {
      await _player?.stop();
    } finally {
      held?.store.releaseAudio(held.audio);
    }
  }

  /// Runs [action], reporting what it throws rather than throwing: a player
  /// that fails to pause or seek leaves nothing for a caller to do.
  Future<void> _guarded(Future<void> Function() action) async {
    try {
      await action();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

  @override
  Future<void> close() async {
    if (_closing) return super.close();
    // First, so nothing a download or a load brings back while the player
    // is stopped below is taken up.
    _closing = true;
    _attempt++;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    await _guarded(_stopAndLetGo);
    final player = _player;
    _player = null;
    if (player != null) await _guarded(player.dispose);
    return super.close();
  }
}
