// ABOUTME: Plays one local audio file: load, play, pause and seek, with its
// ABOUTME: position, end and failures reported and no file name logged.

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Thrown when the platform cannot play a local audio file.
///
/// Carries no message: the platform's names the file, and a caller's file
/// name can be private.
class LocalAudioUnplayableException implements Exception {
  /// Creates a [LocalAudioUnplayableException].
  const LocalAudioUnplayableException();

  @override
  String toString() => 'LocalAudioUnplayableException';
}

/// A player for one local audio file at a time.
///
/// Wraps `just_audio`'s [AudioPlayer] so that consumers do not depend on its
/// types. It reads the file from its path, never from bytes in memory, which
/// `just_audio` serves through a local HTTP proxy, and logs nothing, as a
/// path can name what its caller keeps private.
class LocalAudioPlayer {
  /// Creates a [LocalAudioPlayer].
  ///
  /// An optional [audioPlayer] can be injected for testing within the
  /// `sound_service` package.
  // coverage:ignore-start
  LocalAudioPlayer({AudioPlayer? audioPlayer})
    : _audioPlayer = audioPlayer ?? AudioPlayer();
  // coverage:ignore-end

  final AudioPlayer _audioPlayer;

  /// How long the loaded audio is, or `null` while that is unknown.
  Duration? _duration;

  /// Counts load, play, pause and stop requests, so a play still releasing
  /// the player gives way to whatever came after it.
  int _requests = 0;

  /// Audio shorter than this can end inside Android's audio output buffer
  /// before playback starts; see [play].
  static const _outputBufferBound = Duration(seconds: 1);

  /// The position in the audio, as it plays.
  Stream<Duration> get positionStream => _audioPlayer.positionStream;

  /// Whether the audio plays, as that changes.
  Stream<bool> get playingStream => _audioPlayer.playingStream;

  /// Emits once the audio reaches its end without being stopped.
  Stream<void> get completionStream => _audioPlayer.playerStateStream
      .where((state) => state.processingState == ProcessingState.completed)
      .map((_) {});

  /// Emits when playback fails after the audio loaded, as on a file that
  /// breaks off partway.
  Stream<void> get failureStream => _audioPlayer.errorStream.map((_) {});

  /// Loads the audio file at [filePath], replacing what was loaded.
  ///
  /// Returns how long the audio is, or `null` when that is unknown or a
  /// later load replaced this one.
  ///
  /// Throws a [LocalAudioUnplayableException] when the platform cannot play
  /// the file.
  Future<Duration?> load(String filePath) async {
    ++_requests;
    _duration = null;
    try {
      return _duration = await _audioPlayer.setFilePath(filePath);
    } on PlayerInterruptedException {
      return null;
    } on PlayerException {
      throw const LocalAudioUnplayableException();
    }
  }

  /// Starts or resumes playback, and completes once it stops.
  ///
  /// On Android, audio short enough to end inside the output buffer is
  /// played by a player released first: media3 decodes while paused, so such
  /// audio reaches its output with its end before playback starts, and ends
  /// in silence. A released player is prepared again with the play request
  /// ahead of the audio. A pause, a stop or a load meanwhile wins.
  Future<void> play() async {
    final request = ++_requests;
    if (_holdsShortAudioPaused) {
      await _audioPlayer.stop();
      if (request != _requests) return;
    }
    await _audioPlayer.play();
  }

  bool get _holdsShortAudioPaused {
    final duration = _duration;
    return defaultTargetPlatform == TargetPlatform.android &&
        duration != null &&
        duration < _outputBufferBound &&
        !_audioPlayer.playing &&
        _audioPlayer.processingState != ProcessingState.idle;
  }

  /// Pauses playback, keeping the position.
  Future<void> pause() {
    ++_requests;
    return _audioPlayer.pause();
  }

  /// Moves to [position] in the audio.
  Future<void> seek(Duration position) => _audioPlayer.seek(position);

  /// Stops playback and lets go of the platform's decoder.
  Future<void> stop() {
    ++_requests;
    return _audioPlayer.stop();
  }

  /// Releases the player. It must not be used afterwards.
  Future<void> dispose() => _audioPlayer.dispose();
}
