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

/// [DmVoicePlaybackCubit] state: the one voice message it loads or plays.
class DmVoicePlaybackState extends Equatable {
  /// Creates a [DmVoicePlaybackState].
  const DmVoicePlaybackState({
    this.messageId,
    this.status = DmVoicePlaybackStatus.idle,
    this.position = Duration.zero,
    this.duration,
  });

  /// Id of the message this state is about, or `null` when none was played.
  final String? messageId;

  /// How far that message is on its way to being heard.
  final DmVoicePlaybackStatus status;

  /// Where in its audio playback is.
  final Duration position;

  /// How long its audio is, or `null` while that is unknown.
  final Duration? duration;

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
  /// about that message, and an idle one for any other.
  DmVoicePlaybackState forMessage(String id) =>
      id == messageId ? this : const DmVoicePlaybackState();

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
  );

  @override
  List<Object?> get props => [messageId, status, position, duration];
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

  /// Plays [message]'s audio, or pauses or resumes it when it is the one
  /// loaded. Whatever else played is stopped first.
  ///
  /// A message still loading, gone or unplayable is left as it is; one that
  /// failed is tried again.
  Future<void> toggle(DmMessage message) async {
    if (state.messageId == message.id) {
      switch (state.status) {
        case DmVoicePlaybackStatus.loading:
        case DmVoicePlaybackStatus.gone:
        case DmVoicePlaybackStatus.unplayable:
          return;
        case DmVoicePlaybackStatus.playing:
          return _guarded(() async => _player?.pause());
        case DmVoicePlaybackStatus.paused:
          unawaited(_play(message.id));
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
    final id = message.id;
    emitIfOpen(
      DmVoicePlaybackState(
        messageId: id,
        status: DmVoicePlaybackStatus.loading,
      ),
    );
    try {
      await _stopAndLetGo();
      final store = _resolveStore();
      if (store == null) {
        throw const DmVideoUnavailableException(
          'no account is signed in, or this is the web',
        );
      }
      final audio = await store.audioFor(message);
      // Another message was tapped, or the conversation closed, meanwhile.
      if (!_isLoading(id)) {
        store.releaseAudio(audio);
        return;
      }
      _held = (store: store, audio: audio);
      final duration = await _playerOrNew().load(audio.path);
      // Whatever replaced it let go of the file when it stopped the player.
      if (!_isLoading(id)) return;
      emitIfOpen(state.copyWith(duration: duration));
      unawaited(_play(id));
    } on DmVideoGoneException catch (error, stackTrace) {
      _refuse(id, DmVoicePlaybackStatus.gone, error, stackTrace);
    } on DmVideoUnavailableException catch (error, stackTrace) {
      _refuse(
        id,
        error.mayPass
            ? DmVoicePlaybackStatus.failed
            : DmVoicePlaybackStatus.unplayable,
        error,
        stackTrace,
      );
    } on LocalAudioUnplayableException catch (error, stackTrace) {
      _refuse(id, DmVoicePlaybackStatus.unplayable, error, stackTrace);
    } catch (error, stackTrace) {
      _refuse(id, DmVoicePlaybackStatus.failed, error, stackTrace);
    }
  }

  bool _isLoading(String id) =>
      !isClosed &&
      state.messageId == id &&
      state.status == DmVoicePlaybackStatus.loading;

  /// Starts or resumes the loaded audio. Completes once playback stops, so
  /// nothing waits for it.
  Future<void> _play(String id) async {
    try {
      await _player?.play();
    } catch (error, stackTrace) {
      _refuse(id, DmVoicePlaybackStatus.unplayable, error, stackTrace);
    }
  }

  /// Reports [error] and shows the message [id] names as [status], unless
  /// another message replaced it, and lets go of its audio.
  void _refuse(
    String id,
    DmVoicePlaybackStatus status,
    Object error,
    StackTrace stackTrace,
  ) {
    addError(error, stackTrace);
    if (isClosed || state.messageId != id) return;
    emitIfOpen(DmVoicePlaybackState(messageId: id, status: status));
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
      ..add(player.failureStream.listen((_) => _onPlaybackFailed()));
    return player;
  }

  void _onPlaying(bool playing) {
    final status = state.status;
    if (playing) {
      final starts = status == DmVoicePlaybackStatus.loading && _held != null;
      if (starts || status == DmVoicePlaybackStatus.paused) {
        emitIfOpen(state.copyWith(status: DmVoicePlaybackStatus.playing));
      }
    } else if (status == DmVoicePlaybackStatus.playing) {
      emitIfOpen(state.copyWith(status: DmVoicePlaybackStatus.paused));
    }
  }

  void _onPosition(Duration position) {
    if (state.isLoaded) emitIfOpen(state.copyWith(position: position));
  }

  /// Leaves audio that reached its end paused at its start, to play again.
  Future<void> _rewind() async {
    final id = state.messageId;
    if (!state.isLoaded) return;
    await _guarded(() async {
      await _player?.pause();
      await _player?.seek(Duration.zero);
    });
    if (state.messageId == id && state.isLoaded) {
      emitIfOpen(state.copyWith(position: Duration.zero));
    }
  }

  void _onPlaybackFailed() {
    final id = state.messageId;
    if (id == null || !state.isLoaded) return;
    _refuse(
      id,
      DmVoicePlaybackStatus.unplayable,
      const LocalAudioUnplayableException(),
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
