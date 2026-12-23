// ABOUTME: Wrapper around just_audio for clipped audio playback.
// ABOUTME: Encapsulates AudioPlayer, ClippingAudioSource, and player state
// ABOUTME: so consumers never depend on just_audio types directly.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:sound_service/src/audio_source_config.dart';
import 'package:sound_service/src/remote_audio_cache.dart';
import 'package:unified_logger/unified_logger.dart';

/// A player that plays a clipped portion of an audio source.
///
/// Wraps `just_audio`'s [AudioPlayer] and [ClippingAudioSource] behind a
/// focused API so that consumers do not depend on `just_audio` types
/// directly. If the underlying audio library is replaced, only this class
/// needs to change.
class AudioClipPlayer {
  /// Creates an [AudioClipPlayer].
  ///
  /// An optional [audioPlayer] can be injected for testing within the
  /// `sound_service` package. With [downloadRemoteAudio], a remote clip plays
  /// from the file [remoteAudioCache] keeps for it. It is off on the web,
  /// which has no file system for the cache.
  // coverage:ignore-start
  AudioClipPlayer({
    AudioPlayer? audioPlayer,
    RemoteAudioCache? remoteAudioCache,
    bool downloadRemoteAudio = !kIsWeb,
  }) : _audioPlayer = audioPlayer ?? AudioPlayer(),
       _remoteAudioCache = downloadRemoteAudio
           ? remoteAudioCache ?? RemoteAudioCache()
           : null;
  // coverage:ignore-end

  final AudioPlayer _audioPlayer;
  final RemoteAudioCache? _remoteAudioCache;
  StreamSubscription<Duration>? _speedCurveSubscription;
  bool _isDisposed = false;

  /// Emits an event each time the current clip finishes
  /// playing (i.e. reaches the end without being stopped manually).
  ///
  /// Consumers can use this to implement looping or transition logic
  /// without needing to know about `just_audio`'s [PlayerState] or
  /// [ProcessingState].
  Stream<void> get completionStream => _audioPlayer.playerStateStream
      .where((s) => s.processingState == ProcessingState.completed)
      .map((_) {});

  /// Whether audio is currently playing.
  bool get isPlaying => _audioPlayer.playing;

  /// Sets a clipped audio source from an [AudioSourceConfig].
  ///
  /// The config's [AudioSourceConfig.start] and [AudioSourceConfig.end]
  /// define the clip boundaries within the full track. A remote sound is
  /// downloaded in full first, unless it already was. Does nothing once the
  /// player is disposed, also when that happens during the download.
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if a network config holds anything but an http(s) URL.
  /// * [RemoteAudioDownloadException] if a remote sound cannot be downloaded.
  /// * Whatever the player throws for audio it cannot open.
  Future<void> setClip(AudioSourceConfig config) async {
    final UriAudioSource child;
    if (config.isAsset) {
      child = AudioSource.asset(config.uri);
    } else if (config.isFile) {
      child = AudioSource.file(config.uri);
    } else {
      child = await _remoteSource(config.uri);
    }
    if (_isDisposed) return;

    final source = ClippingAudioSource(
      child: child,
      start: config.start,
      end: config.end,
    );

    await _audioPlayer.setAudioSource(source);
  }

  /// The remote sound at [url], as the file the cache keeps for it: named
  /// with the extension of what it holds, which Divine's media URLs leave out
  /// and without which AVFoundation refuses to open a local file.
  Future<UriAudioSource> _remoteSource(String url) async {
    final uri = Uri.parse(url);
    // A local path mistaken for a network sound (#4395) would otherwise only
    // surface as a failed download.
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw ArgumentError.value(
        url,
        'url',
        'A network clip requires an http(s) URL; use AudioSourceConfig.file '
            'for local paths',
      );
    }
    final cache = _remoteAudioCache;
    if (cache == null) return AudioSource.uri(uri);
    final file = await cache.fileFor(uri);
    return AudioSource.file(file.path);
  }

  /// Starts or resumes playback.
  Future<void> play() async {
    await _audioPlayer.play();
  }

  /// Pauses playback, keeping the current position.
  Future<void> pause() async {
    await _audioPlayer.pause();
  }

  /// Stops playback and resets to the beginning.
  Future<void> stop() async {
    await _audioPlayer.stop();
  }

  /// Plays the clip over and over when [looping], straight from its end
  /// into its start, or once otherwise.
  ///
  /// The player closes the loop itself, so there is no gap where it would
  /// otherwise stop, report completion and be started again.
  Future<void> setLooping({required bool looping}) async {
    await _audioPlayer.setLoopMode(looping ? LoopMode.one : LoopMode.off);
  }

  /// Seeks to the given [position] within the current clip.
  Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
  }

  /// Sets the playback volume, clamped to `0.0..1.0`.
  Future<void> setVolume(double volume) async {
    await _audioPlayer.setVolume(volume.clamp(0.0, 1.0));
  }

  /// Plays the clip [speed] times as fast at unchanged pitch: `2` plays it
  /// in half the time. Positions passed to [seek] stay positions in the clip.
  Future<void> setSpeed(double speed) async {
    await _stopSpeedCurve();
    await _audioPlayer.setSpeed(speed);
  }

  /// Plays the clip at the speed [speedAt] gives for its position in the
  /// clip, at unchanged pitch, until [setSpeed] or another curve replaces it.
  ///
  /// The speed changes whenever the player reports a new position, several
  /// times a second: close enough to audition a speed ramp, not sample-exact.
  Future<void> setSpeedCurve(double Function(Duration position) speedAt) async {
    await _stopSpeedCurve();
    var current = speedAt(_audioPlayer.position);
    await _audioPlayer.setSpeed(current);
    _speedCurveSubscription = _audioPlayer.positionStream.listen((position) {
      final speed = speedAt(position);
      if (speed == current) return;
      current = speed;
      unawaited(
        _audioPlayer.setSpeed(speed).catchError((Object error) {
          Log.warning(
            'Speed curve step failed: $error',
            name: 'AudioClipPlayer',
            category: LogCategory.video,
          );
        }),
      );
    });
  }

  Future<void> _stopSpeedCurve() async {
    await _speedCurveSubscription?.cancel();
    _speedCurveSubscription = null;
  }

  /// Releases all resources held by the underlying player.
  Future<void> dispose() async {
    _isDisposed = true;
    await _stopSpeedCurve();
    try {
      await _audioPlayer.dispose();
    } on Exception catch (e) {
      Log.warning(
        'Error disposing AudioClipPlayer: $e',
        name: 'AudioClipPlayer',
        category: LogCategory.video,
      );
    }
  }
}
