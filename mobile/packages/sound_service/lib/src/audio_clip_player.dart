// ABOUTME: Wrapper around just_audio for clipped audio playback.
// ABOUTME: Encapsulates AudioPlayer, ClippingAudioSource, and player state
// ABOUTME: so consumers never depend on just_audio types directly.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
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

  /// How long a stream may take to open before the sound is downloaded
  /// instead. AVPlayer itself gives up on a connection that hangs only after
  /// two minutes.
  static const _streamOpenLimit = Duration(seconds: 10);
  bool _isOpeningStream = false;

  /// How long a loop has to stand at its end before it counts as stalled; see
  /// [_isAtClipEnd].
  static const _loopStallLimit = Duration(seconds: 1);

  final _failures = StreamController<Object>.broadcast();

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
  /// play on, which only a streamed clip makes it do for long. That includes
  /// the wait for the download once the stream broke off.
  Stream<bool> get bufferingStream => _audioPlayer.processingStateStream
      .map(
        (state) =>
            state == ProcessingState.buffering ||
            state == ProcessingState.idle && _streamed != null,
      )
      .distinct();

  /// Emits the error that ends a streamed clip while it plays: its stream
  /// broke off or ran dry, and the download could not take over.
  ///
  /// The clip is paused then, or it would play on by itself once data arrives
  /// again.
  Stream<Object> get failureStream => _failures.stream;

  /// Whether audio is currently playing.
  bool get isPlaying => _audioPlayer.playing;

  /// Sets a clipped audio source from an [AudioSourceConfig].
  ///
  /// The config's [AudioSourceConfig.start] and [AudioSourceConfig.end]
  /// define the clip boundaries within the full track. A remote sound is
  /// downloaded in full first, unless it already was or the player streams
  /// it; one it cannot stream is downloaded after all. Does nothing once the
  /// player is disposed or a later call set another clip, also when that
  /// happens during the download. A later call that comes while the player
  /// opens this clip can end this one with a [PlayerInterruptedException].
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if a network config holds anything but an http(s) URL.
  /// * [RemoteAudioDownloadException] if a remote sound cannot be downloaded.
  /// * Whatever the player throws for audio it cannot open.
  Future<void> setClip(AudioSourceConfig config) async {
    final request = ++_clipRequest;
    _endStream();
    if (_isOpeningStream) {
      // just_audio starts no load before the running one ends, which on a
      // connection that hangs takes minutes.
      _isOpeningStream = false;
      await _audioPlayer.stop();
      if (request != _clipRequest) return;
    }
    if (config.isAsset) return _load(config, AudioSource.asset(config.uri));
    if (config.isFile) return _load(config, AudioSource.file(config.uri));

    final uri = _remoteUri(config.uri);
    final cache = _remoteAudioCache;
    if (cache == null) return _load(config, AudioSource.uri(uri));
    if (_streamUnlessCached &&
        !_unstreamable.contains(uri) &&
        cache.cachedFileFor(uri) == null &&
        await _openStream(config, uri)) {
      if (request == _clipRequest) _watchStream(config, uri, cache);
      return;
    }

    // The cache names the file with the extension of what it holds, which
    // Divine's media URLs leave out and without which AVFoundation refuses to
    // open a local file.
    final file = await cache.fileFor(uri);
    if (request == _clipRequest) {
      await _load(config, AudioSource.file(file.path));
    }
  }

  /// Opens the stream of [config], and returns whether that worked.
  Future<bool> _openStream(AudioSourceConfig config, Uri uri) async {
    final request = _clipRequest;
    _isOpeningStream = true;
    try {
      await _load(
        config,
        AudioSource.uri(uri),
        streams: true,
      ).timeout(_streamOpenLimit);
      return true;
    } on Exception catch (e) {
      if (e is! PlayerException && e is! TimeoutException) rethrow;
      // A server that ignores byte ranges, which AVFoundation needs to stream,
      // still serves the whole file for the download.
      _unstreamable.add(uri);
      Log.info(
        'Could not stream ${uri.host}${uri.path}, downloading it instead: $e',
        name: 'AudioClipPlayer',
        category: LogCategory.video,
      );
      if (e is TimeoutException && request == _clipRequest) {
        await _audioPlayer.stop();
      }
      return false;
    } finally {
      if (request == _clipRequest) _isOpeningStream = false;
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
    void rescue([Object? error]) =>
        unawaited(_rescueStream(config, uri, cache, error));
    _streamed = config;
    _streamSubscriptions.addAll([
      _audioPlayer.errorStream.listen((error) {
        _unstreamable.add(uri);
        rescue(error);
      }),
      _audioPlayer.processingStateStream
          .where((state) => state == ProcessingState.buffering)
          .listen((_) => rescue()),
      _audioPlayer.positionStream
          .map((_) => _isAtClipEnd)
          .distinct()
          .debounceTime(_loopStallLimit)
          .where((isAtClipEnd) => isAtClipEnd)
          .listen((_) => rescue()),
      _audioPlayer.positionStream
          .where((position) => position >= _streamUnderWay)
          .take(1)
          .listen((_) => unawaited(_allowWaiting())),
    ]);
  }

  /// Whether the player stands at the end of the clip. A loop does so only for
  /// a moment, as `just_audio`'s position runs slightly ahead, unless the data
  /// for the next pass is missing: then AVPlayer falls silent there and still
  /// reports that it plays.
  bool get _isAtClipEnd {
    final duration = _audioPlayer.duration;
    return duration != null && _audioPlayer.position >= duration;
  }

  /// Waits for the download when the stream has run dry or ended with
  /// [error], and plays on from it unless the stream has caught up by then.
  /// AVPlayer waits on a dead connection for good, so a download that fails
  /// too ends the clip.
  Future<void> _rescueStream(
    AudioSourceConfig config,
    Uri uri,
    RemoteAudioCache cache,
    Object? error,
  ) async {
    final request = _clipRequest;
    var position = _audioPlayer.position;
    bool isStarved() =>
        request == _clipRequest &&
        _streamed != null &&
        (error != null ||
            _audioPlayer.processingState == ProcessingState.buffering ||
            _isAtClipEnd);

    final String path;
    try {
      path = (await cache.fileFor(uri)).path;
    } on RemoteAudioDownloadException catch (e) {
      if (isStarved()) await _fail(error ?? e);
      return;
    }
    if (!isStarved()) return;
    if (_isAtClipEnd) {
      position = Duration.zero;
    } else if (error == null) {
      position = _audioPlayer.position;
    }
    _endStream();
    try {
      await _load(
        config,
        AudioSource.file(path),
        initialPosition: position,
      );
    } on Exception catch (e) {
      if (request == _clipRequest) await _fail(e);
    }
  }

  Future<void> _fail(Object error) async {
    _endStream();
    if (_isDisposed) return;
    _failures.add(error);
    await _audioPlayer.pause();
  }

  void _endStream() {
    _streamed = null;
    for (final subscription in _streamSubscriptions) {
      unawaited(subscription.cancel());
    }
    _streamSubscriptions.clear();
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

  /// Starts or resumes playback, and completes once it stops, or at once when
  /// the player is already playing.
  ///
  /// A streamed clip that fails while it plays is told by [failureStream].
  Future<void> play() async {
    await _audioPlayer.play();
  }

  /// Pauses playback, keeping the current position.
  Future<void> pause() async {
    await _audioPlayer.pause();
  }

  /// Stops playback and resets to the beginning.
  Future<void> stop() async {
    _endStream();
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
    unawaited(_failures.close());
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
