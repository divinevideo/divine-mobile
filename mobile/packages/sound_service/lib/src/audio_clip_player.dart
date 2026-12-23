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
  /// which has no file system for the cache. With [streamUnlessCached], one
  /// that is not downloaded yet plays from its URL as it arrives instead, so a
  /// preview of a long song starts without waiting for the whole file.
  // coverage:ignore-start
  AudioClipPlayer({
    AudioPlayer? audioPlayer,
    RemoteAudioCache? remoteAudioCache,
    bool downloadRemoteAudio = !kIsWeb,
    bool streamUnlessCached = false,
  }) : _audioPlayer = audioPlayer ?? AudioPlayer(),
       _remoteAudioCache = downloadRemoteAudio
           ? remoteAudioCache ?? RemoteAudioCache()
           : null,
       _streamUnlessCached = streamUnlessCached;
  // coverage:ignore-end

  final AudioPlayer _audioPlayer;
  final RemoteAudioCache? _remoteAudioCache;
  final bool _streamUnlessCached;
  StreamSubscription<Duration>? _speedCurveSubscription;
  bool _isDisposed = false;

  /// How far a stream has to play before the player may wait for data again;
  /// see [_load].
  static const _streamUnderWay = Duration(milliseconds: 300);

  /// Counts [setClip] calls, so one still loading gives way to a later one
  /// instead of replacing its clip.
  int _clipRequest = 0;

  /// The clip the player streams, or `null` when it plays from a file.
  AudioSourceConfig? _streamed;
  final _streamSubscriptions = <StreamSubscription<void>>[];

  /// Sounds the player failed to stream; they are downloaded from then on.
  final _unstreamable = <Uri>{};

  /// Ends the [play] call waiting for the clip when the clip fails.
  Completer<void>? _playFailure;

  /// Emits an event each time the current clip finishes
  /// playing (i.e. reaches the end without being stopped manually).
  ///
  /// Consumers can use this to implement looping or transition logic
  /// without needing to know about `just_audio`'s [PlayerState] or
  /// [ProcessingState].
  Stream<void> get completionStream => _audioPlayer.playerStateStream
      .where((s) => s.processingState == ProcessingState.completed)
      .map((_) {});

  /// Whether the player waits for more of the clip to arrive before it can
  /// play on, which only a streamed clip makes it do for long.
  Stream<bool> get bufferingStream => _audioPlayer.processingStateStream
      .map((state) => state == ProcessingState.buffering)
      .distinct();

  /// Whether audio is currently playing.
  bool get isPlaying => _audioPlayer.playing;

  /// Sets a clipped audio source from an [AudioSourceConfig].
  ///
  /// The config's [AudioSourceConfig.start] and [AudioSourceConfig.end]
  /// define the clip boundaries within the full track. A remote sound is
  /// downloaded in full first, unless it already was or the player streams
  /// it; one it cannot stream is downloaded after all. Does nothing once the
  /// player is disposed or a later call set another clip, also when that
  /// happens during the download.
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if a network config holds anything but an http(s) URL.
  /// * [RemoteAudioDownloadException] if a remote sound cannot be downloaded.
  /// * Whatever the player throws for audio it cannot open.
  Future<void> setClip(AudioSourceConfig config) async {
    final request = ++_clipRequest;
    _endStream();
    if (config.isAsset) return _load(config, AudioSource.asset(config.uri));
    if (config.isFile) return _load(config, AudioSource.file(config.uri));

    final uri = _remoteUri(config.uri);
    final cache = _remoteAudioCache;
    if (cache == null) return _load(config, AudioSource.uri(uri));
    if (_streamUnlessCached &&
        !_unstreamable.contains(uri) &&
        cache.cachedFileFor(uri) == null) {
      try {
        await _load(config, AudioSource.uri(uri), streams: true);
        if (request == _clipRequest) _watchStream(config, uri, cache);
        return;
      } on PlayerException catch (e) {
        // A server that ignores byte ranges, which AVFoundation needs to
        // stream, still serves the whole file for the download.
        _unstreamable.add(uri);
        Log.info(
          'Could not stream $uri, downloading it instead: $e',
          name: 'AudioClipPlayer',
          category: LogCategory.video,
        );
      }
    }

    // The cache names the file with the extension of what it holds, which
    // Divine's media URLs leave out and without which AVFoundation refuses to
    // open a local file.
    final file = await cache.fileFor(uri);
    if (request == _clipRequest) {
      await _load(config, AudioSource.file(file.path));
    }
  }

  /// Loads the clip of [child] that [config] describes.
  ///
  /// With [streams], AVPlayer starts on the first data it gets. By itself it
  /// waits until it has several seconds of a stream in hand. It may wait again
  /// once the clip plays ([_watchStream]): without waiting, it stops for good
  /// when the data runs out. Android ignores the setting.
  Future<void> _load(
    AudioSourceConfig config,
    UriAudioSource child, {
    bool streams = false,
    Duration? initialPosition,
  }) async {
    final request = _clipRequest;
    if (_streamUnlessCached) {
      await _audioPlayer.setAutomaticallyWaitsToMinimizeStalling(!streams);
    }
    if (_isDisposed || request != _clipRequest) return;
    await _audioPlayer.setAudioSource(
      ClippingAudioSource(child: child, start: config.start, end: config.end),
      initialPosition: initialPosition,
    );
  }

  /// Watches the stream of [config]: once it runs dry or breaks off, the clip
  /// goes on from the downloaded file.
  void _watchStream(AudioSourceConfig config, Uri uri, RemoteAudioCache cache) {
    if (_isDisposed) return;
    _streamed = config;
    _streamSubscriptions.addAll([
      _audioPlayer.errorStream.listen((error) {
        if (_continueFromFile()) return;
        _unstreamable.add(uri);
        _failPlay(error);
      }),
      bufferingStream
          .where((isBuffering) => isBuffering)
          .listen((_) => unawaited(_rescueStream(uri, cache))),
      _audioPlayer.positionStream
          .where((position) => position >= _streamUnderWay)
          .take(1)
          .listen((_) => unawaited(_allowWaiting())),
    ]);
  }

  /// Waits for the download when the stream has run dry, and plays from it
  /// unless the stream has caught up by then. AVPlayer waits on a dead
  /// connection for good, so a download that fails too ends the clip.
  Future<void> _rescueStream(Uri uri, RemoteAudioCache cache) async {
    final request = _clipRequest;
    bool isStarved() =>
        request == _clipRequest &&
        _audioPlayer.processingState == ProcessingState.buffering;
    try {
      await cache.fileFor(uri);
      if (isStarved()) _continueFromFile();
    } on RemoteAudioDownloadException catch (e) {
      if (isStarved()) _failPlay(e);
    }
  }

  void _endStream() {
    _streamed = null;
    for (final subscription in _streamSubscriptions) {
      unawaited(subscription.cancel());
    }
    _streamSubscriptions.clear();
  }

  /// Plays on from the downloaded file where the stream stands, if there is
  /// one by now.
  bool _continueFromFile() {
    final config = _streamed;
    if (config == null) return false;
    final file = _remoteAudioCache?.cachedFileFor(Uri.parse(config.uri));
    if (file == null) return false;
    _endStream();
    final request = _clipRequest;
    unawaited(
      _load(
        config,
        AudioSource.file(file.path),
        initialPosition: _audioPlayer.position,
      ).catchError((Object error) {
        if (request == _clipRequest) _failPlay(error);
      }),
    );
    return true;
  }

  Future<void> _allowWaiting() async {
    try {
      await _audioPlayer.setAutomaticallyWaitsToMinimizeStalling(true);
      // A stream that ran dry before stands still until its speed is set.
      await _audioPlayer.setSpeed(_audioPlayer.speed);
    } on Exception catch (e) {
      Log.warning(
        'Failed to let the stream wait for data: $e',
        name: 'AudioClipPlayer',
        category: LogCategory.video,
      );
    }
  }

  /// [url] as a URI, which has to be http(s): a local path mistaken for a
  /// network sound (#4395) would otherwise only surface as a failed download.
  Uri _remoteUri(String url) {
    final uri = Uri.parse(url);
    if (uri.scheme == 'http' || uri.scheme == 'https') return uri;
    throw ArgumentError.value(
      url,
      'url',
      'A network clip requires an http(s) URL; use AudioSourceConfig.file '
          'for local paths',
    );
  }

  /// Ends the running [play] call with [error]. The player reports a clip that
  /// fails while it plays only as an event, and never answers that call.
  void _failPlay(Object error) {
    final failure = _playFailure;
    if (failure != null && !failure.isCompleted) failure.completeError(error);
  }

  /// Starts or resumes playback, and completes once it stops.
  ///
  /// Throws when a streamed clip fails while it plays.
  Future<void> play() async {
    final failure = _playFailure = Completer<void>();
    try {
      await Future.any<void>([_audioPlayer.play(), failure.future]);
    } finally {
      if (identical(_playFailure, failure)) _playFailure = null;
    }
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
    _endStream();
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
