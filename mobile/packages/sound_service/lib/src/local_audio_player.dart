// ABOUTME: Plays one local audio file: load, play, pause and seek, with its
// ABOUTME: position, end and failures reported and no file name logged.

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

/// Thrown when the platform cannot play a local audio file.
///
/// Carries no message: the platform's names the file, and a caller's file
/// name can be private. It keeps the platform's [code], which names none.
class LocalAudioUnplayableException implements Exception {
  /// Creates a [LocalAudioUnplayableException].
  const LocalAudioUnplayableException([this.code]);

  /// The platform's number for the failure, when it gave one. On iOS and
  /// macOS it is the system's own error code. On Android it mostly says
  /// only where the failure was: 0 in reading the file, 1 in decoding or
  /// output, 2 elsewhere.
  final int? code;

  /// Whether a second attempt may succeed. Most codes only identify the
  /// layer that failed, and the audio service can fail temporarily on load.
  bool get mayPass => switch (code) {
    // AVErrorFileFormatNotRecognized and AVErrorDecoderNotFound.
    -11828 || -11833 => false,
    _ => true,
  };

  @override
  String toString() => code == null
      ? 'LocalAudioUnplayableException'
      : 'LocalAudioUnplayableException($code)';
}

/// Thrown when the system will not let audio start now, as it can during a
/// phone call. Playing may work the next time it is asked.
class LocalAudioStartRefusedException implements Exception {
  /// Creates a [LocalAudioStartRefusedException].
  const LocalAudioStartRefusedException();

  @override
  String toString() => 'LocalAudioStartRefusedException';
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
  /// An optional [audioPlayer], and what asks the system to let audio
  /// start in place of the shared audio session, can be injected for
  /// testing within the `sound_service` package.
  // coverage:ignore-start
  LocalAudioPlayer({
    AudioPlayer? audioPlayer,
    Future<bool> Function()? activateAudioSession,
  }) : _audioPlayer =
           audioPlayer ?? AudioPlayer(handleAudioSessionActivation: false),
       _activateAudioSession =
           activateAudioSession ?? _activateSharedAudioSession;

  static Future<bool> _activateSharedAudioSession() async =>
      (await AudioSession.instance).setActive(true);
  // coverage:ignore-end

  final AudioPlayer _audioPlayer;

  /// Asks the system to let audio start, and says whether it will.
  final Future<bool> Function() _activateAudioSession;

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

  /// Emits once each time the audio reaches its end without being stopped,
  /// though the player reports the end again when it is paused there.
  Stream<void> get completionStream => _audioPlayer.playerStateStream
      .map((state) => state.processingState == ProcessingState.completed)
      .distinct()
      .where((completed) => completed)
      .map((_) {});

  /// Emits the platform's number for the failure when playback fails after
  /// the audio loaded, as on a file that breaks off partway.
  Stream<int> get failureStream =>
      _audioPlayer.errorStream.map((error) => error.code);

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
      return _duration = await _callPlayer(
        () => _audioPlayer.setFilePath(filePath),
      );
    } on PlayerInterruptedException {
      return null;
    }
  }

  /// Starts or resumes playback, and completes once it stops.
  ///
  /// This player activates the audio session itself so it can report a
  /// refusal. Automatic activation in `just_audio` leaves its play future
  /// pending when the system refuses.
  ///
  /// On Android, audio short enough to end inside the output buffer is
  /// played by a player released first: media3 decodes while paused, so such
  /// audio reaches its output with its end before playback starts, and ends
  /// in silence. A released player is prepared again with the play request
  /// ahead of the audio. A pause, a stop or a load meanwhile wins.
  ///
  /// Throws a [LocalAudioStartRefusedException] when the system will not
  /// let audio start, and whatever the system throws when it is asked.
  Future<void> play() async {
    final request = ++_requests;
    final bool active;
    try {
      active = await _activateAudioSession();
    } on Object {
      if (request != _requests) return;
      rethrow;
    }
    if (request != _requests) return;
    if (!active) {
      throw const LocalAudioStartRefusedException();
    }
    if (_holdsShortAudioPaused) {
      await _callPlayer(_audioPlayer.stop);
      if (request != _requests) return;
    }
    await _callPlayer(_audioPlayer.play);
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
    return _callPlayer(_audioPlayer.pause);
  }

  /// Moves to [position] in the audio.
  Future<void> seek(Duration position) =>
      _callPlayer(() => _audioPlayer.seek(position));

  /// Stops playback and lets go of the platform's decoder.
  Future<void> stop() {
    ++_requests;
    return _callPlayer(_audioPlayer.stop);
  }

  /// Releases the player. It must not be used afterwards.
  Future<void> dispose() {
    ++_requests;
    return _callPlayer(_audioPlayer.dispose);
  }

  // Native method failures can include the source path in the message or
  // details. Keep only the numeric error code before handing them to callers.
  static Future<T> _callPlayer<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlayerException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        LocalAudioUnplayableException(error.code),
        stackTrace,
      );
    } on PlatformException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        LocalAudioUnplayableException(int.tryParse(error.code)),
        stackTrace,
      );
    }
  }
}
